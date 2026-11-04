## Scene builder: gameplay.tscn
## Generates the main gameplay scene with all required nodes:
## background, note container, hit zone marker, drum, HUD, and judgment overlay.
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

	# Hit zone marker (Marker2D at hit zone x position).
	var hit_zone_marker := Marker2D.new()
	hit_zone_marker.name = "HitZoneMarker"
	hit_zone_marker.position = Vector2(640.0, 0.0)
	root.add_child(hit_zone_marker)
	hit_zone_marker.owner = root

	# Hit zone visual indicator (glowing vertical bar).
	var hit_zone_visual := ColorRect.new()
	hit_zone_visual.name = "HitZoneVisual"
	hit_zone_visual.color = Color("#FFFFFF", 0.4)
	hit_zone_visual.position = Vector2(638.0, 0.0)
	hit_zone_visual.size = Vector2(4.0, 720.0)
	root.add_child(hit_zone_visual)
	hit_zone_visual.owner = root

	# Drum instance.
	var drum_scene: PackedScene = preload("res://scenes/drum.tscn")
	var drum_instance: Node2D = drum_scene.instantiate()
	drum_instance.name = "Drum"
	drum_instance.position = Vector2(640.0, 360.0)
	root.add_child(drum_instance)
	drum_instance.owner = root

	# UI CanvasLayer (HUD + Judgment).
	var ui_layer := CanvasLayer.new()
	ui_layer.name = "UILayer"
	root.add_child(ui_layer)
	ui_layer.owner = root

	# HUD.
	var hud_scene: PackedScene = preload("res://scenes/hud.tscn")
	var hud_instance: CanvasLayer = hud_scene.instantiate()
	hud_instance.name = "HUD"
	ui_layer.add_child(hud_instance)
	hud_instance.owner = ui_layer

	# Judgment display.
	var judgment_scene: PackedScene = preload("res://scenes/judgment.tscn")
	var judgment_instance: CanvasLayer = judgment_scene.instantiate()
	judgment_instance.name = "Judgment"
	ui_layer.add_child(judgment_instance)
	judgment_instance.owner = ui_layer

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
