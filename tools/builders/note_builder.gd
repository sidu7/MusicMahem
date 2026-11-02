## Scene builder: note.tscn
## Generates a simple note scene: Node2D root with a ColorRect "NoteVisual" child.
## Usage: Run headless via `godot --headless -s res://tools/builders/note_builder.gd`

extends SceneTree

const SCENE_PATH: String = "res://scenes/note.tscn"


func _init() -> void:
	print("[NoteBuilder] Creating note.tscn...")
	_build_note_scene()
	print("[NoteBuilder] Done!")
	quit()


func _build_note_scene() -> void:
	# Root node
	var root := Node2D.new()
	root.name = "Note"

	# NoteVisual - a colored rectangle
	var visual := ColorRect.new()
	visual.name = "NoteVisual"
	visual.color = Color.WHITE
	visual.position = Vector2(0.0, 0.0)
	visual.size = Vector2(32.0, 32.0)
	root.add_child(visual)
	visual.owner = root

	# Pack and save
	var packed := PackedScene.new()
	var result := packed.pack(root)
	if result != OK:
		push_error("[NoteBuilder] Failed to pack scene: %d" % result)
		return

	result = ResourceSaver.save(packed, SCENE_PATH)
	if result != OK:
		push_error("[NoteBuilder] Failed to save scene: %d" % result)
		return

	print("[NoteBuilder] Scene saved to: " + SCENE_PATH)
