## Scene builder: drum.tscn
## Generates a drum visual scene: Node2D root with two half-drum ColorRect children
## (LeftHalf = red, RightHalf = blue).
## Usage: Run headless via `godot --headless -s res://tools/builders/drum_builder.gd`

extends SceneTree

const SCENE_PATH: String = "res://scenes/drum.tscn"


func _init() -> void:
	print("[DrumBuilder] Creating drum.tscn...")
	_build_drum_scene()
	print("[DrumBuilder] Done!")
	quit()


func _build_drum_scene() -> void:
	# Root node
	var root := Node2D.new()
	root.name = "DrumVisual"
	root.position = Vector2(640.0, 520.0)  # Center-bottom of 1280x720 view

	# Left half - red
	var left_half := ColorRect.new()
	left_half.name = "LeftHalf"
	left_half.color = Color("#FF3B3B")
	left_half.position = Vector2(-50.0, -50.0)
	left_half.size = Vector2(50.0, 100.0)
	root.add_child(left_half)
	left_half.owner = root

	# Right half - blue
	var right_half := ColorRect.new()
	right_half.name = "RightHalf"
	right_half.color = Color("#3B8BFF")
	right_half.position = Vector2(0.0, -50.0)
	right_half.size = Vector2(50.0, 100.0)
	root.add_child(right_half)
	right_half.owner = root

	# Center line (divider)
	var divider := ColorRect.new()
	divider.name = "Divider"
	divider.color = Color.WHITE
	divider.position = Vector2(-0.5, -50.0)
	divider.size = Vector2(1.0, 100.0)
	root.add_child(divider)
	divider.owner = root

	# Pack and save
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
