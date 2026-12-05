## Scene builder: drum.tscn
## Generates a Taiko drum with red (left) and blue (right) halves.
## Usage: Run headless via `godot --headless -s res://tools/builders/drum_builder.gd`

extends SceneTree

const SCENE_PATH: String = "res://scenes/drum.tscn"


func _init() -> void:
	print("[DrumBuilder] Creating drum.tscn...")
	_build_drum_scene()
	print("[DrumBuilder] Done!")
	quit()


func _build_drum_scene() -> void:
	# Root Node2D with drum_visual script.
	var root := Node2D.new()
	root.name = "Drum"
	root.set_script(preload("res://scripts/ui/drum_visual.gd"))

	# Drum visual will draw itself in _draw().
	# No children needed — it's a self-drawing node.

	# Pack and save.
	var packed := PackedScene.new()
	var result := packed.pack(root)
	if result != OK:
		push_error("[DrumBuilder] Failed to pack scene: %d" % result)
		return

	result = ResourceSaver.save(packed, SCENE_PATH)
	if result != OK:
		push_error("[DrumBuilder] Failed to save scene: %d" % result)
		return

	print("[DrumBuilder] Scene saved to: " + SCENE_PATH)
