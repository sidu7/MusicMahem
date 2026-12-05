## Scene builder: judgment.tscn
## Generates the judgment overlay with a centered label.
## Usage: Run headless via `godot --headless -s res://tools/builders/judgment_builder.gd`

extends SceneTree

const SCENE_PATH: String = "res://scenes/judgment.tscn"


func _init() -> void:
	print("[JudgmentBuilder] Creating judgment.tscn...")
	_build_judgment_scene()
	print("[JudgmentBuilder] Done!")
	quit()


func _build_judgment_scene() -> void:
	# Root CanvasLayer with judgment.gd script.
	var root := CanvasLayer.new()
	root.name = "Judgment"
	root.set_script(preload("res://scripts/ui/judgment.gd"))

	# JudgmentLabel — centered, positioned above hit zone.
	var judgment_label := Label.new()
	judgment_label.name = "JudgmentLabel"
	judgment_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	judgment_label.offset_left = -120.0
	judgment_label.offset_top = -30.0
	judgment_label.offset_right = 120.0
	judgment_label.offset_bottom = 10.0
	judgment_label.add_theme_font_size_override("font_size", 36)
	judgment_label.visible = false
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

	# pack() drops the root script when there are children; re-attach it.
	_append_root_script(SCENE_PATH, preload("res://scripts/ui/judgment.gd"), "Judgment")

	print("[JudgmentBuilder] Scene saved to: " + SCENE_PATH)


## Append the root node's script reference to a saved .tscn file.
func _append_root_script(scene_path: String, script_res: Script, node_name: String) -> void:
	var file := FileAccess.open(scene_path, FileAccess.READ)
	if file == null:
		push_error("[JudgmentBuilder] Cannot read scene: %s" % scene_path)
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
		push_error("[JudgmentBuilder] Could not find root node '%s'" % node_name)
		return

	file = FileAccess.open(scene_path, FileAccess.WRITE)
	file.store_string(content)
	file.close()
	print("[JudgmentBuilder] Root script persisted: %s" % script_res.resource_path)
