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
	root.set_script(preload("res://scripts/gameplay/note_base.gd"))

	# Visual body (white note).
	var body := ColorRect.new()
	body.name = "Body"
	body.color = Color(0.9, 0.2, 0.2, 1.0)
	body.position = Vector2(-20.0, -20.0)
	body.size = Vector2(40.0, 40.0)
	root.add_child(body)
	body.owner = root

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
