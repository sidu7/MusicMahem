extends Control
## Upload wizard — three-step upload UI (Phase 3 Task 3, Issue #72) with the
## full Task 6 orchestration, Task 7 file handling (#75), and Task 8 error
## handling (#76): duration sanity gates, the duplicate overwrite/rename
## prompt, a fewer-than-4-beats floor, and every failure funnels through
## _show_error with push_error logging.
##
## Steps: 1) pick a WAV/OGG/MP3 file, 2) choose a difficulty, 3) processing.
## Task 6 wires the pipeline; Task 7 adds AudioFileService: the pick is
## validated (extension/existence/100 MB) and copied into user://songs/,
## and OGG/MP3 are converted to WAV for analysis when ffmpeg is available:
## validate+copy pick -> BeatDetector on a worker thread (progress 0-70%)
## -> BeatmapGenerator (70-100%) -> Beatmap v1 saved to
## user://beatmaps/<id>_<difficulty>.json -> GameSession.pending_beatmap
## -> beatmap editor scene (Phase 4; until then the wizard reports success).
##
## Step containers are toggled with `visible` only (task-03 pitfall:
## VISIBLE_MODE_DISABLED is not the API for hiding a step). The FileDialog
## lives in the scene and is reused — never created per click (task-03
## pitfall). Detection never runs on the main thread (task-06 pitfall);
## the detector node is freed once its task has settled.


## Emitted when the user picks an audio file in the FileDialog.
signal file_selected(path: String)
## Emitted when the user toggles one of the four difficulty buttons.
signal difficulty_selected(difficulty: String)
## Emitted exactly once when a chart was generated and saved (Task 6).
signal upload_completed(beatmap: BeatmapScript)
## Emitted when any pipeline stage fails (Task 6).
signal upload_failed(message: String)

## The three wizard steps, in order.
enum Step { FILE, DIFFICULTY, PROCESSING }

## Color of the active step indicator label.
const STEP_ACTIVE_COLOR: Color = Color(1.0, 1.0, 1.0)
## Color of the inactive step indicator labels.
const STEP_INACTIVE_COLOR: Color = Color(0.55, 0.58, 0.62)

## Referenced as script resources, not class_name (established Task 5/6
## convention: a fresh class_name is not in the global cache until rescan).
const BeatmapScript := preload("res://scripts/core/beatmap.gd")
const BeatDetectorScript := preload("res://scripts/audio/beat_detector.gd")
const BeatmapGeneratorScript := preload("res://scripts/audio/beatmap_generator.gd")
## Task 7: extension/size validation, copy into user://songs/, and OGG/MP3
## -> WAV conversion for analysis live in the service (single source of truth).
const AudioFileServiceScript := preload("res://scripts/audio/audio_file_service.gd")
## Detection maps onto 0-70% of the progress bar; generation takes 70-100%.
const DETECT_PROGRESS_MAX: float = 70.0
## Where generated charts are stored (contracts §8).
const BEATMAPS_DIR: String = "user://beatmaps"
## Phase 4 destination. Missing until then — the wizard then reports success
## instead of failing the scene change (task-06 pitfall: never change scenes
## before the beatmap is saved, and never change to a scene that does not
## exist).
const EDITOR_SCENE_PATH: String = "res://scenes/beatmap_editor.tscn"
## Lowercase wizard difficulty -> display/difficulty name used by the
## generator and the Beatmap schema.
const DIFFICULTY_NAMES: Dictionary = {
		"easy": "Easy", "normal": "Normal", "hard": "Hard", "expert": "Expert",
}


@onready var step_indicator: HBoxContainer = $StepIndicator
@onready var file_step: VBoxContainer = $StepPanel/FileStep
@onready var pick_button: Button = $StepPanel/FileStep/PickButton
@onready var file_label: Label = $StepPanel/FileStep/FileLabel
@onready var meta_label: Label = $StepPanel/FileStep/MetaLabel
@onready var file_dialog: FileDialog = $StepPanel/FileStep/FileDialog
@onready var difficulty_step: VBoxContainer = $StepPanel/DifficultyStep
@onready var easy_button: Button = $StepPanel/DifficultyStep/EasyButton
@onready var normal_button: Button = $StepPanel/DifficultyStep/NormalButton
@onready var hard_button: Button = $StepPanel/DifficultyStep/HardButton
@onready var expert_button: Button = $StepPanel/DifficultyStep/ExpertButton
@onready var processing_step: VBoxContainer = $StepPanel/ProcessingStep
@onready var progress_bar: ProgressBar = $StepPanel/ProcessingStep/ProgressBar
@onready var status_label: Label = $StepPanel/ProcessingStep/StatusLabel
@onready var cancel_button: Button = $StepPanel/ProcessingStep/CancelButton
@onready var error_dialog: AcceptDialog = $ErrorDialog
@onready var back_button: Button = $NavigationBar/BackButton
@onready var continue_button: Button = $NavigationBar/ContinueButton

## Currently displayed step.
var _current_step: Step = Step.FILE
## Path picked in the FileDialog ("" until a file is selected).
var _selected_path: String = ""
## Difficulty chosen on the difficulty step, lowercase ("" until selected).
var _selected_difficulty: String = ""
## Worker-thread detector for the current run (null between runs).
var _detector: BeatDetectorScript = null
## True while a detection->save pipeline is in flight (also guards
## GameSession.pending_beatmap being set exactly once).
var _uploading: bool = false
## Pick awaiting a gate decision (short/long duration or duplicate prompt);
## "" when no gate is open. Never committed without an explicit choice.
var _pending_pick_path: String = ""
## Runtime-built Task 8 gate dialogs, created once in _ready and reused
## (task-03 pitfall: never create dialogs per click).
var _short_audio_dialog: AcceptDialog = null
var _long_track_dialog: ConfirmationDialog = null
var _duplicate_dialog: AcceptDialog = null


func _ready() -> void:
	pick_button.pressed.connect(_on_pick_pressed)
	file_dialog.file_selected.connect(_on_file_picked)
	easy_button.toggled.connect(_on_difficulty_toggled.bind("easy"))
	normal_button.toggled.connect(_on_difficulty_toggled.bind("normal"))
	hard_button.toggled.connect(_on_difficulty_toggled.bind("hard"))
	expert_button.toggled.connect(_on_difficulty_toggled.bind("expert"))
	cancel_button.pressed.connect(_on_cancel_pressed)
	error_dialog.confirmed.connect(_on_error_confirmed)
	back_button.pressed.connect(_on_back_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	_build_runtime_dialogs()
	_show_step(Step.FILE)


## Show exactly one step container and refresh the indicator + nav buttons.
func _show_step(step: Step) -> void:
	_current_step = step
	file_step.visible = step == Step.FILE
	difficulty_step.visible = step == Step.DIFFICULTY
	processing_step.visible = step == Step.PROCESSING
	for i: int in range(step_indicator.get_child_count()):
		var label: Label = step_indicator.get_child(i) as Label
		if label != null:
			label.add_theme_color_override("font_color",
					STEP_ACTIVE_COLOR if i == int(step) else STEP_INACTIVE_COLOR)
	_refresh_nav()


## Continue/Back gating (task-03 criterion: Continue stays disabled until
## the required input for the current step exists; task-06 step 9: both nav
## buttons stay disabled while processing).
func _refresh_nav() -> void:
	match _current_step:
		Step.FILE:
			back_button.disabled = true
			continue_button.disabled = _selected_path.is_empty()
		Step.DIFFICULTY:
			back_button.disabled = false
			continue_button.disabled = _selected_difficulty.is_empty()
		Step.PROCESSING:
			back_button.disabled = true
			continue_button.disabled = true


## Task 8 step 1: every failure funnels through _show_error. The 1-arg
## show_error() wrapper keeps the established call sites (and the scene
## suite's exact-text assertions) working.
func show_error(message: String) -> void:
	_show_error("Upload Error", message)


## Fill and show the error dialog; confirming returns to the file step.
func _show_error(title: String, message: String) -> void:
	error_dialog.title = title
	error_dialog.dialog_text = message
	error_dialog.popup_centered()


## Build the Task 8 gate dialogs once (short-track warning, long-track
## confirmation, duplicate overwrite/rename prompt). They are wizard
## children with stable names so tests can find and drive them, and they
## are reused — never created per click.
func _build_runtime_dialogs() -> void:
	_short_audio_dialog = AcceptDialog.new()
	_short_audio_dialog.name = "ShortAudioDialog"
	_short_audio_dialog.title = "Short Track"
	_short_audio_dialog.ok_button_text = "Continue"
	_short_audio_dialog.dialog_hide_on_ok = true
	_short_audio_dialog.confirmed.connect(_on_short_audio_continue)
	_short_audio_dialog.close_requested.connect(_on_gate_dismissed)
	add_child(_short_audio_dialog)

	_long_track_dialog = ConfirmationDialog.new()
	_long_track_dialog.name = "LongTrackDialog"
	_long_track_dialog.title = "Long Track"
	_long_track_dialog.ok_button_text = "Continue Anyway"
	_long_track_dialog.dialog_hide_on_ok = true
	_long_track_dialog.confirmed.connect(_on_long_track_continue)
	_long_track_dialog.canceled.connect(_on_long_track_cancel)
	_long_track_dialog.close_requested.connect(_on_long_track_cancel)
	add_child(_long_track_dialog)

	_duplicate_dialog = AcceptDialog.new()
	_duplicate_dialog.name = "DuplicateDialog"
	_duplicate_dialog.title = "Track Already Exists"
	_duplicate_dialog.dialog_hide_on_ok = true
	# Three explicit choices; the built-in OK button is hidden so the
	# dialog can never confirm without a deliberate action.
	_duplicate_dialog.add_button("Replace")
	_duplicate_dialog.add_button("Keep Both")
	_duplicate_dialog.add_button("Cancel")
	_duplicate_dialog.custom_action.connect(_on_duplicate_action)
	_duplicate_dialog.close_requested.connect(_on_gate_dismissed)
	add_child(_duplicate_dialog)
	var ok_button: Button = _duplicate_dialog.get_ok_button()
	if ok_button != null:
		ok_button.visible = false


## Short-track warning: "Continue" commits the pick — the warning is
## non-blocking; the user explicitly acknowledged it.
func _on_short_audio_continue() -> void:
	var path: String = _pending_pick_path
	_pending_pick_path = ""
	if not path.is_empty():
		_commit_pick(path)


## Long-track confirmation: "Continue Anyway" commits; "Cancel" (or the
## window close) aborts silently — the previous selection stays intact and
## no error is reported (a cancellation is not a failure).
func _on_long_track_continue() -> void:
	var path: String = _pending_pick_path
	_pending_pick_path = ""
	if not path.is_empty():
		_commit_pick(path)


func _on_long_track_cancel() -> void:
	_pending_pick_path = ""


## Duplicate prompt: 0 = Replace (overwrite the existing song), 1 = Keep
## Both (save under <slug>_2.wav), 2 = Cancel (keep the old file, abort).
func _on_duplicate_action(action: int) -> void:
	var path: String = _pending_pick_path
	_pending_pick_path = ""
	if is_instance_valid(_duplicate_dialog):
		_duplicate_dialog.hide()
	match action:
		0:
			if not path.is_empty():
				_commit_pick(path)
		1:
			if not path.is_empty():
				_commit_pick(path, true)
		_:
			pass


## Any gate dialog closed without a choice (window X) aborts the pick.
func _on_gate_dismissed() -> void:
	_pending_pick_path = ""


## Set the processing progress bar (0-100).
func set_progress(percent: float) -> void:
	progress_bar.value = percent


## Set the processing status text.
func set_status(text: String) -> void:
	status_label.text = text


func _on_pick_pressed() -> void:
	# Reuse the scene's FileDialog — never create a new one per click.
	file_dialog.popup_centered()


## Validate the picked file through AudioFileService (extension, existence,
## 100 MB cap), run the Task 8 sanity gates (duration, duplicate name), and
## only then copy it into user://songs/ and store the copied path — the
## Beatmap's audio_path must be a res:// or user:// path (contracts §8), so
## the copy is mandatory, not optional. Invalid picks never replace the
## previous selection; a gated pick waits for an explicit dialog choice and
## is never copied until then (Task 8 steps 2 and 4).
func _on_file_picked(path: String) -> void:
	var problem: String = AudioFileServiceScript.validate(path)
	if not problem.is_empty():
		_fail(problem, path)
		return
	# Task 8 step 2: duration sanity gates on the original file. Only WAV
	# headers are readable here; OGG/MP3 return -1 and skip both gates (the
	# detector checks the converted WAV instead).
	var duration: float = AudioFileServiceScript.duration_seconds(path)
	if duration >= 0.0 and duration < AudioFileServiceScript.MIN_DURATION_SECONDS:
		push_warning("[UploadWizard] %s is short: %.1f s (< %.0f s minimum)" \
				% [path, duration, AudioFileServiceScript.MIN_DURATION_SECONDS])
		_open_short_audio_gate(path, duration)
		return
	if duration >= 0.0 and duration > AudioFileServiceScript.MAX_DURATION_SECONDS:
		push_warning("[UploadWizard] %s is long: %.1f s (> %.0f s maximum)" \
				% [path, duration, AudioFileServiceScript.MAX_DURATION_SECONDS])
		_open_long_track_gate(path, duration)
		return
	# Task 8 step 4: a duplicate destination name is never overwritten
	# silently — ask. Self-copies (picking a file already in user://songs/
	# under its final name) are not duplicates and skip the prompt.
	var dest: String = AudioFileServiceScript.destination_path(path,
			BeatmapScript.slugify(path.get_file().get_basename()))
	if not dest.is_empty() and FileAccess.file_exists(dest) \
			and ProjectSettings.globalize_path(dest) != ProjectSettings.globalize_path(path):
		_open_duplicate_gate(path, dest)
		return
	_commit_pick(path)


## Copy the pick into user://songs/ and make it the selection (Task 7 step
## 2). unique=true (duplicate -> Keep Both) writes to the first free
## <slug>_<n>.<ext> sibling instead of overwriting the existing song.
func _commit_pick(path: String, unique: bool = false) -> void:
	var slug: String = BeatmapScript.slugify(path.get_file().get_basename())
	if slug.is_empty():
		slug = "untitled"
	var copy: Dictionary = AudioFileServiceScript.copy_to_user_songs(path, slug, unique)
	if not copy["ok"]:
		_fail(str(copy["error"]), path)
		return
	_selected_path = str(copy["path"])
	file_label.text = _selected_path.get_file()
	meta_label.text = _describe_file(_selected_path)
	_refresh_nav()
	file_selected.emit(_selected_path)


## Open the short-track warning (Task 8 step 2): non-blocking — "Continue"
## commits the pick; closing the dialog aborts it (the previous selection,
## if any, stays intact).
func _open_short_audio_gate(path: String, duration: float) -> void:
	_pending_pick_path = path
	_short_audio_dialog.dialog_text = \
			"This track is only %.1f seconds long. Songs shorter than 5 seconds are hard to chart — continue anyway, or pick a different song." % duration
	_short_audio_dialog.popup_centered()


## Open the long-track confirmation (Task 8 step 2): "Continue Anyway"
## commits; "Cancel" (or closing the dialog) aborts with no copy at all.
func _open_long_track_gate(path: String, duration: float) -> void:
	_pending_pick_path = path
	_long_track_dialog.dialog_text = \
			"This track is %.1f minutes long. Tracks over 30 minutes are unusual — continue anyway?" % (duration / 60.0)
	_long_track_dialog.popup_centered()


## Open the duplicate prompt (Task 8 step 4): Replace overwrites the
## existing song, Keep Both saves this upload beside it, Cancel aborts.
func _open_duplicate_gate(path: String, dest: String) -> void:
	_pending_pick_path = path
	var alt: String = AudioFileServiceScript.unique_destination_path(path,
			BeatmapScript.slugify(path.get_file().get_basename()))
	var detail: String = "Replace overwrites the existing song."
	if not alt.is_empty():
		detail += " Keep Both saves this upload as \"%s\" instead." % alt.get_file()
	_duplicate_dialog.dialog_text = \
			"A track named \"%s\" already exists in your songs folder.\n\n%s" \
			% [dest.get_file(), detail]
	_duplicate_dialog.popup_centered()


## Secondary line under the filename: duration when the WAV header is
## readable, "" otherwise (duration display is best-effort, never fatal).
## Delegates to AudioFileService.duration_seconds() so the RIFF/WAVE magic
## check guards the loader — corrupt files never emit engine errors here.
func _describe_file(path: String) -> String:
	var seconds: float = AudioFileServiceScript.duration_seconds(path)
	if seconds <= 0.0:
		return ""
	var whole: int = int(seconds)
	return "Duration: %d:%02d" % [whole / 60, whole % 60]


func _on_difficulty_toggled(pressed: bool, difficulty: String) -> void:
	if not pressed:
		return
	_selected_difficulty = difficulty
	_refresh_nav()
	difficulty_selected.emit(difficulty)


func _on_error_confirmed() -> void:
	_show_step(Step.FILE)


func _on_back_pressed() -> void:
	if _current_step == Step.DIFFICULTY:
		_show_step(Step.FILE)


func _on_continue_pressed() -> void:
	match _current_step:
		Step.FILE:
			if not _selected_path.is_empty():
				_show_step(Step.DIFFICULTY)
		Step.DIFFICULTY:
			if not _selected_difficulty.is_empty():
				_start_processing()
		Step.PROCESSING:
			pass


## Task 6 step 4: switch to Processing, spin up a BeatDetector, connect its
## three signals, and start the worker-thread analysis. Task 7: OGG/MP3 are
## converted to WAV for analysis first (ffmpeg required; the original upload
## in user://songs/ stays the playback source and the Beatmap's audio_path).
func _start_processing() -> void:
	if _uploading:
		return
	var wav: Dictionary = AudioFileServiceScript.ensure_wav_for_analysis(_selected_path)
	if not wav["ok"]:
		_fail(str(wav["error"]))
		return
	_uploading = true
	_show_step(Step.PROCESSING)
	set_progress(0.0)
	set_status("Analyzing audio...")
	_detector = BeatDetectorScript.new()
	_detector.name = "BeatDetector"
	add_child(_detector)
	_detector.progress_changed.connect(_on_detection_progress)
	_detector.detection_finished.connect(_on_detection_finished)
	_detector.detection_failed.connect(_on_detection_failed)
	_detector.detect_beats_async(str(wav["wav_path"]))


## Detection progress is 0-100 on the detector; map onto 0-70% of the bar.
func _on_detection_progress(percent: float) -> void:
	set_progress(clampf(percent, 0.0, 100.0) * (DETECT_PROGRESS_MAX / 100.0))


## Task 6 steps 5-7: generate the chart, build and validate the Beatmap,
## save it, hand it to GameSession, and open the editor.
func _on_detection_finished(beats: Array, bpm: float) -> void:
	if not _uploading:
		return
	# Task 8 step 3: a chart needs at least 4 beats to be playable at all;
	# anything fewer is reported as "no clear beats" with the full guidance.
	if beats.size() < 4:
		_cleanup_detector()
		_fail("No clear beats detected. Try a different song or use the editor.", _selected_path)
		return
	set_progress(80.0)
	set_status("Generating chart...")
	var difficulty: String = DIFFICULTY_NAMES.get(_selected_difficulty, "Normal")
	var notes: Array = BeatmapGeneratorScript.generate(beats, difficulty, bpm)

	var beatmap := BeatmapScript.new()
	var base_name: String = _selected_path.get_file().get_basename()
	beatmap.id = BeatmapScript.slugify(base_name)
	if beatmap.id.is_empty():
		beatmap.id = "untitled"
	beatmap.title = base_name if not base_name.is_empty() else "Untitled"
	beatmap.artist = "Unknown"
	beatmap.audio_path = _selected_path
	beatmap.bpm = bpm
	beatmap.offset_ms = 0
	beatmap.difficulty = difficulty
	for note: Dictionary in notes:
		beatmap.notes.append({"time": int(note["time"]), "side": str(note["side"])})
	beatmap.sort_notes()

	var problems: PackedStringArray = beatmap.validate()
	if not problems.is_empty():
		_fail("Chart validation failed: " + "; ".join(problems))
		return

	set_progress(95.0)
	set_status("Saving chart...")
	var dir_err: Error = DirAccess.make_dir_recursive_absolute(BEATMAPS_DIR)
	if dir_err != OK and dir_err != ERR_ALREADY_EXISTS:
		_fail("Could not create the beatmaps folder (error %d)." % dir_err)
		return
	var save_path: String = "%s/%s_%s.json" % [BEATMAPS_DIR, beatmap.id, difficulty.to_lower()]
	var save_err: Error = beatmap.save_to_file(save_path)
	if save_err != OK:
		_fail("Could not save the chart (error %d)." % save_err)
		return

	# Task 6 acceptance: pending_beatmap is set exactly once per upload.
	GameSession.pending_beatmap = beatmap
	set_progress(100.0)
	set_status("Chart saved!")
	_uploading = false
	_cleanup_detector()
	upload_completed.emit(beatmap)

	# Phase 4: the editor scene exists — hand off only when the wizard is the
	# running scene. Test harnesses add the wizard as a child (it is not the
	# current scene) and must keep pending_beatmap intact for their assertions,
	# so the scene change is guarded by current_scene == self.
	if get_tree().current_scene == self and ResourceLoader.exists(EDITOR_SCENE_PATH):
		get_tree().change_scene_to_file(EDITOR_SCENE_PATH)
	else:
		print("[UploadWizard] Chart saved to %s (staying on the wizard screen)." % save_path)


## Task 6 step 8 / Task 8: any failure surfaces a friendly dialog, returns
## to the file step on confirm, and re-enables the nav buttons. The
## detector's terse "No clear beats detected" becomes the full Task 8
## step 3 message (the same text the <4-beat floor shows).
func _on_detection_failed(message: String) -> void:
	if not _uploading:
		return
	_cleanup_detector()
	if message == "No clear beats detected":
		message = "No clear beats detected. Try a different song or use the editor."
	_fail(message, _selected_path)


## Task 6 acceptance: cancel during detection returns to the difficulty step
## without saving. The cancelled detector's worker finishes silently (its
## terminal signals are suppressed once cancelled); the node is left to be
## freed with the wizard, never blocking the UI.
func _on_cancel_pressed() -> void:
	if not _uploading:
		return
	_uploading = false
	if is_instance_valid(_detector):
		_detector.cancel()
	set_progress(0.0)
	set_status("Ready")
	_show_step(Step.DIFFICULTY)


## Shared failure path: log the error with its file path (Task 8 step 7),
## stop the pipeline, and reset the progress bar so a failure never leaves
## it at 100% (pitfall). Reporting: upload_failed + the error dialog;
## confirming returns to the file step with nav re-enabled (Task 8 step 8).
## log_path is "" when the failure is not tied to a specific file.
func _fail(message: String, log_path: String = "") -> void:
	if log_path.is_empty():
		push_error("[UploadWizard] %s" % message)
	else:
		push_error("[UploadWizard] %s (file: %s)" % [message, log_path])
	_uploading = false
	_cleanup_detector()
	set_progress(0.0)
	upload_failed.emit(message)
	show_error(message)


## Free the detector once its task has settled (task-06 pitfall: never leave
## the detector connected). Safe to call when no detector exists.
func _cleanup_detector() -> void:
	if is_instance_valid(_detector):
		_detector.queue_free()
	_detector = null