## Scene builder: rank_screen.tscn
## Generates the post-song rank screen: a full-rect Control root with a dim
## overlay and a centered panel holding the rank letter, score, stats,
## accuracy, and a Back button (Phase 2 Task 6, Issue #67).
## Usage: Run headless via `godot --headless -s res://tools/builders/rank_screen_builder.gd`

extends SceneTree

const SCENE_PATH: String = "res://scenes/rank_screen.tscn"


func _init() -> void:
	print("[RankScreenBuilder] Creating rank_screen.tscn...")
	_build_rank_screen_scene()
	print("[RankScreenBuilder] Done!")
	quit()


func _build_rank_screen_scene() -> void:
	# Root Control with rank_screen.gd script — full-rect, stops mouse
	# propagation so the dim overlay blocks clicks to the game beneath.
	var root := Control.new()
	root.name = "RankScreen"
	root.set_script(preload("res://scripts/ui/rank_screen.gd"))
	root.anchor_right = 1.0
	root.anchor_bottom = 1.0
	root.mouse_filter = Control.MOUSE_FILTER_STOP

	# DimOverlay — semi-transparent black covering the whole screen.
	var dim := ColorRect.new()
	dim.name = "DimOverlay"
	dim.color = Color(0.0, 0.0, 0.0, 0.6)
	dim.anchor_right = 1.0
	dim.anchor_bottom = 1.0
	root.add_child(dim)
	dim.owner = root

	# Panel — centered results panel (340x300 around screen center).
	var panel := Panel.new()
	panel.name = "Panel"
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -170.0
	panel.offset_right = 170.0
	panel.offset_top = -150.0
	panel.offset_bottom = 150.0
	root.add_child(panel)
	panel.owner = root

	# RankLabel — large rank letter at the top of the panel.
	var rank_label := Label.new()
	rank_label.name = "RankLabel"
	rank_label.offset_left = 10.0
	rank_label.offset_top = 10.0
	rank_label.offset_right = -10.0
	rank_label.offset_bottom = 100.0
	rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rank_label.add_theme_font_size_override("font_size", 64)
	rank_label.text = "S"
	panel.add_child(rank_label)
	rank_label.owner = root

	# ScoreLabel — final score line.
	var score_label := Label.new()
	score_label.name = "ScoreLabel"
	score_label.offset_left = 10.0
	score_label.offset_top = 105.0
	score_label.offset_right = -10.0
	score_label.offset_bottom = 140.0
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.add_theme_font_size_override("font_size", 24)
	score_label.text = "Score: 0"
	panel.add_child(score_label)
	score_label.owner = root

	# StatsLabel — max combo and judgment counts (two lines).
	var stats_label := Label.new()
	stats_label.name = "StatsLabel"
	stats_label.offset_left = 10.0
	stats_label.offset_top = 145.0
	stats_label.offset_right = -10.0
	stats_label.offset_bottom = 215.0
	stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_label.add_theme_font_size_override("font_size", 18)
	stats_label.text = "Max Combo: 0\nPerfect: 0   Good: 0   Miss: 0"
	panel.add_child(stats_label)
	stats_label.owner = root

	# AccuracyLabel — accuracy percentage.
	var accuracy_label := Label.new()
	accuracy_label.name = "AccuracyLabel"
	accuracy_label.offset_left = 10.0
	accuracy_label.offset_top = 220.0
	accuracy_label.offset_right = -10.0
	accuracy_label.offset_bottom = 250.0
	accuracy_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	accuracy_label.add_theme_font_size_override("font_size", 22)
	accuracy_label.text = "Accuracy: 100.0%"
	panel.add_child(accuracy_label)
	accuracy_label.owner = root

	# BackButton — bottom center of the panel.
	var back_button := Button.new()
	back_button.name = "BackButton"
	back_button.offset_left = -60.0
	back_button.offset_top = 255.0
	back_button.offset_right = 60.0
	back_button.offset_bottom = 290.0
	back_button.text = "Back"
	panel.add_child(back_button)
	back_button.owner = root

	# Pack & save.
	var scene := PackedScene.new()
	var result := scene.pack(root)
	if result != OK:
		push_error("[RankScreenBuilder] Failed to pack scene: %d" % result)
		return

	result = ResourceSaver.save(scene, SCENE_PATH)
	if result != OK:
		push_error("[RankScreenBuilder] Failed to save scene: %d" % result)
		return

	print("[RankScreenBuilder] Scene saved to: " + SCENE_PATH)