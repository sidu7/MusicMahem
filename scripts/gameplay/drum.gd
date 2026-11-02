class_name DrumVisual extends Node2D
"""Central drum visual with LEFT (red) and RIGHT (blue) halves."""

signal note_hit(note_type: NoteBase.NoteType)


func hit(note_type: NoteBase.NoteType) -> void:
	var is_left: bool = (note_type == NoteBase.NoteType.LEFT)
	var target_name: String = "LeftHalf" if is_left else "RightHalf"
	var target: Node = get_node_or_null(target_name)
	if not is_instance_valid(target):
		return

	# Squash animation
	var tween := create_tween()
	tween.tween_property(target, "scale", Vector2(1.3, 0.7), 0.04)
	tween.tween_property(target, "modulate:a", 1.0, 0.04)
	tween.tween_property(target, "scale", Vector2(1.0, 1.0), 0.12)
	tween.tween_property(target, "modulate:a", 0.7, 0.12)

	# Flash the entire drum
	var flash_tween := create_tween()
	flash_tween.tween_property(self, "modulate:a", 1.0, 0.05)
	flash_tween.tween_property(self, "modulate:a", 0.0, 0.1)

	# Emit signal for SFX (future)
	note_hit.emit(note_type)


func _process(_delta: float) -> void:
	# Subtle idle breathing effect
	var breath: float = sin(get_tree().time * 2.0) * 0.02
	scale = Vector2(1.0 + breath, 1.0 + breath)
