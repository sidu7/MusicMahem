## NoteBase — Base class for all note instances.
## Handles positioning, hit/miss state, and movement toward the hit zone.
class_name NoteBase extends Node2D

enum NoteType { LEFT, RIGHT }

@export var note_type: NoteType = NoteType.LEFT
var beat_time: float = 0.0
var is_hit: bool = false
var is_missed: bool = false
var judgment: String = ""  # "Perfect", "Good", "Ok", "Poor", "Miss", ""

# Runtime values (set at scene start)
var hit_zone_x: float = 0.0
var scroll_speed: float = 200.0  # pixels per second
var song_time: float = 0.0

# Visual reference (set by child scene)
var note_visual: Node2D


func _ready() -> void:
	# Try to find visual child if not assigned
	if note_visual == null:
		note_visual = get_node_or_null("NoteVisual")


func update_position(current_song_time: float) -> void:
	"""Position note based on time difference from hit zone.
	
	Notes scroll from right to left. When beat_time == current_song_time,
	the note should be exactly at hit_zone_x.
	"""
	song_time = current_song_time
	var time_diff: float = beat_time - song_time
	position.x = hit_zone_x + time_diff * scroll_speed


func set_hit_zone(x: float) -> void:
	hit_zone_x = x
	update_position(song_time)


func mark_hit(j: String) -> void:
	is_hit = true
	judgment = j


func mark_miss() -> void:
	if not is_hit and not is_missed:
		is_missed = true
		judgment = "Miss"


func is_active() -> bool:
	"""Note is active if it hasn't been hit or missed."""
	return not is_hit and not is_missed


func should_auto_miss(auto_miss_time: float) -> bool:
	"""Return true if the note has passed the miss threshold."""
	var time_diff: float = beat_time - song_time
	return time_diff < -0.2  # 200ms past the hit zone


func get_screen_position() -> Vector2:
	"""Convert 2D position to screen-space for effects."""
	return global_position
