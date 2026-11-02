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
	# Root
	var root := Node2D.new()
	root.name = "Gameplay"
	root.set_script(load("res://scripts/gameplay/gameplay.gd"))

	# Background
	var bg := ColorRect.new()
	bg.name = "Background"
	bg.color = Color("#1A1A2E")
	bg.position = Vector2(0.0, 0.0)
	bg.size = Vector2(1280.0, 720.0)
	root.add_child(bg)
	bg.owner = root

	# Note Container
	var note_container := Node2D.new()
	note_container.name = "NoteContainer"
	root.add_child(note_container)
	note_container.owner = root

	# Drum Visual
	var drum := Node2D.new()
	drum.name = "DrumVisual"
	drum.set_script(load("res://scripts/gameplay/drum.gd"))
	drum.position = Vector2(640.0, 520.0)
	root.add_child(drum)
	drum.owner = root

	# Input Manager
	var input_mgr := Node.new()
	input_mgr.name = "InputManager"
	input_mgr.set_script(load("res://scripts/gameplay/input_manager.gd"))
	root.add_child(input_mgr)
	input_mgr.owner = root

	# Scoring System
	var scoring := Node.new()
	scoring.name = "ScoringSystem"
	scoring.set_script(load("res://scripts/gameplay/scoring_system.gd"))
	root.add_child(scoring)
	scoring.owner = root

	# HUD (CanvasLayer)
	var hud_root := CanvasLayer.new()
	hud_root.name = "HUD"
	root.add_child(hud_root)
	hud_root.owner = root

	# HUD layout
	var hud_margin := MarginContainer.new()
	hud_margin.name = "MarginContainer"
	hud_margin.anchor_right = 1.0
	hud_margin.anchor_bottom = 1.0
	hud_root.add_child(hud_margin)
	hud_margin.owner = hud_root

	var hud_vbox := VBoxContainer.new()
	hud_vbox.name = "VBoxContainer"
	hud_vbox.anchor_right = 1.0
	hud_vbox.anchor_bottom = 1.0
	hud_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hud_margin.add_child(hud_vbox)
	hud_vbox.owner = hud_root

	# Score label
	var score_label := Label.new()
	score_label.name = "ScoreLabel"
	score_label.text = "Score: 0"
	score_label.add_theme_font_size_override("font_size", 24)
	score_label.add_theme_color_override("font_color", Color.WHITE)
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.size_flags_horizontal = Control.SIZE_FILL
	hud_vbox.add_child(score_label)
	score_label.owner = hud_root

	# Combo container
	var combo_container := Control.new()
	combo_container.name = "ComboContainer"
	combo_container.size_flags_horizontal = Control.SIZE_FILL
	combo_container.size_flags_vertical = Control.SIZE_EXPAND
	hud_vbox.add_child(combo_container)
	combo_container.owner = hud_root

	# Combo label
	var combo_label := Label.new()
	combo_label.name = "ComboLabel"
	combo_label.text = "0 Combo"
	combo_label.add_theme_font_size_override("font_size", 48)
	combo_label.add_theme_color_override("font_color", Color("#FFD700"))
	combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	combo_label.size_flags_horizontal = Control.SIZE_FILL
	combo_label.visible = false
	combo_container.add_child(combo_label)
	combo_label.owner = hud_root

	# Judgment label
	var judgment_label := Label.new()
	judgment_label.name = "JudgmentLabel"
	judgment_label.text = ""
	judgment_label.add_theme_font_size_override("font_size", 36)
	judgment_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	judgment_label.size_flags_horizontal = Control.SIZE_FILL
	hud_vbox.add_child(judgment_label)
	judgment_label.owner = hud_root

	# Pack and save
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
