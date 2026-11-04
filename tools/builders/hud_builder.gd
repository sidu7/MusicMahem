## Scene builder: hud.tscn
## Generates the HUD CanvasLayer with score and combo labels.
## Usage: Run headless via `godot --headless -s res://tools/builders/hud_builder.gd`

extends SceneTree

const SCENE_PATH: String = "res://scenes/hud.tscn"


func _init() -> void:
	print("[HUDBuilder] Creating hud.tscn...")
	_build_hud_scene()
	print("[HUDBuilder] Done!")
	quit()


func _build_hud_scene() -> void:
	# Root CanvasLayer with HUD script.
	var root := CanvasLayer.new()
	root.name = "HUD"
	root.set_script(preload("res://scripts/ui/hud.gd"))

	# Score label (top-right).
	var score_label := Label.new()
	score_label.name = "ScoreLabel"
	score_label.text = "0"
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	score_label.anchor_right = 1.0
	score_label.offset_top = 10.0
	score_label.offset_bottom = 50.0
	score_label.offset_right = -10.0
	score_label.add_theme_font_size_override("font_size", 24)
	root.add_child(score_label)
	score_label.owner = root

	# Combo label (center).
	var combo_label := Label.new()
	combo_label.name = "ComboLabel"
	combo_label.text = ""
	combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	combo_label.offset_left = -80.0
	combo_label.offset_right = 80.0
	combo_label.offset_top = -20.0
	combo_label.offset_bottom = 40.0
	combo_label.add_theme_font_size_override("font_size", 48)
	root.add_child(combo_label)
	combo_label.owner = root

	# Pack and save.
	var packed := PackedScene.new()
	var result := packed.pack(root)
	if result != OK:
		push_error("[HUDBuilder] Failed to pack scene: %d" % result)
		return

	result = ResourceSaver.save(packed, SCENE_PATH)
	if result != OK:
		push_error("[HUDBuilder] Failed to save scene: %d" % result)
		return

	print("[HUDBuilder] Scene saved to: " + SCENE_PATH)
