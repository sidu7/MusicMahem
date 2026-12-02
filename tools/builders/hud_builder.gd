## Scene builder: hud.tscn
## Generates the HUD overlay with score label (top-right), combo label (center),
## and accuracy label (top-left).
## Usage: Run headless via `godot --headless -s res://tools/builders/hud_builder.gd`

extends SceneTree

const SCENE_PATH: String = "res://scenes/hud.tscn"


func _init() -> void:
	print("[HUDBuilder] Creating hud.tscn...")
	_build_hud_scene()
	print("[HUDBuilder] Done!")
	quit()


func _build_hud_scene() -> void:
	# Root CanvasLayer with hud.gd script.
	var root := CanvasLayer.new()
	root.name = "HUD"
	root.set_script(preload("res://scripts/ui/hud.gd"))

	# ScoreLabel — top-right corner.
	var score_label := Label.new()
	score_label.name = "ScoreLabel"
	score_label.offset_left = -200.0
	score_label.offset_top = 10.0
	score_label.offset_right = -10.0
	score_label.offset_bottom = 50.0
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	score_label.add_theme_font_size_override("font_size", 24)
	score_label.text = "0"
	root.add_child(score_label)
	score_label.owner = root

	# ComboLabel — centered, font size 48, hidden at 0 combo.
	var combo_label := Label.new()
	combo_label.name = "ComboLabel"
	combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	combo_label.offset_left = -60.0
	combo_label.offset_top = -10.0
	combo_label.offset_right = 60.0
	combo_label.offset_bottom = 40.0
	combo_label.add_theme_font_size_override("font_size", 48)
	combo_label.text = ""
	combo_label.visible = false
	root.add_child(combo_label)
	combo_label.owner = root

	# AccuracyLabel — top-left corner.
	var accuracy_label := Label.new()
	accuracy_label.name = "AccuracyLabel"
	accuracy_label.offset_left = 10.0
	accuracy_label.offset_top = 10.0
	accuracy_label.offset_right = 120.0
	accuracy_label.offset_bottom = 40.0
	accuracy_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	accuracy_label.add_theme_font_size_override("font_size", 20)
	accuracy_label.text = "100.0%"
	root.add_child(accuracy_label)
	accuracy_label.owner = root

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

	# pack() drops the root script when there are children; re-attach it.
	_append_root_script(SCENE_PATH, preload("res://scripts/ui/hud.gd"), "HUD")

	print("[HUDBuilder] Scene saved to: " + SCENE_PATH)


## Append the root node's script reference to a saved .tscn file.
func _append_root_script(scene_path: String, script_res: Script, node_name: String) -> void:
	var file := FileAccess.open(scene_path, FileAccess.READ)
	if file == null:
		push_error("[HUDBuilder] Cannot read scene: %s" % scene_path)
		return
	var content := file.get_as_text()
	file.close()

	var max_id := 0
	var id_re := RegEx.new()
	id_re.compile(r"id=\"(\d+)_")
	var matches := id_re.search_all(content)
	for m in matches:
		var n := int(m.get_string(1))
		if n > max_id:
			max_id = n
	var next_id := max_id + 1
	var suffix := str(hash(script_res.resource_path) & 0xFFFF).pad_zeros(5)
	var ext_id := "%d_%s" % [next_id, suffix]

	var first_nl := content.find("\n")
	if first_nl != -1:
		var ext_line := "\n[ext_resource type=\"Script\" path=\"%s\" id=\"%s\"]" % [script_res.resource_path, ext_id]
		content = content.substr(0, first_nl + 1) + ext_line + content.substr(first_nl + 1)

	var node_line := "[node name=\"%s\" type=\"CanvasLayer\" unique_id=" % node_name
	var idx := content.find(node_line)
	if idx != -1:
		var eol := content.find("\n", idx)
		if eol != -1:
			var script_line := "\nscript = ExtResource(\"%s\")" % ext_id
			content = content.substr(0, eol + 1) + script_line + content.substr(eol + 1)
	else:
		push_error("[HUDBuilder] Could not find root node '%s'" % node_name)
		return

	file = FileAccess.open(scene_path, FileAccess.WRITE)
	file.store_string(content)
	file.close()
	print("[HUDBuilder] Root script persisted: %s" % script_res.resource_path)
