class_name LeftNote extends NoteBase
"""Red LEFT note ΓÇö hit zone on the left side of the drum."""


func _ready() -> void:
	note_type = NoteType.LEFT
	if is_instance_valid(note_visual) and note_visual is ColorRect:
		note_visual.color = Color("#FF3B3B")
