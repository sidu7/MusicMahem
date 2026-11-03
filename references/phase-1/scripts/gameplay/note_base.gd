class_name NoteBase extends Node2D
"""Base class for all note instances. Handles positioning and hit/miss."""


enum NoteType { LEFT, RIGHT }

@export var note_type: NoteType = NoteType.LEFT

var beat_time: float = 0.0
var is_hit: bool = false
var judgment: String = ""

# Runtime values (set at scene start)
var hit_zone_x: float = 0.0
var scroll_speed: float = 200.0
var song_time: float = 0.0

# Visual reference
var note_visual: Node


func _ready() -> void:
	if has_node("NoteVisual"):
		note_visual = get_node("NoteVisual") as Node2D


func update_position(current_song_time: float) -> void:
	song_time = current_song_time
	var time_diff: float = beat_time - current_song_time

	# Notes spawn to the right, move left toward hit zone
	position.x = hit_zone_x + (time_diff * scroll_speed)

	# Fade out as note approaches hit zone
	if time_diff < 0.1 and time_diff >= 0.0:
		if is_instance_valid(note_visual) and note_visual is ColorRect:
			var alpha: float = 1.0 - ((0.1 - time_diff) / 0.1) * 0.5
			note_visual.color.a = alpha

	# Hide if far behind the hit zone
	if time_diff < -0.3:
		visible = false


func hit() -> void:
	if is_hit:
		return
	is_hit = true


func miss() -> void:
	if is_hit:
		return
	is_hit = true
	judgment = "Miss"
