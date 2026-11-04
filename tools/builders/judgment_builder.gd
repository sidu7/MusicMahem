## Scene builder: judgment.tscn
## Generates the Judgment Display CanvasLayer.
## Usage: Run headless via `godot --headless -s res://tools/builders/judgment_builder.gd`

extends SceneTree

const SCENE_PATH: String = "res://scenes/judgment.tscn"


func _init() -> void:
	print("[JudgmentBuilder] Creating judgment.tscn...")
	_build_judgment_scene()
	print("[JudgmentBuilder] Done!")
	quit()


func _build_judgment_scene() -> void:
	# Root CanvasLayer with judgment script.
	var root := CanvasLayer.new()
	root.name = "Judgment"
	root.set_script(preload("res://scripts/ui/judgment.gd"))

	# Judgment label.
	var judgment_label := Label.new()
	judgment_label.name = "JudgmentLabel"
	judgment_label.text = ""
	root.add_child(judgment_label)
	judgment_label.owner = root

	# Pack and save.
	var packed := PackedScene.new()
	var result := packed.pack(root)
	if result != OK:
		push_error("[JudgmentBuilder] Failed to pack scene: %d" % result)
		return

	result = ResourceSaver.save(packed, SCENE_PATH)
	if result != OK:
		push_error("[JudgmentBuilder] Failed to save scene: %d" % result)
		return

	print("[JudgmentBuilder] Scene saved to: " + SCENE_PATH)
