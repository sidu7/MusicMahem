## Scene builder: gameplay.tscn
## Generates the main gameplay scene with all required nodes.
## Usage: Run headless via `godot --headless -s res://tools/builders/gameplay_builder.gd`

extends SceneTree

const SCENE_PATH: String = "res://scenes/gameplay.tscn"


func _init() -> void:
	print("[GameplayBuilder] Creating gameplay.tscn...")
	_build_gameplay_scene()
	print("[GameplayBuilder] Done!")
	quit()


func _build_gameplay_scene() -> void:
	# Root node with gameplay script.
	var root := Node2D.new()
	root.name = "Gameplay"
	root.set_script(preload("res://scripts/gameplay/gameplay.gd"))

	# Background.
	var bg := ColorRect.new()
	bg.name = "Background"
	bg.color = Color("#1A1A2E")
	bg.position = Vector2(0.0, 0.0)
	bg.size = Vector2(1280.0, 720.0)
	root.add_child(bg)
	bg.owner = root

	# Note container for spawned notes.
	var note_container := Node2D.new()
	note_container.name = "NoteContainer"
	root.add_child(note_container)
	note_container.owner = root

	# HUD CanvasLayer.
	var hud := Node.new()
	hud.name = "HUD"
	var hud_scene := preload("res://scenes/hud.tscn")
	if hud_scene != null:
		var hud_instance := hud_scene.instantiate()
		if hud_instance != null:
			root.add_child(hud_instance)
			hud_instance.owner = root

	# Pack and save.
	var packed := PackedScene.new()
	var result := packed.pack(root)
	if result != OK:
		push_error("[GameplayBuilder] Failed to pack scene: %d" % result)
		return

	result = ResourceSaver.save(packed, SCENE_PATH)
	if result != OK:
		push_error("[GameplayBuilder] Failed to save scene: %d" % result)
		return

	print("[GameplayBuilder] Scene saved to: " + SCENE_PATH)
