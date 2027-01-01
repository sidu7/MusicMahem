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
## via set_zoom(). note_drag_started / note_dragged / note_drag_ended are the
## hand-off surface for later tasks and remain declared but never emitted.

## Emitted when the user left-clicks the timeline; argument is the clicked
## chart time in ms (editor decides whether to seek/clamp).
signal seek_requested(time_ms: float)
## Emitted on a left click (Task 4): the index of the first note whose drawn
## rect contains the click, or -1 when the click hit empty space. The editor
## adopts the index as its selection; the control itself never mutates notes.
signal note_clicked(index: int)
## Hand-off surface for Tasks 3-7 (drag-to-move). NOT emitted by Task 2.
signal note_drag_started(index: int)
## Hand-off surface for Tasks 3-7 (drag-to-move). NOT emitted by Task 2.
signal note_dragged(index: int, time_ms: float)
## Hand-off surface for Tasks 3-7 (drag-to-move). NOT emitted by Task 2.
signal note_drag_ended(index: int)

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

## Zoom bounds (Task 2 step 6: clampf(new_px_per_ms, 0.01, 2.0)).
const ZOOM_MIN: float = 0.01
const ZOOM_MAX: float = 2.0

## Left note fill — contract color (AGENTS.md §3.2).
const COLOR_LEFT: Color = Color(0.90, 0.20, 0.20)
## Right note fill — contract color (AGENTS.md §3.2).
const COLOR_RIGHT: Color = Color(0.20, 0.40, 0.90)
## Playhead line color (bright, distinct from beats/notes).
const COLOR_PLAYHEAD: Color = Color(1.0, 0.85, 0.2)

## Chart notes this control draws (shallow copies of the editor's arrays).
var _notes: Array = []
## Beat grid in integer ms (shallow copy of what set_data received).
var _beats_ms: Array = []
## Chart duration in ms (scroll clamp bound).
var _duration_ms: float = 0.0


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
## (Task 2 step 6), then clamp scroll and redraw.
func set_zoom(new_px_per_ms: float, anchor_x: float) -> void:
	var t: float = x_to_time(anchor_x)
	px_per_ms = clampf(new_px_per_ms, ZOOM_MIN, ZOOM_MAX)
	scroll_ms = t - anchor_x / px_per_ms
	set_scroll_ms(scroll_ms)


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
	if event is InputEventMouseButton and event.pressed:
		var btn: InputEventMouseButton = event
		match btn.button_index:
			MOUSE_BUTTON_LEFT:
				# Task 4: report the clicked note (first hit in array order,
				# or -1 for empty space) so the editor can select/deselect.
				# The seek itself keeps the Task 2 contract (every left press
				# seeks to the clicked time).
				note_clicked.emit(_hit_test_note(btn.position))
				seek_requested.emit(x_to_time(btn.position.x))
			MOUSE_BUTTON_WHEEL_UP:
				set_zoom(px_per_ms * WHEEL_ZOOM_FACTOR, btn.position.x)
			MOUSE_BUTTON_WHEEL_DOWN:
				set_zoom(px_per_ms / WHEEL_ZOOM_FACTOR, btn.position.x)
			_:
				return
		accept_event()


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
	# additionally gets a white outline.
	var cull_min: float = -2.0 * NOTE_HALF_W - 4.0
	var cull_max: float = size.x + 2.0 * NOTE_HALF_W + 4.0
	for i: int in range(_notes.size()):
		var note_dict: Dictionary = _notes[i]
		var nx: float = time_to_x(float(note_dict["time"]))
		if nx < cull_min or nx > cull_max:
			continue
		var lane_y: float = LANE_LEFT_Y if str(note_dict["side"]) == "left" else LANE_RIGHT_Y
		var fill: Color = COLOR_LEFT if str(note_dict["side"]) == "left" else COLOR_RIGHT
		var note_rect := Rect2(nx - NOTE_HALF_W, lane_y - NOTE_HALF_H,
				2.0 * NOTE_HALF_W, 2.0 * NOTE_HALF_H)
		draw_rect(note_rect, fill)
		if i == selected_index:
			draw_rect(note_rect, Color.WHITE, false, 2.0)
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