## Scene builder: note_base.tscn
## Generates a simple note scene with the note_base.gd script and default collision shape.
## Usage: Run headless via `godot --headless -s res://tools/builders/note_base_builder.gd`

extends SceneTree

const SCENE_PATH: String = "res://scenes/note_base.tscn"


func _init() -> void:
	print("[NoteBaseBuilder] Creating note_base.tscn...")
	_build_note_base_scene()
	print("[NoteBaseBuilder] Done!")
	quit()


func _build_note_base_scene() -> void:
	# Root node with note_base script.
	var root := Node2D.new()
	root.name = "NoteBase"
	root.set_script(preload("res://scripts/core/note_base.gd"))

	# Default collision shape (40x40).
	var shape := RectangleShape2D.new()
	shape.size = Vector2(40.0, 40.0)

	var coll := CollisionShape2D.new()
	coll.name = "CollisionShape2D"
	coll.shape = shape
	root.add_child(coll)
	coll.owner = root

	# Pack and save.
	var packed := PackedScene.new()
	var result := packed.pack(root)
	if result != OK:
		push_error("[NoteBaseBuilder] Failed to pack scene: %d" % result)
		return

	result = ResourceSaver.save(packed, SCENE_PATH)
	if result != OK:
		push_error("[NoteBaseBuilder] Failed to save scene: %d" % result)
		return

	print("[NoteBaseBuilder] Scene saved to: " + SCENE_PATH)
