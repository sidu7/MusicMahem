extends Control
## TimelineControl — the beatmap editor's drawing surface (Phase 4 Task 2,
## Issue #78).
##
## Draws the beat grid, the notes (contract colors, one lane per side), the
## playhead, and mm:ss time labels; translates mouse positions to chart time
## via the README formulas:
##   time_to_x(t) = (t - scroll_ms) * px_per_ms
##   x_to_time(x) = scroll_ms + x / px_per_ms
##
## The control only draws and emits input: it never mutates beatmap.notes and
## never references autoloads. The editor pushes the playhead via
## set_playhead() (no _process polling) and drives set_data() on every chart
## change. Left click emits seek_requested and note_clicked (Task 4: the hit
## note's index, or -1 for empty space); the wheel zooms around the cursor
## via set_zoom(). Task 5 (drag-to-move): a left press on a note that then
## moves more than DRAG_THRESHOLD_PX starts a drag — the control emits
## note_drag_started / note_dragged (clamped preview time) / note_drag_ended
## and draws the note at the preview position, but still never mutates the
## chart; the editor commits the move on release.

## Emitted when the user left-clicks the timeline; argument is the clicked
## chart time in ms (editor decides whether to seek/clamp).
signal seek_requested(time_ms: float)
## Emitted on a left click (Task 4): the index of the first note whose drawn
## rect contains the click, or -1 when the click hit empty space. The editor
## adopts the index as its selection; the control itself never mutates notes.
signal note_clicked(index: int)
## Task 5 (drag-to-move): emitted when a left press on a note becomes a drag
## (pointer moved past DRAG_THRESHOLD_PX). Argument is the pressed note's
## index; the editor adopts it as the drag target and selection.
signal note_drag_started(index: int)
## Task 5: emitted on every mouse move during a drag with the clamped preview
## chart time (0..duration_ms). The editor stores it; nothing mutates yet.
signal note_dragged(index: int, time_ms: float)
## Task 5: emitted on left release after a drag. The editor commits the move
## through move_note(); the control clears its drag state right after.
signal note_drag_ended(index: int)
## Task 7: emitted whenever px_per_ms actually changes (including the clamp
## inside set_zoom landing on a new value). Carries the NEW px_per_ms. The
## editor listens to drive the ZoomLabel and the playhead centering — this
## is the single notification point for BOTH the button path (editor
## zoom_by) and the wheel path (which calls set_zoom directly here).
signal zoom_changed(px_per_ms: float)

## Horizontal zoom: chart milliseconds per pixel (clamped to 0.01..2.0).
var px_per_ms: float = 0.1
## Chart time (ms) at the left edge of the viewport; always clamped to
## 0..max(0, duration - visible) after every change.
var scroll_ms: float = 0.0
## Playhead position in ms, pushed by the editor (never polled here).
var playhead_ms: float = 0.0
## Backing storage for the selected_index property below.
var _selected_index: int = -1
## Index of the note the editor has selected (-1 = none; Task 4). Assignment
## redraws so the white selection outline follows the editor's selection.
var selected_index: int:
	get:
		return _selected_index
	set(value):
		if _selected_index == value:
			return
		_selected_index = value
		queue_redraw()

## Vertical center of the LEFT note lane (contract red).
const LANE_LEFT_Y: float = 40.0
## Vertical center of the RIGHT note lane (contract blue).
const LANE_RIGHT_Y: float = 100.0
## Note marker half-extents (drawn as a 2*W x 2*H rect centered on the time).
const NOTE_HALF_W: float = 7.0
const NOTE_HALF_H: float = 12.0
## Wheel zoom multiplier per notch (Task 2 step 6).
const WHEEL_ZOOM_FACTOR: float = 1.2

## Task 5 step 4: the pointer must move more than this many px with the left
## button held (after pressing a note) before a drag starts; smaller motions
## stay plain clicks (select + seek, Task 2/4 contract).
const DRAG_THRESHOLD_PX: float = 3.0

## Zoom bounds (Task 2 step 6: clampf(new_px_per_ms, 0.01, 2.0)).
const ZOOM_MIN: float = 0.01
const ZOOM_MAX: float = 2.0

## Left note fill — contract color (AGENTS.md §3.2).
const COLOR_LEFT: Color = Color(0.90, 0.20, 0.20)
## Right note fill — contract color (AGENTS.md §3.2).
const COLOR_RIGHT: Color = Color(0.20, 0.40, 0.90)
## Playhead line color (bright, distinct from beats/notes).
const COLOR_PLAYHEAD: Color = Color(1.0, 0.85, 0.2)
## Task 5 step 5: vertical snap-guide color drawn while dragging with snap
## enabled. Task 6: the guide now sits on the NEAREST BEAT while the preview
## is within snap_threshold_ms of it (the editor owns the threshold and
## pushes it via the snap_threshold_ms property — never mirrored here), and
## hides entirely when the preview is outside the threshold or the grid is
## empty.
const COLOR_SNAP_GUIDE: Color = Color(0.4, 1.0, 0.9, 0.8)

## Chart notes this control draws (shallow copies of the editor's arrays).
var _notes: Array = []
## Beat grid in integer ms (shallow copy of what set_data received).
var _beats_ms: Array = []
## Chart duration in ms (scroll clamp bound).
var _duration_ms: float = 0.0

## Task 5 step 5: snap flag mirrored from the editor (the editor owns
## snap_enabled; this only drives the guide line drawn during a drag).
var snap_enabled: bool = true
## Task 6: snap threshold in ms, pushed by the editor (the ONE owner of the
## constant is scripts/ui/beatmap_editor.gd::SNAP_THRESHOLD_MS — never
## mirrored into a second literal). The guide shows while the drag preview
## is within this distance of a beat and sits ON that beat.
var snap_threshold_ms: float = 80.0

## Task 5 drag state. _drag_button_down tracks the left press; _drag_note_index
## is the note under it (-1 for empty space or no press); _dragging turns true
## once the pointer passes DRAG_THRESHOLD_PX; _drag_preview_ms is the latest
## clamped preview time. The control never mutates the chart.
var _drag_button_down: bool = false
var _drag_note_index: int = -1
var _dragging: bool = false
var _drag_preview_ms: float = 0.0
var _drag_press_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	# _gui_input only fires with STOP (task doc pitfall); set per the doc.
	mouse_filter = Control.MOUSE_FILTER_STOP


## Adopt the chart to draw: notes (Array of {time:int, side:String}), the
## beat grid (integer ms), and the duration in ms. Stores shallow duplicates,
## clamps scroll_ms into range, and requests a redraw.
func set_data(notes: Array, beats_ms: Array, duration_ms: float) -> void:
	_notes = notes.duplicate()
	_beats_ms = beats_ms.duplicate()
	_duration_ms = duration_ms
	# Task 5: a chart re-feed invalidates any in-flight drag index (the editor
	# re-feeds during the drag commit itself, after note_drag_ended already
	# fired — clearing twice is harmless and idempotent).
	_clear_drag_state()
	set_scroll_ms(scroll_ms)
	queue_redraw()


## Push the playhead position in ms (editor-owned clock; never polled here).
## A repeated value is a no-op so redundant pushes cost no redraws.
func set_playhead(time_ms: float) -> void:
	if time_ms == playhead_ms:
		return
	playhead_ms = time_ms
	queue_redraw()


## Set the scroll position in ms, clamped to 0..max(0, duration - visible).
## Called by the timeline's HScrollBar (value_changed) and after zoom/data.
func set_scroll_ms(value: float) -> void:
	scroll_ms = clampf(value, 0.0, maxf(0.0, _duration_ms - visible_duration_ms()))
	queue_redraw()


## Zoom to new_px_per_ms while keeping the chart time under anchor_x stable
## (Task 2 step 6), then clamp scroll and redraw. Task 7: when the clamped
## px_per_ms actually differs from the previous value, emit zoom_changed so
## the editor can refresh the ZoomLabel and re-center an off-screen playhead
## (the wheel path reaches here directly, bypassing editor zoom_by).
func set_zoom(new_px_per_ms: float, anchor_x: float) -> void:
	var t: float = x_to_time(anchor_x)
	var previous: float = px_per_ms
	px_per_ms = clampf(new_px_per_ms, ZOOM_MIN, ZOOM_MAX)
	scroll_ms = t - anchor_x / px_per_ms
	set_scroll_ms(scroll_ms)
	if px_per_ms != previous:
		zoom_changed.emit(px_per_ms)


## Chart time (ms) to viewport x (README formula).
func time_to_x(time_ms: float) -> float:
	return (time_ms - scroll_ms) * px_per_ms


## Viewport x to chart time (ms) (README formula).
func x_to_time(x: float) -> float:
	return scroll_ms + x / px_per_ms


## Visible chart span in ms for the current width/zoom (README formula).
func visible_duration_ms() -> float:
	return size.x / px_per_ms


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		# Task 5: motion only matters while a tracked press is alive.
		_handle_drag_motion(event as InputEventMouseMotion)
		return
	if event is InputEventMouseButton:
		var btn: InputEventMouseButton = event
		if btn.button_index == MOUSE_BUTTON_LEFT:
			if btn.pressed:
				_handle_left_press(btn.position)
			else:
				_handle_left_release(btn.position)
			accept_event()
			return
		match btn.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				set_zoom(px_per_ms * WHEEL_ZOOM_FACTOR, btn.position.x)
			MOUSE_BUTTON_WHEEL_DOWN:
				set_zoom(px_per_ms / WHEEL_ZOOM_FACTOR, btn.position.x)
			_:
				return
		accept_event()


## Task 5: a left press always reports the click (Task 4: note index or -1)
## and the seek (Task 2), and starts tracking a potential drag when it hit a
## note. The drag itself only begins once the pointer moves past
## DRAG_THRESHOLD_PX (_handle_drag_motion), so a plain click never mutates
## anything and a press on empty space can never start a drag.
func _handle_left_press(pos: Vector2) -> void:
	_drag_button_down = true
	_drag_press_pos = pos
	_dragging = false
	_drag_note_index = _hit_test_note(pos)
	if _drag_note_index >= 0:
		_drag_preview_ms = clampf(x_to_time(pos.x), 0.0, _duration_ms)
	note_clicked.emit(_drag_note_index)
	seek_requested.emit(x_to_time(pos.x))


## Task 5 step 4: with a note press tracked, the first motion past
## DRAG_THRESHOLD_PX starts the drag (note_drag_started); every later motion
## emits the clamped preview time (note_dragged, Task 5 step 5) and redraws
## the note at the preview x. The chart itself is never touched here.
func _handle_drag_motion(motion: InputEventMouseMotion) -> void:
	if not _drag_button_down or _drag_note_index < 0:
		return
	if not _dragging:
		if motion.position.distance_to(_drag_press_pos) <= DRAG_THRESHOLD_PX:
			return
		_dragging = true
		note_drag_started.emit(_drag_note_index)
	_drag_preview_ms = clampf(x_to_time(motion.position.x), 0.0, _duration_ms)
	note_dragged.emit(_drag_note_index, _drag_preview_ms)
	queue_redraw()


## Task 5 step 3 (timeline side): the left release commits the drag — emit
## note_drag_ended (the editor calls move_note with the preview time) and
## clear the drag state so the next press starts fresh.
func _handle_left_release(_pos: Vector2) -> void:
	if _dragging and _drag_note_index >= 0:
		note_drag_ended.emit(_drag_note_index)
	_clear_drag_state()
	queue_redraw()


## Reset every drag-tracking variable (release, chart re-feed, or a fresh
## press). Idempotent.
func _clear_drag_state() -> void:
	_drag_button_down = false
	_dragging = false
	_drag_note_index = -1
	_drag_preview_ms = 0.0


## Index of the first note whose drawn rect contains p, or -1 for empty
## space. The Rect2 mirrors _draw() exactly (same extents, same lane Y per
## side), so a hit here is a hit on the pixel the user saw.
func _hit_test_note(p: Vector2) -> int:
	for i: int in range(_notes.size()):
		var note_dict: Dictionary = _notes[i]
		var nx: float = time_to_x(float(note_dict["time"]))
		var lane_y: float = LANE_LEFT_Y if str(note_dict["side"]) == "left" else LANE_RIGHT_Y
		var rect := Rect2(nx - NOTE_HALF_W, lane_y - NOTE_HALF_H,
				2.0 * NOTE_HALF_W, 2.0 * NOTE_HALF_H)
		if rect.has_point(p):
			return i
	return -1


## Task 6 helper (pure, testable): the millisecond time of the nearest beat
## to preview_ms when the preview is within snap_threshold_ms of it, else -1
## (meaning "no guide"). Millisecond comparison only — never pixel math.
## The caller (_draw) maps the returned time through time_to_x(); nothing
## here touches the drag state, so tests can probe it directly.
func snap_guide_time_ms(preview_ms: float) -> int:
	if _beats_ms.is_empty():
		return -1
	var best: int = -1
	var best_delta: float = INF
	for beat: Variant in _beats_ms:
		var d: float = absf(float(beat) - preview_ms)
		if d < best_delta:
			best_delta = d
			best = int(beat)
	if best_delta > snap_threshold_ms:
		return -1
	return best


func _draw() -> void:
	# Background.
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.10, 0.11, 0.13))
	# Vertical beat lines (subtle, full height).
	var beat_color := Color(1.0, 1.0, 1.0, 0.12)
	for beat: Variant in _beats_ms:
		var bx: float = time_to_x(float(beat))
		if bx < 0.0 or bx > size.x:
			continue
		draw_line(Vector2(bx, 0.0), Vector2(bx, size.y), beat_color, 1.0)
	# Horizontal lane lines (one per side).
	var lane_color := Color(1.0, 1.0, 1.0, 0.25)
	draw_line(Vector2(0.0, LANE_LEFT_Y), Vector2(size.x, LANE_LEFT_Y), lane_color, 1.0)
	draw_line(Vector2(0.0, LANE_RIGHT_Y), Vector2(size.x, LANE_RIGHT_Y), lane_color, 1.0)
	# Notes: filled rects centered on (time_to_x(time), lane_y), culled
	# outside the viewport plus a half-note margin. The selected note (Task 4)
	# additionally gets a white outline. Task 5: while dragging, the note's
	# home slot stays visible as a ghost and the solid marker follows the
	# preview position (drawn after the loop so it renders on top).
	var cull_min: float = -2.0 * NOTE_HALF_W - 4.0
	var cull_max: float = size.x + 2.0 * NOTE_HALF_W + 4.0
	for i: int in range(_notes.size()):
		var note_dict: Dictionary = _notes[i]
		var lane_y: float = LANE_LEFT_Y if str(note_dict["side"]) == "left" else LANE_RIGHT_Y
		var fill: Color = COLOR_LEFT if str(note_dict["side"]) == "left" else COLOR_RIGHT
		var nx: float = time_to_x(float(note_dict["time"]))
		if nx < cull_min or nx > cull_max:
			continue
		var note_rect := Rect2(nx - NOTE_HALF_W, lane_y - NOTE_HALF_H,
				2.0 * NOTE_HALF_W, 2.0 * NOTE_HALF_H)
		if _dragging and i == _drag_note_index:
			draw_rect(note_rect, Color(fill.r, fill.g, fill.b, 0.35))
			continue
		draw_rect(note_rect, fill)
		if i == selected_index:
			draw_rect(note_rect, Color.WHITE, false, 2.0)
	# Task 5: the drag preview marker plus the vertical snap guide (step 5).
	if _dragging and _drag_note_index >= 0 and _drag_note_index < _notes.size():
		var preview_dict: Dictionary = _notes[_drag_note_index]
		var preview_lane_y: float = LANE_LEFT_Y if str(preview_dict["side"]) == "left" else LANE_RIGHT_Y
		var preview_fill: Color = COLOR_LEFT if str(preview_dict["side"]) == "left" else COLOR_RIGHT
		var preview_x: float = time_to_x(_drag_preview_ms)
		var preview_rect := Rect2(preview_x - NOTE_HALF_W, preview_lane_y - NOTE_HALF_H,
				2.0 * NOTE_HALF_W, 2.0 * NOTE_HALF_H)
		draw_rect(preview_rect, preview_fill)
		draw_rect(preview_rect, Color.WHITE, false, 2.0)
		# Task 6: while dragging with snap on, draw the guide on the NEAREST
		# BEAT whenever the preview is within snap_threshold_ms of it; hide
		# the guide entirely otherwise (and when the grid is empty).
		if snap_enabled:
			var guide_ms: int = snap_guide_time_ms(_drag_preview_ms)
			if guide_ms >= 0:
				var guide_x: float = time_to_x(float(guide_ms))
				draw_line(Vector2(guide_x, 0.0), Vector2(guide_x, size.y),
						COLOR_SNAP_GUIDE, 1.0)
	# Playhead (bright, full height).
	var px: float = time_to_x(playhead_ms)
	draw_line(Vector2(px, 0.0), Vector2(px, size.y), COLOR_PLAYHEAD, 2.0)
	_draw_time_labels()


## mm:ss labels every 1000 ms across the visible range. A label within ~24 px
## of the previous one is skipped so extreme zoom-out never smears (at the
## default 0.1 px/ms the spacing is 100 px, so every second is drawn).
func _draw_time_labels() -> void:
	var font: Font = get_theme_default_font()
	if font == null:
		return
	var first_ms: float = ceilf(scroll_ms / 1000.0) * 1000.0
	var last_ms: float = scroll_ms + visible_duration_ms()
	var last_x: float = -1000.0
	for ms: float in range(first_ms, last_ms, 1000.0):
		var lx: float = time_to_x(ms)
		if lx - last_x < 24.0:
			continue
		last_x = lx
		var label: String = "%02d:%02d" % [int(ms / 60000.0), int(ms / 1000.0) % 60]
		draw_string(font, Vector2(lx + 3.0, 14.0), label,
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12)