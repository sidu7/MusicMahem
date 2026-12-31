## Scene builder: tools/tests/test_beatmap_editor_logic.tscn
## Generates the headless beatmap-editor-logic regression-test runner scene
## for Phase 4 Task 1 (Issue #77).
##
## The test scene is run as the MAIN scene so native autoloads exist
## (the editor touches GameSession):
##   godot --headless --path . res://tools/tests/test_beatmap_editor_logic.tscn
##
## Usage: godot --headless --path . -s res://tools/builders/test_beatmap_editor_logic_builder.gd

extends SceneTree

const SCENE_PATH: String = "res://tools/tests/test_beatmap_editor_logic.tscn"
const TEST_SCRIPT_PATH: String = "res://tools/tests/test_beatmap_editor_logic.gd"


func _init() -> void:
	print("[TestBeatmapEditorLogicBuilder] Creating test_beatmap_editor_logic.tscn...")
	_build_test_scene()
	print("[TestBeatmapEditorLogicBuilder] Done!")
	quit()


func _build_test_scene() -> void:
	# Root Node carrying the test script. Runs the suite in _ready(),
	# then quits the tree itself (exit code 0 pass / 1 fail).
	var root := Node.new()
	root.name = "TestBeatmapEditorLogic"
	# load() (not preload) so a broken test script fails here at runtime
	# with a clear message instead of failing the builder's own compilation.
	var test_script: Script = load(TEST_SCRIPT_PATH)
	if test_script == null:
		push_error("[TestBeatmapEditorLogicBuilder] Failed to load " + TEST_SCRIPT_PATH)
		return
	root.set_script(test_script)

	# Pack and save.
	var packed := PackedScene.new()
	var result := packed.pack(root)
	if result != OK:
		push_error("[TestBeatmapEditorLogicBuilder] Failed to pack scene: %d" % result)
		return

	result = ResourceSaver.save(packed, SCENE_PATH)
	if result != OK:
		push_error("[TestBeatmapEditorLogicBuilder] Failed to save scene: %d" % result)
		return

	# test_beatmap_editor_logic.gd references the GameSession autoload, which
	# cannot be resolved in `-s` (SceneTree script) mode: the script fails to
	# compile, set_script() above is silently rejected, and pack() then writes
	# the scene as a bare Node. Re-attach it textually (same workaround as
	# upload_wizard_builder/test_upload_wizard_logic_builder) and verify it
	# stuck. Without this the main-scene run has no root script (hangs).
	_append_root_script(SCENE_PATH, test_script, "TestBeatmapEditorLogic")

	print("[TestBeatmapEditorLogicBuilder] Scene saved to: " + SCENE_PATH)


## Append the root node's script reference to a saved .tscn file.
## Needed because the test script references the GameSession autoload, which
## does not resolve under `-s` mode: the script fails to compile, set_script()
## is silently rejected, and pack() writes the scene without the reference.
## Appending only needs the script's path string.
func _append_root_script(scene_path: String, script_res: Script, node_name: String) -> void:
	if script_res == null:
		push_error("[TestBeatmapEditorLogicBuilder] Test script resource is null")
		return

	var file := FileAccess.open(scene_path, FileAccess.READ)
	if file == null:
		push_error("[TestBeatmapEditorLogicBuilder] Cannot read scene: %s" % scene_path)
		return
	var content := file.get_as_text()
	file.close()

	# Skip if the reference is already present — appending twice would
	# duplicate the ext_resource.
	var ext_marker := "[ext_resource type=\"Script\" path=\"%s\"" % script_res.resource_path
	if content.contains(ext_marker):
		print("[TestBeatmapEditorLogicBuilder] Root script already attached: %s" % script_res.resource_path)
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
			push_error("[TestBeatmapEditorLogicBuilder] Malformed root node line")
			return
	else:
		push_error("[TestBeatmapEditorLogicBuilder] Could not find root node '%s' in scene" % node_name)
		return

	file = FileAccess.open(scene_path, FileAccess.WRITE)
	if file == null:
		push_error("[TestBeatmapEditorLogicBuilder] Cannot write scene: %s" % scene_path)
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
		push_error("[TestBeatmapEditorLogicBuilder] Root script reference missing after append")
		return
	print("[TestBeatmapEditorLogicBuilder] Root script persisted: %s" % script_res.resource_path)