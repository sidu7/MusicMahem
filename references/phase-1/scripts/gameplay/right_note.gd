class_name RightNote extends NoteBase
"""Blue RIGHT note ΓÇö hit zone on the right side of the drum."""


func _ready() -> void:
	note_type = NoteType.RIGHT
	if is_instance_valid(note_visual) and note_visual is ColorRect:
		note_visual.color = Color("#3B8BFF")
