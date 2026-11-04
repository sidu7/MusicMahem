## Scene builder: drum.tscn
## Generates a placeholder Taiko drum with red (left) and blue (right) halves.
## Usage: Run headless via `godot --headless -s res://tools/builders/drum_builder.gd`

extends SceneTree

const SCENE_PATH: String = "res://scenes/drum.tscn"


func _init() -> void:
	print("[DrumBuilder] Creating drum.tscn...")
	_build_drum_scene()
	print("[DrumBuilder] Done!")
	quit()


func _build_drum_scene() -> void:
	# Root Node2D.
	var root := Node2D.new()
	root.name = "Drum"

	# Red half-circle (LEFT zone) — left half of the drum.
	var left_half := ColorRect.new()
	left_half.name = "LeftHalf"
	left_half.color = Color("#FF4444")
	left_half.position = Vector2(-60.0, -60.0)
	left_half.size = Vector2(60.0, 120.0)
	root.add_child(left_half)
	left_half.owner = root

	# Blue half-circle (RIGHT zone) — right half of the drum.
	var right_half := ColorRect.new()
	right_half.name = "RightHalf"
	right_half.color = Color("#4488FF")
	right_half.position = Vector2(0.0, -60.0)
	right_half.size = Vector2(60.0, 120.0)
	root.add_child(right_half)
	right_half.owner = root

	# Center circle outline for drum look.
	var center_circle := ColorRect.new()
	center_circle.name = "CenterCircle"
	center_circle.color = Color("#222233")
	center_circle.position = Vector2(-15.0, -15.0)
	center_circle.size = Vector2(30.0, 30.0)
	root.add_child(center_circle)
	center_circle.owner = root

	# Center ring (thinner, lighter).
	var center_ring := ColorRect.new()
	center_ring.name = "CenterRing"
	center_ring.color = Color("#888899")
	center_ring.position = Vector2(-8.0, -8.0)
	center_ring.size = Vector2(16.0, 16.0)
	root.add_child(center_ring)
	center_ring.owner = root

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
