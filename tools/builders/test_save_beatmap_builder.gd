## Scene builder: tools/tests/test_save_beatmap.tscn
## Generates the headless save-beatmap regression-test runner scene
## for Phase 4 Task 8 (Issue #84).
##
## The test scene is run as the MAIN scene so native autoloads exist
## (the editor adoption path touches GameSession):
##   godot --headless --path . res://tools/tests/test_save_beatmap.tscn
##
## Usage: godot --headless --path . -s res://tools/builders/test_save_beatmap_builder.gd

extends SceneTree

const SCENE_PATH: String = "res://tools/tests/test_save_beatmap.tscn"
const TEST_SCRIPT_PATH: String = "res://tools/tests/test_save_beatmap.gd"


func _init() -> void:
	print("[TestSaveBeatmapBuilder] Creating test_save_beatmap.tscn...")
	_build_test_scene()
	print("[TestSaveBeatmapBuilder] Done!")
	quit()


func _build_test_scene() -> void:
	# Root Node carrying the test script. Runs the suite in _ready(),
	# then quits the tree itself (exit code 0 pass / 1 fail).
	var root := Node.new()
	root.name = "TestSaveBeatmap"
	# load() (not preload) so a broken test script fails here at runtime
	# with a clear message instead of failing the builder's own compilation.
	var test_script: Script = load(TEST_SCRIPT_PATH)
	if test_script == null:
		push_error("[TestSaveBeatmapBuilder] Failed to load " + TEST_SCRIPT_PATH)
		return
	root.set_script(test_script)

	# Pack and save.
	var packed := PackedScene.new()
	var result := packed.pack(root)
	if result != OK:
		push_error("[TestSaveBeatmapBuilder] Failed to pack scene: %d" % result)
		return

	result = ResourceSaver.save(packed, SCENE_PATH)
	if result != OK:
		push_error("[TestSaveBeatmapBuilder] Failed to save scene: %d" % result)
		return

	# test_save_beatmap.gd references the GameSession autoload, which
	# cannot be resolved in `-s` (SceneTree script) mode: the script fails to
	# compile, set_script() above is silently rejected, and pack() then writes
	# the scene as a bare Node. Re-attach it textually (same workaround as
	# test_zoom_controls_builder) and verify it stuck. Without this the
	# main-scene run has no root script (hangs).
	_append_root_script(SCENE_PATH, test_script, "TestSaveBeatmap")

	print("[TestSaveBeatmapBuilder] Scene saved to: " + SCENE_PATH)


## Append the root node's script reference to a saved .tscn file.
## Needed because the test script references the GameSession autoload, which
## does not resolve under `-s` mode: the script fails to compile, set_script()
## is silently rejected, and pack() writes the scene without the reference.
## Appending only needs the script's path string.
func _append_root_script(scene_path: String, script_res: Script, node_name: String) -> void:
	if script_res == null:
		push_error("[TestSaveBeatmapBuilder] Test script resource is null")
		return

	var file := FileAccess.open(scene_path, FileAccess.READ)
	if file == null:
		push_error("[TestSaveBeatmapBuilder] Cannot read scene: %s" % scene_path)
		return
	var content := file.get_as_text()
	file.close()

	# Skip if the reference is already present — appending twice would
	# duplicate the ext_resource.
	var ext_marker := "[ext_resource type=\"Script\" path=\"%s\"" % script_res.resource_path
	if content.contains(ext_marker):
		print("[TestSaveBeatmapBuilder] Root script already attached: %s" % script_res.resource_path)
		return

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
	# Leading AND trailing newlines so a following property (if any) is not
	# glued to the script line. Root type is Node (the test runner).
	var node_line := "[node name=\"%s\" type=\"Node\" unique_id=" % node_name
	var idx := content.find(node_line)
	if idx != -1:
		var eol := content.find("\n", idx)
		if eol != -1:
			var script_line := "\nscript = ExtResource(\"%s\")\n" % ext_id
			content = content.substr(0, eol + 1) + script_line + content.substr(eol + 1)
		else:
			push_error("[TestSaveBeatmapBuilder] Malformed root node line")
			return
	else:
		push_error("[TestSaveBeatmapBuilder] Could not find root node '%s' in scene" % node_name)
		return

	file = FileAccess.open(scene_path, FileAccess.WRITE)
	if file == null:
		push_error("[TestSaveBeatmapBuilder] Cannot write scene: %s" % scene_path)
		return
	file.store_string(content)
	file.close()

	# Verify the reference actually landed in the saved file.
	file = FileAccess.open(scene_path, FileAccess.READ)
	var verify := ""
	if file != null:
		verify = file.get_as_text()
		file.close()
	if not verify.contains(ext_marker) or not verify.contains("script = ExtResource(\"%s\")" % ext_id):
		push_error("[TestSaveBeatmapBuilder] Root script reference missing after append")
		return
	print("[TestSaveBeatmapBuilder] Root script persisted: %s" % script_res.resource_path)