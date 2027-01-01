extends Control
## Beatmap editor controller — Phase 4 Task 1 (Issue #77).
##
## Owns the Beatmap for one editing session: consumes
## GameSession.pending_beatmap (falling back to selected_beatmap), loads
## the song audio per extension (AudioStreamWAV/OggVorbis/MP3
## .load_from_file — never load() for user:// paths), tracks the playhead
## with the same headless-safe delta fallback as AudioManager, and exposes
## the add/delete/move/undo/save API that the timeline and transport UI
## drive. All note mutations go through this controller (the timeline only
## draws and emits input); every mutation pushes an undo snapshot first,
## re-sorts via beatmap.sort_notes(), refreshes the info label and the
## timeline, and emits beatmap_changed.
##
## Beats for the timeline are derived as a grid from the cached
## beatmap.bpm/offset_ms (GameSession.last_results is never populated in
## Phase 3, so the grid is the only available "cached beats" source); the
## grid covers duration_ms() plus a 5 s tail so the timeline can scroll
## past the last note.
##
## save() validates the chart first (upload-wizard pattern), confirms
## overwrites of an existing file (Task 8), writes
## user://beatmaps/<id>_<difficulty_lowercase>.json, and on success points
## GameSession.selected_beatmap at it, shows the "Saved!" feedback label,
## and emits save_completed(path). Ctrl+S (the default InputMap's
## save_action) mirrors the Save button.
## Cancel returns to the upload wizard (Phase 5 rewires this to the song
## browser). With no beatmap available the editor shows an error dialog and
## disables every editing control instead of crashing.

const BeatmapScript := preload("res://scripts/core/beatmap.gd")

## Cancel button destination — Phase 5 rewires this to the song browser.
const WIZARD_SCENE_PATH: String = "res://scenes/upload_wizard.tscn"
## Saved-chart folder (contract §8; same constant the wizard writes to).
const BEATMAPS_DIR: String = "user://beatmaps"
## Extra grid beats generated past duration_ms() for timeline scrolling.
const BEAT_TAIL_MS: int = 5000
## Undo stack cap (README: bounded snapshot history).
const MAX_UNDO: int = 50
## Task 6 (Snap to Beat): the beat-magnet radius in milliseconds. A note
## time within this distance of a beat snaps onto it; farther stays put.
## The ONE owner of this constant — the timeline receives the resolved snap
## target from the editor, so nothing else mirrors the value.
const SNAP_THRESHOLD_MS: float = 80.0

## Task 7: multiplicative zoom step for the Zoom In / Zoom Out transport
## buttons (Zoom Out uses 1.0 / ZOOM_STEP).
const ZOOM_STEP: float = 1.5

## Task 7: the scale ZoomLabel reports as 100% — the timeline's default
## px_per_ms. The clamped range (timeline ZOOM_MIN..ZOOM_MAX, 0.01..2.0)
## therefore reads 10%..2000% on the label. The bounds themselves live in
## timeline_control.gd only; this file never duplicates them.
const DEFAULT_PX_PER_MS: float = 0.1

signal beatmap_changed()
signal playhead_changed(time_ms: float)
signal save_completed(path: String)
signal save_failed(message: String)

## The beatmap this editor owns; null until a beatmap is loaded.
var beatmap: BeatmapScript = null
## Beat grid (integer ms) derived from the cached bpm/offset_ms.
var beats_ms: Array[int] = []
## Current playhead position in milliseconds (kept within 0..duration_ms).
var playhead_ms: float = 0.0
## False when no beatmap is loaded (error state): all editing is disabled.
var is_editing: bool = false
## True only while the playhead is actually advancing (not paused/stopped).
var is_playing: bool = false
## Task 6 (Snap to Beat): snap toggle — when true, add_note()/move_note()
## route new note times through _snap_time(), which magnetizes them onto the
## nearest beat within SNAP_THRESHOLD_MS. Mirrored into the timeline's
## snap_enabled (drag guide) and persisted for the session in
## GameSession.editor_snap_enabled.
var snap_enabled: bool = true
## Task 4: index of the note the user selected by clicking the timeline;
## -1 = none. Never allowed to go stale: every chart mutation clears it at
## the _refresh_after_mutation() choke point (sorts shift indices), and it
## is mirrored into the timeline's selected_index highlight.
var selected_index: int = -1
## Task 5: drag state — owned by the editor; the timeline only emits the
## lifecycle signals. _drag_index is -1 when no drag is in flight.
var _drag_index: int = -1
## Task 5: original time (ms) of the dragged note when the drag started.
var _drag_start_time: int = 0
## Task 5: latest preview time (ms) reported by the timeline; committed
## through move_note() on release (never applied during the drag).
var _drag_preview_ms: float = 0.0

@onready var audio_player: AudioStreamPlayer = $AudioPlayer
@onready var timeline: Control = $TimelinePanel/TimelineControl
@onready var info_label: Label = $InfoLabel
@onready var play_button: Button = $TransportBar/PlayButton
@onready var pause_button: Button = $TransportBar/PauseButton
@onready var stop_button: Button = $TransportBar/StopButton
@onready var seek_slider: HSlider = $TransportBar/SeekSlider
@onready var save_button: Button = $BottomBar/SaveButton
@onready var cancel_button: Button = $BottomBar/CancelButton
@onready var add_left_button: Button = $TransportBar/AddLeftButton
@onready var add_right_button: Button = $TransportBar/AddRightButton
@onready var delete_button: Button = $TransportBar/DeleteButton
## Task 6: the snap toggle in the transport bar.
@onready var snap_check: CheckBox = $TransportBar/SnapCheck
## Task 7: zoom controls in the transport bar (out | % | in).
@onready var zoom_out_button: Button = $TransportBar/ZoomOutButton
@onready var zoom_label: Label = $TransportBar/ZoomLabel
@onready var zoom_in_button: Button = $TransportBar/ZoomInButton
## Task 8: post-save feedback and overwrite confirmation.
@onready var saved_label: Label = $SavedLabel
@onready var overwrite_confirm: ConfirmationDialog = $OverwriteConfirm
@onready var saved_timer: Timer = $SavedTimer
@onready var error_dialog: AcceptDialog = $ErrorDialog

## Undo snapshots: {"notes": Array[Dictionary]} — deep copies of the note
## array taken before every mutation (README snapshot model).
var _undo: Array[Dictionary] = []
## True while the transport is paused via stream_paused (resume position).
var _paused: bool = false
## Guard so programmatic slider updates never feed back into seek_ms().
var _syncing_slider: bool = false
## Last known position in ms (monotonic clock for the delta fallback).
var _last_pos_ms: float = 0.0
## Task 8: save destination awaiting overwrite confirmation; "" when no
## confirmation is pending. The confirmation's confirmed signal runs the
## deferred write through _perform_save().
var _pending_save_path: String = ""


func _ready() -> void:
	play_button.pressed.connect(play)
	pause_button.pressed.connect(pause)
	stop_button.pressed.connect(stop)
	seek_slider.value_changed.connect(_on_seek_value_changed)
	save_button.pressed.connect(save)
	cancel_button.pressed.connect(_on_cancel_pressed)
	add_left_button.pressed.connect(_on_add_left_pressed)
	add_right_button.pressed.connect(_on_add_right_pressed)
	delete_button.pressed.connect(_on_delete_pressed)
	# Task 6 wiring: the Snap checkbox drives snap_enabled; the session field
	# is the single source of truth across editor reloads.
	snap_check.toggled.connect(_on_snap_toggled)
	snap_check.button_pressed = GameSession.editor_snap_enabled
	snap_enabled = GameSession.editor_snap_enabled
	# Task 7 wiring: the zoom buttons scale around the timeline's horizontal
	# center; the timeline's zoom_changed signal (fired for the button path
	# AND the wheel path alike) drives the label and playhead centering.
	# Wired before the error-state return below so the label reads 100%
	# even with no beatmap loaded.
	zoom_in_button.pressed.connect(_on_zoom_in_pressed)
	zoom_out_button.pressed.connect(_on_zoom_out_pressed)
	if timeline.has_signal("zoom_changed"):
		timeline.zoom_changed.connect(_on_zoom_changed)
	_update_zoom_label()
	audio_player.finished.connect(_on_audio_finished)
	# Task 2 wiring: the timeline asks the editor to seek, and the editor
	# pushes its playhead into the timeline (guarded, existing style).
	if timeline.has_signal("seek_requested"):
		timeline.seek_requested.connect(_on_timeline_seek_requested)
	# Task 4 wiring: the timeline reports note clicks for selection
	# (guarded the same way as the seek connection above).
	if timeline.has_signal("note_clicked"):
		timeline.note_clicked.connect(_on_note_clicked)
	# Task 5 wiring: the timeline reports the drag lifecycle; the editor owns
	# the drag state and commits the move on release (guarded the same way).
	if timeline.has_signal("note_drag_started"):
		timeline.note_drag_started.connect(_on_note_drag_started)
	if timeline.has_signal("note_dragged"):
		timeline.note_dragged.connect(_on_note_dragged)
	if timeline.has_signal("note_drag_ended"):
		timeline.note_drag_ended.connect(_on_note_drag_ended)
	# Task 5 step 5: mirror the snap flag into the timeline so its drag guide
	# matches the editor (Task 6's snap toggle keeps both in sync).
	if timeline.get("snap_enabled") != null:
		timeline.set("snap_enabled", snap_enabled)
	# Task 6: the snap threshold lives here and nowhere else — hand the
	# resolved value to the timeline so its drag guide never mirrors it.
	if timeline.get("snap_threshold_ms") != null:
		timeline.set("snap_threshold_ms", SNAP_THRESHOLD_MS)
	playhead_changed.connect(_on_playhead_for_timeline)
	# Task 8 wiring: the overwrite confirmation's confirm/cancel buttons drive
	# the deferred write and the silent cancel; the Saved! timer hides the
	# feedback label after its one-shot window. Wired before the error-state
	# return below so Ctrl+S guards and confirmations behave even when no
	# chart is loaded.
	saved_timer.timeout.connect(_on_saved_timer_timeout)
	overwrite_confirm.confirmed.connect(_on_overwrite_confirmed)
	# Cancel / window-close abort silently (no save_failed — the user simply
	# declined), but they must still drop the pending path so a stale target
	# can never leak into a later confirmation (same trio the wizard's
	# long-track dialog wires).
	overwrite_confirm.canceled.connect(_on_overwrite_canceled)
	overwrite_confirm.close_requested.connect(_on_overwrite_canceled)

	# Phase 3 exit criterion: the wizard hands the fresh chart over through
	# pending_beatmap (consumed exactly once); a re-opened editor falls back
	# to the last selected chart. Both null → error state, never a crash.
	var incoming: BeatmapScript = GameSession.pending_beatmap
	if incoming != null:
		GameSession.pending_beatmap = null
	else:
		incoming = GameSession.selected_beatmap
	if incoming == null:
		_show_error("No beatmap loaded. Upload a song first, then open the editor from the wizard.")
		_set_editing_enabled(false)
		# Task 6 step 7: the error state has an empty beat grid too, so the
		# Snap checkbox's disabled + tooltip treatment applies here as well.
		_refresh_snap_availability()
		return
	load_beatmap(incoming, _derive_beats(incoming))


## Adopt p_beatmap as the edited chart: sort its notes, load the audio per
## extension (failure keeps the timeline editable without audio), refresh
## the info label, slider range, and timeline, and re-enable editing.
## p_beats is the beat grid (plain Array; normalized to Array[int]).
func load_beatmap(p_beatmap: BeatmapScript, p_beats: Array) -> void:
	if p_beatmap == null:
		return
	beatmap = p_beatmap
	beats_ms.clear()
	for beat: Variant in p_beats:
		beats_ms.append(int(beat))
	beatmap.sort_notes()
	_undo.clear()
	_paused = false
	is_playing = false
	playhead_ms = 0.0
	_last_pos_ms = 0.0
	# Task 4: a fresh chart never inherits the previous selection (the
	# timeline highlight would otherwise point at an unrelated note).
	set_selected_note(-1)
	if audio_player.stream != null:
		audio_player.stop()
	_load_audio()
	_refresh_info()
	seek_slider.max_value = maxf(float(beatmap.duration_ms()), 1.0)
	_update_slider()
	_set_editing_enabled(true)
	# Task 6: a fresh chart re-derives the beat grid, so the Snap checkbox's
	# availability (empty grid → disabled + tooltip) must be re-evaluated.
	_refresh_snap_availability()
	_refresh_timeline()
	beatmap_changed.emit()


## Beat grid from the cached bpm/offset_ms: offset_ms + n * 60000/bpm for
## every beat up to duration_ms() + BEAT_TAIL_MS (see header note). A
## non-positive bpm falls back to 120 so the loop can never divide by zero
## or spin; the iteration cap guards pathological bpm values.
func _derive_beats(p_beatmap: BeatmapScript) -> Array[int]:
	var beats: Array[int] = []
	var bpm: float = p_beatmap.bpm if p_beatmap.bpm > 0.0 else 120.0
	var interval: float = 60000.0 / bpm
	var horizon: float = float(p_beatmap.duration_ms()) + float(BEAT_TAIL_MS)
	var t: float = float(p_beatmap.offset_ms)
	var guard: int = 0
	while t <= horizon and guard < 100000:
		beats.append(int(round(t)))
		t += interval
		guard += 1
	return beats


## Load beatmap.audio_path by extension and assign it to the player.
## user:// audio must never go through load() (contract §13): each stream
## class exposes its own load_from_file(). Failure (missing file, corrupt
## data, unsupported extension) shows an error but keeps the editor usable
## — the timeline stays editable without audio (task step 4).
func _load_audio() -> void:
	if beatmap == null or beatmap.audio_path.is_empty():
		return
	var path: String = beatmap.audio_path
	var stream: AudioStream = null
	match path.get_extension().to_lower():
		"wav":
			stream = AudioStreamWAV.load_from_file(path)
		"ogg":
			stream = AudioStreamOggVorbis.load_from_file(path)
		"mp3":
			stream = AudioStreamMP3.load_from_file(path)
	if stream == null:
		_show_error("Could not load audio (%s). The timeline stays editable without audio." % path)
		return
	audio_player.stream = stream


## Start or resume playback. Resumes from the paused position when the
## transport was paused; restarts from 0 when the playhead already sits at
## the end. Without a stream the playhead still advances via the _process
## delta fallback, so editing without audio remains possible.
func play() -> void:
	if beatmap == null or not is_editing:
		return
	if _paused and audio_player.is_playing():
		audio_player.stream_paused = false
		_paused = false
		is_playing = true
		return
	if playhead_ms >= float(beatmap.duration_ms()):
		# Finished: restart from the top.
		playhead_ms = 0.0
		_last_pos_ms = 0.0
		_update_slider()
		playhead_changed.emit(playhead_ms)
	if audio_player.stream != null:
		audio_player.stream_paused = false
		audio_player.play(playhead_ms / 1000.0)
	_paused = false
	is_playing = true


## Freeze the playhead at its current position (song clock halts; the
## player keeps its place so play() resumes from the same spot).
func pause() -> void:
	if not is_playing:
		return
	if audio_player.stream != null:
		audio_player.stream_paused = true
	_paused = true
	is_playing = false


## Stop playback but keep the last playhead value (task step 5: stopped
## means "position remembered", not "reset to zero").
func stop() -> void:
	if audio_player.stream != null:
		audio_player.stop()
	_paused = false
	is_playing = false


## Move the playhead to time_ms, clamped to 0..duration_ms. Seeks the
## player when a stream is loaded (preserving the paused state); always
## emits playhead_changed.
func seek_ms(time_ms: float) -> void:
	if beatmap == null:
		return
	var clamped: float = clampf(time_ms, 0.0, float(beatmap.duration_ms()))
	playhead_ms = clamped
	_last_pos_ms = clamped
	if audio_player.stream != null:
		# Godot 4.7.2's AudioStreamPlayer.seek() takes a single argument;
		# preserve the paused state explicitly (same pattern as AudioManager).
		var was_paused: bool = audio_player.stream_paused
		audio_player.seek(clamped / 1000.0)
		if was_paused:
			audio_player.stream_paused = true
	_update_slider()
	playhead_changed.emit(playhead_ms)


## Headless-safe playhead clock, mirroring AudioManager._process: use the
## player's stream position when it advances, otherwise accumulate delta so
## the clock stays monotonic with the dummy audio driver. Ends the run when
## the playhead reaches duration_ms (the contract clamps it there).
func _process(delta: float) -> void:
	if not is_playing:
		return
	if audio_player.stream_paused:
		return
	if audio_player.is_playing():
		var pos_ms: float = audio_player.get_playback_position() * 1000.0
		if pos_ms > _last_pos_ms:
			_last_pos_ms = pos_ms
			playhead_ms = _last_pos_ms
			_emit_playhead()
			_check_playback_end()
			return
	# Position not advancing (headless dummy driver or stream startup):
	# fall back to delta accumulation so the clock stays monotonic.
	_last_pos_ms += delta * 1000.0
	playhead_ms = _last_pos_ms
	_emit_playhead()
	_check_playback_end()


func _emit_playhead() -> void:
	_update_slider()
	playhead_changed.emit(playhead_ms)


## Natural stream end (headed mode): keep the playhead at the end position.
func _on_audio_finished() -> void:
	is_playing = false
	_paused = false
	if beatmap != null:
		playhead_ms = float(beatmap.duration_ms())
		_last_pos_ms = playhead_ms
		_update_slider()
		playhead_changed.emit(playhead_ms)


## Clamp the playhead at duration_ms and stop the transport when reached.
func _check_playback_end() -> void:
	if beatmap == null:
		return
	var duration: float = float(beatmap.duration_ms())
	if playhead_ms >= duration:
		playhead_ms = duration
		_last_pos_ms = duration
		is_playing = false
		_paused = false
		if audio_player.stream != null:
			audio_player.stop()
		_update_slider()
		playhead_changed.emit(playhead_ms)


func _on_seek_value_changed(value: float) -> void:
	if _syncing_slider:
		return
	seek_ms(value)


## Task 2: a left click on the timeline seeks the editor to the clicked time.
func _on_timeline_seek_requested(time_ms: float) -> void:
	seek_ms(time_ms)


## Task 2: push the playhead into the timeline so its marker follows audio.
func _on_playhead_for_timeline(time_ms: float) -> void:
	if timeline.has_method("set_playhead"):
		timeline.set_playhead(time_ms)


## Task 3: the Add Left / Add Right buttons insert a note at the playhead.
func _on_add_left_pressed() -> void:
	add_note("left", playhead_ms)


func _on_add_right_pressed() -> void:
	add_note("right", playhead_ms)


## Task 4: the timeline reports a left click on a note (its index) or on
## empty space (-1). Adopt it as the selection; set_selected_note() mirrors
## it into the timeline's white-outline highlight.
func _on_note_clicked(index: int) -> void:
	set_selected_note(index)


## Task 5 step 1: the timeline started a drag on the note at index — adopt
## the drag state and select it. The control never mutates the chart here.
func _on_note_drag_started(index: int) -> void:
	if beatmap == null or not is_editing:
		return
	if index < 0 or index >= beatmap.notes.size():
		return
	_drag_index = index
	_drag_start_time = int(beatmap.notes[index]["time"])
	_drag_preview_ms = float(_drag_start_time)
	set_selected_note(index)


## Task 5 step 2: preview-only update — beatmap.notes is NOT touched until
## the release commits through move_note().
func _on_note_dragged(index: int, time_ms: float) -> void:
	if index != _drag_index:
		return
	_drag_preview_ms = time_ms


## Task 5 step 3: the drag ended — commit through the shared mutation path
## (move_note routes via _refresh_after_mutation). The drag state stays live
## until move_note() returns: move_note re-resolves the selection itself for
## a drag commit (index == _drag_index, step 6) because the re-sort may have
## shifted the index. A rejected move (duplicate target) mutates nothing and
## keeps the selection the drag started with (step 1 selected it).
func _on_note_drag_ended(index: int) -> void:
	if index != _drag_index:
		_clear_drag_state()
		return
	if beatmap == null or not is_editing \
			or _drag_index < 0 or _drag_index >= beatmap.notes.size():
		_clear_drag_state()
		return
	move_note(_drag_index, _drag_preview_ms)
	_clear_drag_state()


## Task 5: reset the drag state (idempotent).
func _clear_drag_state() -> void:
	_drag_index = -1
	_drag_start_time = 0
	_drag_preview_ms = 0.0


## Task 4: the Delete button removes the selected note — the same path the
## Delete/Backspace keys use. With no selection, delete_note(-1) is a no-op.
func _on_delete_pressed() -> void:
	delete_note(selected_index)


## Task 4: adopt p_index as the selected note and mirror it into the
## timeline highlight. A negative or out-of-range index clears the selection;
## a timeline without the property keeps its own state (defensive Task 2
## style — the property is script-defined, so existence is probed with
## get() — a script property with a getter never reads null — and the
## assignment goes through set()).
func set_selected_note(p_index: int) -> void:
	selected_index = p_index
	if beatmap != null and selected_index >= beatmap.notes.size():
		selected_index = -1
	if timeline != null and timeline.get("selected_index") != null:
		timeline.set("selected_index", selected_index)


## Task 3: A / L add notes at the playhead; Task 4: Delete / Backspace remove
## the selected note. Auto-repeat is ignored, and keys typed into a text
## field (future title/metadata inputs) never reach the editor while it has
## focus.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.echo or not key.pressed:
			return
		var focus: Control = get_viewport().gui_get_focus_owner()
		if focus is LineEdit or focus is TextEdit:
			return
		# Task 8: Ctrl+S mirrors the Save button (gated on is_editing exactly
		# like the button's disabled state). Auto-repeat was already rejected
		# above; save_action is Ctrl+S, which never collides with Esc's
		# pause_action.
		if key.is_action_pressed("save_action"):
			if is_editing:
				save()
			get_viewport().set_input_as_handled()
			return
		match key.keycode:
			KEY_A:
				add_note("left", playhead_ms)
			KEY_L:
				add_note("right", playhead_ms)
			KEY_DELETE:
				delete_note(selected_index)
			KEY_BACKSPACE:
				delete_note(selected_index)


func _update_slider() -> void:
	_syncing_slider = true
	seek_slider.value = clampf(playhead_ms, 0.0, seek_slider.max_value)
	_syncing_slider = false


# --- Note mutations (the editor owns all writes to beatmap.notes) ---


## Append a note at time_ms on side. Returns false (never crashes) for a
## missing beatmap, an unknown side, a non-finite or negative time, or an
## exact duplicate (time, side) — duplicates are invalid per contract §8,
## so the editor prevents them instead of creating an unsavable chart.
func add_note(side: String, time_ms: float) -> bool:
	if beatmap == null or not is_editing:
		return false
	if not BeatmapScript.VALID_SIDES.has(side):
		return false
	if not is_finite(time_ms) or time_ms < 0.0:
		return false
	var note_time: int = int(round(time_ms))
	# Task 6: snap BEFORE storing (and before the duplicate check, so two raw
	# times that snap onto the same beat are correctly treated as duplicates).
	# _snap_time() is the identity when snap is off or the grid is empty.
	note_time = _snap_time(note_time)
	# Task 3: never insert after the song's duration. Negative times are
	# rejected above (Task 1 contract), so the lower clamp is a safety net.
	note_time = clampi(note_time, 0, beatmap.duration_ms())
	if _has_note(note_time, side):
		_status("A %s note already exists at %d ms" % [side, note_time])
		return false
	push_undo()
	beatmap.notes.append({"time": note_time, "side": side})
	beatmap.sort_notes()
	_refresh_after_mutation()
	_scroll_note_into_view(note_time)
	return true


## Task 6 (Snap to Beat): magnetize note times onto the nearest detected
## beat. With snap disabled or an empty beat grid this is the identity;
## otherwise the nearest beat within SNAP_THRESHOLD_MS wins (the task doc's
## exact sketch — the ONLY snap function; no pixel math, no playhead snap).
func _snap_time(time_ms: int) -> int:
	if not snap_enabled or beats_ms.is_empty():
		return time_ms
	var best: int = time_ms
	var best_delta: float = INF
	for beat: int in beats_ms:
		var d: float = absf(float(beat) - float(time_ms))
		if d < best_delta:
			best_delta = d
			best = int(beat)
	if best_delta <= SNAP_THRESHOLD_MS:
		return best
	return time_ms


## Task 6: the Snap checkbox toggled — mirror the flag onto the timeline's
## drag guide and persist it for the session. The button_pressed assignment
## in _ready() fires this signal too; re-assigning the same values back is
## a harmless no-op.
func _on_snap_toggled(pressed: bool) -> void:
	snap_enabled = pressed
	GameSession.editor_snap_enabled = pressed
	if timeline != null and timeline.get("snap_enabled") != null:
		timeline.set("snap_enabled", snap_enabled)
		timeline.queue_redraw()


## Task 7: zoom the timeline by factor, anchoring on anchor_x. anchor_x < 0
## (the default) anchors on the timeline's horizontal center. The clamp to
## ZOOM_MIN..ZOOM_MAX lives in timeline.set_zoom — the single owner of the
## bounds — so this never duplicates them. The zoom_changed signal the
## timeline emits for any actual change refreshes the label and re-centers
## an off-screen playhead; _update_zoom_label() here keeps the direct
## button path in sync per the task doc sketch (idempotent with the signal
## handler, so the two never disagree).
func zoom_by(factor: float, anchor_x: float = -1.0) -> void:
	if timeline == null or not timeline.has_method("set_zoom"):
		return
	var anchor: float = anchor_x
	if anchor < 0.0:
		anchor = timeline.size.x * 0.5
	timeline.set_zoom(float(timeline.get("px_per_ms")) * factor, anchor)
	_update_zoom_label()


## Task 7 step 1: the transport buttons — in scales by ZOOM_STEP, out by
## its reciprocal, both anchored on the timeline center.
func _on_zoom_in_pressed() -> void:
	zoom_by(ZOOM_STEP)


func _on_zoom_out_pressed() -> void:
	zoom_by(1.0 / ZOOM_STEP)


## Task 7: the timeline reports an actual px_per_ms change (button or wheel
## path). Refresh the label and keep the playhead visible.
func _on_zoom_changed(_px_per_ms: float) -> void:
	_update_zoom_label()
	_center_playhead_if_offscreen()


## Task 7 step 3: "%d%%" where 100% is the default 0.1 px/ms scale
## (DEFAULT_PX_PER_MS). Rounded so float dust (0.1 * 1.5) never shows
## 149%; the clamped range reads 10%..2000%.
func _update_zoom_label() -> void:
	if zoom_label == null or timeline == null:
		return
	var current: float = float(timeline.get("px_per_ms"))
	var percent: int = int(round(current / DEFAULT_PX_PER_MS * 100.0))
	zoom_label.text = "%d%%" % percent


## Task 7 step 6: after a zoom the playhead may fall outside the viewport —
## scroll so it sits back in the center (the timeline clamps the result into
## range). Mirrors _scroll_note_into_view's guard style; skipped while the
## playhead is already on screen so anchored zooms never move the view.
func _center_playhead_if_offscreen() -> void:
	if timeline == null \
			or not timeline.has_method("time_to_x") \
			or not timeline.has_method("set_scroll_ms") \
			or not timeline.has_method("visible_duration_ms"):
		return
	var head_x: float = float(timeline.time_to_x(playhead_ms))
	if head_x >= 0.0 and head_x <= timeline.size.x:
		return
	timeline.set_scroll_ms(
			playhead_ms - float(timeline.visible_duration_ms()) / 2.0)


## Task 6 step 7: with no beat grid (no beatmap, or a chart that derived no
## beats) snapping is a no-op — disable the checkbox with an explanatory
## tooltip so the user knows why. Re-evaluated on every load_beatmap() and
## whenever the grid changes; the user's toggle state is preserved either way.
func _refresh_snap_availability() -> void:
	if snap_check == null:
		return
	var has_beats: bool = not beats_ms.is_empty()
	snap_check.disabled = not has_beats
	snap_check.tooltip_text = "" if has_beats \
			else "No beats detected — snapping is unavailable for this chart."


## Transient status line for rejected mutations. The info label doubles as
## the status display; the next successful _refresh_info() overwrites it.
func _status(message: String) -> void:
	if info_label != null:
		info_label.text = message


## Task 3 step 5: keep the playhead where it is — only scroll the timeline
## when the new note falls outside the viewport (center it when it does).
## Guarded like every other timeline interaction (Task 2 defensive style).
func _scroll_note_into_view(note_time: int) -> void:
	if timeline == null \
			or not timeline.has_method("time_to_x") \
			or not timeline.has_method("set_scroll_ms") \
			or not timeline.has_method("visible_duration_ms"):
		return
	var note_x: float = float(timeline.time_to_x(float(note_time)))
	if note_x >= 0.0 and note_x <= timeline.size.x:
		return
	timeline.set_scroll_ms(float(note_time) - float(timeline.visible_duration_ms()) / 2.0)


## Remove the note at index. False for a missing beatmap or out-of-range
## index; success pushes an undo snapshot first. Task 4: the selection is
## cleared by _refresh_after_mutation() (the shared mutation choke point),
## so the highlight never points at a shifted index.
func delete_note(index: int) -> bool:
	if beatmap == null or not is_editing:
		return false
	if index < 0 or index >= beatmap.notes.size():
		return false
	push_undo()
	beatmap.notes.remove_at(index)
	_refresh_after_mutation()
	return true


## Task 5: move the note at index to new_time_ms — the drag-release commit
## path (also callable directly). False — no mutation, no undo entry — for a
## missing beatmap, an out-of-range index, a non-finite or negative time, or
## a move onto another note's (time, side): the collision is reported through
## _status() like add_note's duplicate guard. A valid move is rounded, snapped
## (_snap_time — Task 6's beat magnet; identity when snap is off or the grid
## is empty) and clamped to 0..duration_ms BEFORE push_undo, so the undo entry
## holds the original time. The chart re-sorts
## and refreshes through the choke point. When the call commits an in-flight
## drag (index == _drag_index), the selection is re-resolved by (time, side)
## afterwards because the sort may have shifted the index (Task 5 step 6);
## direct calls keep the choke point's cleared selection.
func move_note(index: int, new_time_ms: float) -> bool:
	if beatmap == null or not is_editing:
		return false
	if index < 0 or index >= beatmap.notes.size():
		return false
	if not is_finite(new_time_ms) or new_time_ms < 0.0:
		return false
	var note_time: int = int(round(new_time_ms))
	# Task 6: snap BEFORE storing and before push_undo (the undo entry must
	# hold the original time). _snap_time() is the identity when snap is off
	# or the grid is empty.
	note_time = _snap_time(note_time)
	# Task 3/5: never move past the song's duration; negative times are
	# rejected above, so the lower clamp is a safety net (add_note pattern).
	note_time = clampi(note_time, 0, beatmap.duration_ms())
	var side: String = str(beatmap.notes[index]["side"])
	if _has_note(note_time, side, index):
		_status("A %s note already exists at %d ms" % [side, note_time])
		return false
	var drag_commit: bool = index == _drag_index
	push_undo()
	beatmap.notes[index]["time"] = note_time
	beatmap.sort_notes()
	_refresh_after_mutation()
	if drag_commit:
		# Task 5 step 6: the re-sort may have shifted the index — re-resolve
		# the selection by (committed time, side) so the highlight follows.
		set_selected_note(_find_note_index(note_time, side))
	return true


## Task 5 step 6 helper: the current index of the note at (note_time, side),
## or -1 when no note matches. Used to re-resolve the selection after a drag
## commit shifted the indices through the re-sort.
func _find_note_index(note_time: int, side: String) -> int:
	for i: int in range(beatmap.notes.size()):
		var note: Dictionary = beatmap.notes[i]
		if int(note["time"]) == note_time and str(note["side"]) == side:
			return i
	return -1


## True when a note with (note_time, side) exists; except_index skips the
## note being moved so a move onto its own position is not a collision.
func _has_note(note_time: int, side: String, except_index: int = -1) -> bool:
	for i: int in range(beatmap.notes.size()):
		if i == except_index:
			continue
		var note: Dictionary = beatmap.notes[i]
		if int(note["time"]) == note_time and str(note["side"]) == side:
			return true
	return false


## Snapshot the current note array before a mutation (deep copy; the
## snapshot must not alias the live array). Bounded at MAX_UNDO entries.
func push_undo() -> void:
	_undo.append({"notes": beatmap.notes.duplicate(true)})
	if _undo.size() > MAX_UNDO:
		_undo.pop_front()


## Restore the most recent snapshot (re-sorted, then refreshed + emitted).
## A no-op when the undo stack is empty.
func undo() -> void:
	if _undo.is_empty() or beatmap == null:
		return
	var snapshot: Dictionary = _undo.pop_back()
	beatmap.notes = snapshot["notes"]
	beatmap.sort_notes()
	_refresh_after_mutation()


func _refresh_after_mutation() -> void:
	# Task 4: every mutation re-sorts or reorders the chart, which can shift
	# or invalidate the selected index — clear the selection at this single
	# choke point (task-04 pitfall: "do not keep selected_index after a sort;
	# re-resolve or clear it"). delete_note's clear requirement is covered
	# here too, before the timeline is re-fed.
	set_selected_note(-1)
	_refresh_info()
	_refresh_timeline()
	beatmap_changed.emit()


## Info line: title, difficulty, and note count (acceptance criterion 1).
func _refresh_info() -> void:
	if beatmap == null:
		info_label.text = "No beatmap loaded"
		return
	info_label.text = "%s — %s — %d notes" % [
			beatmap.title, beatmap.difficulty, beatmap.notes.size()]


## Push the current state to the timeline control. The call stays guarded by
## has_method (defensive style; the Task 2 script always provides it).
func _refresh_timeline() -> void:
	if beatmap == null:
		return
	seek_slider.max_value = maxf(float(beatmap.duration_ms()), 1.0)
	if timeline.has_method("set_data"):
		timeline.set_data(beatmap.notes, beats_ms, beatmap.duration_ms())


## Task 8: the canonical save destination for this chart — the same string
## save() writes to, exposed so tests (and later flows) can check existence
## without duplicating the naming rule. Per the task sketch only the
## difficulty segment is lowercased; the id is already lowercase by the
## contract's ^[a-z0-9_]+$ rule.
func beatmap_path() -> String:
	return "%s/%s_%s.json" % [BEATMAPS_DIR, beatmap.id, beatmap.difficulty.to_lower()]


## Validate the chart, confirm overwriting an existing file (Task 8), write
## user://beatmaps/<id>_<difficulty_lowercase>.json, and hand it to
## GameSession on success (README data flow). Any failure emits save_failed
## with a friendly message and shows the error dialog; success additionally
## shows the "Saved!" feedback label. When the target file already exists
## this opens the overwrite confirmation and defers the write to
## _perform_save() (the confirmation's confirmed signal drives it).
func save() -> void:
	var message: String = ""
	if beatmap == null:
		message = "No beatmap loaded."
		save_failed.emit(message)
		_show_error(message)
		return
	var problems: PackedStringArray = beatmap.validate()
	if not problems.is_empty():
		message = "Chart validation failed: " + "; ".join(problems)
		save_failed.emit(message)
		_show_error(message)
		return
	# Contract §8 storage rule: user data lives under user:// — make sure the
	# folder exists first (same convention as the upload wizard).
	var dir_err: Error = DirAccess.make_dir_recursive_absolute(BEATMAPS_DIR)
	if dir_err != OK and dir_err != ERR_ALREADY_EXISTS:
		message = "Could not create the beatmaps folder (error %d)." % dir_err
		save_failed.emit(message)
		_show_error(message)
		return
	var save_path: String = beatmap_path()
	# Task 8: overwriting ALWAYS asks first — no force flag, no silent clobber.
	if FileAccess.file_exists(save_path):
		_pending_save_path = save_path
		overwrite_confirm.dialog_text = "A beatmap already exists at %s. Overwrite it?" % save_path
		overwrite_confirm.popup_centered()
		return
	_perform_save(save_path)


## The post-confirmation write (Task 8): separated from save() so headless
## tests can drive it directly without a blocking modal. Sorts the notes
## (idempotent on already-sorted data), writes the file, and only reports
## success AFTER the Error check — never before.
func _perform_save(path: String) -> void:
	if beatmap == null:
		var message: String = "No beatmap loaded."
		save_failed.emit(message)
		_show_error(message)
		return
	beatmap.sort_notes()
	var save_err: Error = beatmap.save_to_file(path)
	if save_err != OK:
		var message: String = "Could not save: %s" % error_string(save_err)
		save_failed.emit(message)
		_show_error(message)
		return
	GameSession.selected_beatmap = beatmap
	_show_saved_feedback()
	save_completed.emit(path)


## Task 8: "Saved!" feedback for one shot window (the SavedTimer hides the
## label on timeout). A one_shot Timer node is used instead of a
## SceneTreeTimer so the callback dies with the editor and can never fire
## into a freed node (documented deviation from the sketch's either/or).
func _show_saved_feedback() -> void:
	saved_label.visible = true
	saved_timer.start()


func _on_saved_timer_timeout() -> void:
	saved_label.visible = false


## Task 8: the overwrite confirmation's confirm button runs the deferred
## write; cancel (or a window close) is silent — no save_failed, the user
## simply declined — but the pending target is dropped either way.
func _on_overwrite_confirmed() -> void:
	var path: String = _pending_save_path
	_pending_save_path = ""
	if path.is_empty():
		return
	_perform_save(path)


func _on_overwrite_canceled() -> void:
	_pending_save_path = ""


## Enable or disable every editing control. The no-beatmap error state calls
## this with false (task step 3); Task 9's regenerate flow reuses it.
func _set_editing_enabled(enabled: bool) -> void:
	is_editing = enabled
	save_button.disabled = not enabled
	cancel_button.disabled = not enabled
	play_button.disabled = not enabled
	pause_button.disabled = not enabled
	stop_button.disabled = not enabled
	seek_slider.editable = enabled


## Cancel leaves the editor and returns to the upload wizard. Phase 5
## rewires this to the song browser once the menu flow exists.
func _on_cancel_pressed() -> void:
	get_tree().change_scene_to_file(WIZARD_SCENE_PATH)


## Log and surface a friendly error in the shared dialog.
func _show_error(message: String) -> void:
	push_error("[BeatmapEditor] %s" % message)
	error_dialog.dialog_text = message
	error_dialog.popup_centered()


## Task step 8: stop the player, release the stream, and disconnect every
## signal this controller wired up (guarded so re-entry is safe).
func _exit_tree() -> void:
	if audio_player != null:
		if audio_player.is_playing():
			audio_player.stop()
		audio_player.stream = null
		if audio_player.finished.is_connected(_on_audio_finished):
			audio_player.finished.disconnect(_on_audio_finished)
	if play_button != null and play_button.pressed.is_connected(play):
		play_button.pressed.disconnect(play)
	if pause_button != null and pause_button.pressed.is_connected(pause):
		pause_button.pressed.disconnect(pause)
	if stop_button != null and stop_button.pressed.is_connected(stop):
		stop_button.pressed.disconnect(stop)
	if seek_slider != null and seek_slider.value_changed.is_connected(_on_seek_value_changed):
		seek_slider.value_changed.disconnect(_on_seek_value_changed)
	if save_button != null and save_button.pressed.is_connected(save):
		save_button.pressed.disconnect(save)
	if cancel_button != null and cancel_button.pressed.is_connected(_on_cancel_pressed):
		cancel_button.pressed.disconnect(_on_cancel_pressed)
	# Task 3 wiring teardown (guarded, same pattern as above).
	if add_left_button != null and add_left_button.pressed.is_connected(_on_add_left_pressed):
		add_left_button.pressed.disconnect(_on_add_left_pressed)
	if add_right_button != null and add_right_button.pressed.is_connected(_on_add_right_pressed):
		add_right_button.pressed.disconnect(_on_add_right_pressed)
	# Task 4 wiring teardown (guarded, same pattern as above).
	if delete_button != null and delete_button.pressed.is_connected(_on_delete_pressed):
		delete_button.pressed.disconnect(_on_delete_pressed)
	# Task 6 wiring teardown (guarded, same pattern as above).
	if snap_check != null and snap_check.toggled.is_connected(_on_snap_toggled):
		snap_check.toggled.disconnect(_on_snap_toggled)
	# Task 7 wiring teardown (guarded, same pattern as above).
	if zoom_in_button != null and zoom_in_button.pressed.is_connected(_on_zoom_in_pressed):
		zoom_in_button.pressed.disconnect(_on_zoom_in_pressed)
	if zoom_out_button != null and zoom_out_button.pressed.is_connected(_on_zoom_out_pressed):
		zoom_out_button.pressed.disconnect(_on_zoom_out_pressed)
	if timeline != null and timeline.has_signal("zoom_changed") \
			and timeline.zoom_changed.is_connected(_on_zoom_changed):
		timeline.zoom_changed.disconnect(_on_zoom_changed)
	if timeline != null and timeline.has_signal("note_clicked") \
			and timeline.note_clicked.is_connected(_on_note_clicked):
		timeline.note_clicked.disconnect(_on_note_clicked)
	# Task 5 wiring teardown (guarded, same pattern as above).
	if timeline != null and timeline.has_signal("note_drag_started") \
			and timeline.note_drag_started.is_connected(_on_note_drag_started):
		timeline.note_drag_started.disconnect(_on_note_drag_started)
	if timeline != null and timeline.has_signal("note_dragged") \
			and timeline.note_dragged.is_connected(_on_note_dragged):
		timeline.note_dragged.disconnect(_on_note_dragged)
	if timeline != null and timeline.has_signal("note_drag_ended") \
			and timeline.note_drag_ended.is_connected(_on_note_drag_ended):
		timeline.note_drag_ended.disconnect(_on_note_drag_ended)
	# Task 2 wiring teardown (guarded, same pattern as above).
	if timeline != null and timeline.has_signal("seek_requested") \
			and timeline.seek_requested.is_connected(_on_timeline_seek_requested):
		timeline.seek_requested.disconnect(_on_timeline_seek_requested)
	if playhead_changed.is_connected(_on_playhead_for_timeline):
		playhead_changed.disconnect(_on_playhead_for_timeline)
	# Task 8 wiring teardown (guarded, same pattern as above): the saved
	# timer and the overwrite confirmation are the only new connections.
	if saved_timer != null and saved_timer.timeout.is_connected(_on_saved_timer_timeout):
		saved_timer.timeout.disconnect(_on_saved_timer_timeout)
	if overwrite_confirm != null \
			and overwrite_confirm.confirmed.is_connected(_on_overwrite_confirmed):
		overwrite_confirm.confirmed.disconnect(_on_overwrite_confirmed)
	if overwrite_confirm != null \
			and overwrite_confirm.canceled.is_connected(_on_overwrite_canceled):
		overwrite_confirm.canceled.disconnect(_on_overwrite_canceled)
	if overwrite_confirm != null \
			and overwrite_confirm.close_requested.is_connected(_on_overwrite_canceled):
		overwrite_confirm.close_requested.disconnect(_on_overwrite_canceled)