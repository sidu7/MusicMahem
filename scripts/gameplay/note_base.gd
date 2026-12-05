class_name NoteBase
extends Node2D
## Note Base Class — reusable for all rhythm notes.
## Notes are positioned by the gameplay controller using the song clock.
## Never move notes with `position.x -= speed * delta`; that drifts against audio.


## Emitted when the note is successfully hit.
signal hit_emitted(note: Node2D)
## Emitted when the note passes the hit zone without being hit.
signal miss_emitted(note: Node2D)


## Which side this note belongs to ("left" or "right").
@export var side: String = "left"
## Chart time in milliseconds (when the note must reach the hit zone).
@export var chart_time_ms: float = 0.0
## Speed in pixels/second (overrides the default 420.0 if set).
@export var note_speed: float = 420.0

## Whether this note has been hit (final state).
var is_hit: bool = false
## Whether this note has been missed (final state).
var is_missed: bool = false


## Initialize the note after spawning.
## Called by the gameplay controller after setting side, chart_time_ms, note_speed.
func setup(p_side: String, p_time_ms: float, p_speed: float) -> void:
	side = p_side
	chart_time_ms = p_time_ms
	note_speed = p_speed
	position.y = 360.0
	_apply_side_visual()


## Apply the contract side colors to the note body:
## LEFT = red Color(0.90, 0.20, 0.20), RIGHT = blue Color(0.20, 0.40, 0.90).
## Single source of truth — the gameplay controller must not set colors itself.
func _apply_side_visual() -> void:
	var body: ColorRect = get_node_or_null("Body")
	if body == null:
		return
	if side == "left":
		body.color = Color(0.90, 0.20, 0.20, 1.0)
	else:
		body.color = Color(0.20, 0.40, 0.90, 1.0)


## Update this note's position based on the song clock.
## Formula: position.x = HIT_ZONE_X + ((chart_time_ms - song_time_ms) / 1000.0) * note_speed
func update_position(song_time_ms: float) -> void:
	var delta_ms: float = chart_time_ms - song_time_ms
	position.x = 280.0 + (delta_ms / 1000.0) * note_speed


## Compute the timing delta between this note's chart time and the song clock.
func timing_delta_ms(song_time_ms: float) -> float:
	return chart_time_ms - song_time_ms


## Register a hit on this note (idempotent).
## Sets is_hit, emits hit_emitted(self), then queue_free().
func mark_hit() -> void:
	if is_hit or is_missed:
		return
	is_hit = true
	hit_emitted.emit(self)
	queue_free()


## Register a miss on this note (idempotent).
## Sets is_missed, emits miss_emitted(self), then queue_free().
func mark_miss() -> void:
	if is_hit or is_missed:
		return
	is_missed = true
	miss_emitted.emit(self)
	queue_free()


## Legacy: register a hit with optional side validation.
## Kept for backward compatibility; prefer mark_hit().
func hit(expected_side: String = "") -> void:
	if is_hit or is_missed:
		return
	if expected_side != "" and expected_side != side:
		return
	is_hit = true
	hit_emitted.emit(self)
	queue_free()


## Legacy: register a miss.
## Kept for backward compatibility; prefer mark_miss().
func miss() -> void:
	if is_hit or is_missed:
		return
	is_missed = true
	miss_emitted.emit(self)
	queue_free()


## Get the current pixel distance from the hit zone.
func get_distance_to_hit_zone(song_time_ms: float) -> float:
	var delta_ms: float = timing_delta_ms(song_time_ms)
	return abs(delta_ms / 1000.0 * note_speed)
