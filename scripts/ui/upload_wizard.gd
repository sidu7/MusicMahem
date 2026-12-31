extends Control
## Upload wizard — three-step upload UI (Phase 3 Task 3, Issue #72) with the
## full Task 6 orchestration and Task 7 file handling (issue tracked under
## #75).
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


## Show an error in the AcceptDialog; confirming returns to the file step.
func show_error(message: String) -> void:
	error_dialog.dialog_text = message
	error_dialog.popup_centered()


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
## 100 MB cap), copy it into user://songs/, and store the copied path — the
## Beatmap's audio_path must be a res:// or user:// path (contracts §8), so
## the copy is mandatory, not optional. Task 7 step 2. Invalid picks never
## replace the previous selection.
func _on_file_picked(path: String) -> void:
	var problem: String = AudioFileServiceScript.validate(path)
	if not problem.is_empty():
		_fail(problem)
		return
	var slug: String = BeatmapScript.slugify(path.get_file().get_basename())
	if slug.is_empty():
		slug = "untitled"
	var copy: Dictionary = AudioFileServiceScript.copy_to_user_songs(path, slug)
	if not copy["ok"]:
		_fail(str(copy["error"]))
		return
	_selected_path = str(copy["path"])
	file_label.text = _selected_path.get_file()
	meta_label.text = _describe_file(_selected_path)
	_refresh_nav()
	file_selected.emit(_selected_path)


## Secondary line under the filename: duration when the WAV header is
## readable, "" otherwise (duration display is best-effort, never fatal).
func _describe_file(path: String) -> String:
	if path.get_extension().to_lower() != "wav":
		return ""
	var stream: AudioStreamWAV = AudioStreamWAV.load_from_file(path)
	if stream == null or stream.mix_rate <= 0:
		return ""
	var channels: int = 2 if stream.stereo else 1
	var frame_count: int = stream.data.size() / (2 * channels)
	var seconds: int = int(float(frame_count) / float(stream.mix_rate))
	return "Duration: %d:%02d" % [int(seconds / 60), seconds % 60]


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

	# The editor scene arrives in Phase 4; until then, stay put.
	if ResourceLoader.exists(EDITOR_SCENE_PATH):
		get_tree().change_scene_to_file(EDITOR_SCENE_PATH)
	else:
		print("[UploadWizard] Chart saved to %s (editor scene pending — Phase 4)." % save_path)


## Task 6 step 8 / Task 8 baseline: any failure surfaces a friendly dialog,
## returns to the file step on confirm, and re-enables the nav buttons.
func _on_detection_failed(message: String) -> void:
	if not _uploading:
		return
	_cleanup_detector()
	_fail(message)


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


## Shared failure path: stop the pipeline, report, and show the dialog.
func _fail(message: String) -> void:
	_uploading = false
	_cleanup_detector()
	upload_failed.emit(message)
	show_error(message)


## Free the detector once its task has settled (task-06 pitfall: never leave
## the detector connected). Safe to call when no detector exists.
func _cleanup_detector() -> void:
	if is_instance_valid(_detector):
		_detector.queue_free()
	_detector = null