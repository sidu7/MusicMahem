## Scene builder: gameplay.tscn
## Generates the main gameplay scene with all required nodes:
## background, note container, capture window, note lane, drum, HUD, and judgment overlay.
## Layout: capture window (left), note lane (right), drum (bottom center).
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
	var gameplay_script: Script = preload("res://scripts/gameplay/gameplay.gd")
	if gameplay_script == null:
		push_error("[GameplayBuilder] Failed to preload gameplay.gd")
		return
	root.set_script(gameplay_script)
	print("[GameplayBuilder] Root script set: %s" % gameplay_script.resource_path)

	# Background.
	var bg := ColorRect.new()
	bg.name = "Background"
	bg.color = Color("#1A1A2E")
	bg.position = Vector2(0.0, 0.0)
	bg.size = Vector2(1280.0, 720.0)
	root.add_child(bg)
	bg.owner = root

	# --- Note lane (right of capture window) ---
	# LaneContainer must be added before NoteContainer so that the
	# lane background renders behind the notes (Godot Z-order = tree order).
	var lane_container := Node2D.new()
	lane_container.name = "LaneContainer"
	root.add_child(lane_container)
	lane_container.owner = root

	var lane_background := ColorRect.new()
	lane_background.name = "LaneBackground"
	lane_background.position = Vector2(300.0, 320.0)
	lane_background.size = Vector2(800.0, 80.0)
	lane_background.color = Color(0.05, 0.05, 0.1, 0.85)
	lane_container.add_child(lane_background)
	lane_background.owner = root

	var lane_top_border := ColorRect.new()
	lane_top_border.name = "LaneTopBorder"
	lane_top_border.position = Vector2(300.0, 319.0)
	lane_top_border.size = Vector2(800.0, 2.0)
	lane_top_border.color = Color(0.4, 0.4, 0.5, 0.7)
	lane_container.add_child(lane_top_border)
	lane_top_border.owner = root

	var lane_bottom_border := ColorRect.new()
	lane_bottom_border.name = "LaneBottomBorder"
	lane_bottom_border.position = Vector2(300.0, 399.0)
	lane_bottom_border.size = Vector2(800.0, 2.0)
	lane_bottom_border.color = Color(0.4, 0.4, 0.5, 0.7)
	lane_container.add_child(lane_bottom_border)
	lane_bottom_border.owner = root

	var lane_left_border := ColorRect.new()
	lane_left_border.name = "LaneLeftBorder"
	lane_left_border.position = Vector2(299.0, 320.0)
	lane_left_border.size = Vector2(2.0, 80.0)
	lane_left_border.color = Color(0.5, 0.5, 0.6, 0.5)
	lane_container.add_child(lane_left_border)
	lane_left_border.owner = root

	var lane_right_border := ColorRect.new()
	lane_right_border.name = "LaneRightBorder"
	lane_right_border.position = Vector2(1099.0, 320.0)
	lane_right_border.size = Vector2(2.0, 80.0)
	lane_right_border.color = Color(0.5, 0.5, 0.6, 0.5)
	lane_container.add_child(lane_right_border)
	lane_right_border.owner = root

	# --- Capture window (left side, where notes disappear) ---
	var capture_window := Node2D.new()
	capture_window.name = "CaptureWindow"
	root.add_child(capture_window)
	capture_window.owner = root

	var capture_frame := ColorRect.new()
	capture_frame.name = "CaptureFrame"
	capture_frame.position = Vector2(260.0, 290.0)
	capture_frame.size = Vector2(40.0, 140.0)
	capture_frame.color = Color(1, 1, 1, 1)
	capture_window.add_child(capture_frame)
	capture_frame.owner = root

	var capture_inner := ColorRect.new()
	capture_inner.name = "CaptureInner"
	capture_inner.position = Vector2(264.0, 294.0)
	capture_inner.size = Vector2(32.0, 132.0)
	capture_inner.color = Color(0.05, 0.05, 0.1, 0.85)
	capture_window.add_child(capture_inner)
	capture_inner.owner = root

	# Note container for spawned notes (added last so notes render on top).
	var note_container := Node2D.new()
	note_container.name = "NoteContainer"
	root.add_child(note_container)
	note_container.owner = root

	# Drum instance (bottom center, at hit zone).
	var drum_scene: PackedScene = preload("res://scenes/drum.tscn")
	var drum_instance: Node2D = drum_scene.instantiate()
	drum_instance.name = "Drum"
	drum_instance.position = Vector2(280.0, 360.0)
	root.add_child(drum_instance)
	drum_instance.owner = root

	# Effects container (contract: direct child of root, renders above
	# notes and drum; hit effects are parented here in later phases).
	var effects := Node2D.new()
	effects.name = "Effects"
	root.add_child(effects)
	effects.owner = root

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
	hud_instance.owner = root

	# Judgment display.
	var judgment_scene: PackedScene = preload("res://scenes/judgment.tscn")
	var judgment_instance: CanvasLayer = judgment_scene.instantiate()
	judgment_instance.name = "Judgment"
	ui_layer.add_child(judgment_instance)
	judgment_instance.owner = root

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

	# pack() drops the root script when there are children; re-attach it.
	_append_root_script(SCENE_PATH, gameplay_script, "Gameplay")

	print("[GameplayBuilder] Scene saved to: " + SCENE_PATH)


## Append the root node's script reference to a saved .tscn file.
## Godot's PackedScene.pack() drops the root script when children exist.
func _append_root_script(scene_path: String, script_res: Script, node_name: String) -> void:
	var file := FileAccess.open(scene_path, FileAccess.READ)
	if file == null:
		push_error("[GameplayBuilder] Cannot read scene for script fix: %s" % scene_path)
		return
	var content := file.get_as_text()
	file.close()

	# Determine the next ext_resource ID number.
	var max_id := 0
	var id_re := RegEx.new()
	id_re.compile(r"id=\"(\d+)_")
	var matches := id_re.search_all(content)
	for m in matches:
		var n := int(m.get_string(1))
		if n > max_id:
			max_id = n
	var next_id := max_id + 1

	# Build a unique suffix from a simple hash.
	var suffix := str(hash(script_res.resource_path) & 0xFFFF).pad_zeros(5)
	var ext_id := "%d_%s" % [next_id, suffix]

	# Insert [ext_resource] after the [gd_scene] header line.
	var first_nl := content.find("\n")
	if first_nl != -1:
		var ext_line := "\n[ext_resource type=\"Script\" path=\"%s\" id=\"%s\"]" % [script_res.resource_path, ext_id]
		content = content.substr(0, first_nl + 1) + ext_line + content.substr(first_nl + 1)

	# Insert `script = ExtResource("...")` after the root node declaration.
	var node_line := "[node name=\"%s\" type=\"Node2D\" unique_id=" % node_name
	var idx := content.find(node_line)
	if idx != -1:
		var eol := content.find("\n", idx)
		if eol != -1:
			var script_line := "\nscript = ExtResource(\"%s\")" % ext_id
			content = content.substr(0, eol + 1) + script_line + content.substr(eol + 1)
	else:
		push_error("[GameplayBuilder] Could not find root node '%s' in scene" % node_name)
		return

	file = FileAccess.open(scene_path, FileAccess.WRITE)
	file.store_string(content)
	file.close()
	print("[GameplayBuilder] Root script persisted to scene: %s" % script_res.resource_path)
