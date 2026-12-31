## Scene builder: tools/tests/test_upload_wizard.tscn
## Generates the headless upload-wizard scene regression-test runner scene
## for Phase 3 Task 3 (Issue #72), reconciled with Task 6 (issue tracked
## under #75).
##
## The test scene is run as the MAIN scene so native autoloads exist
## (the wizard scene's script references GameSession, which does not
## resolve under -s):
##   godot --headless --path . res://tools/tests/test_upload_wizard.tscn
##
## Usage: godot --headless --path . -s res://tools/builders/test_upload_wizard_builder.gd

extends SceneTree

const SCENE_PATH: String = "res://tools/tests/test_upload_wizard.tscn"
const TEST_SCRIPT_PATH: String = "res://tools/tests/test_upload_wizard.gd"


func _init() -> void:
	print("[TestUploadWizardBuilder] Creating test_upload_wizard.tscn...")
	_build_test_scene()
	print("[TestUploadWizardBuilder] Done!")
	quit()


func _build_test_scene() -> void:
	# Root Node carrying the test script. Runs the suite in _ready(),
	# then quits the tree itself (exit code 0 pass / 1 fail).
	var root := Node.new()
	root.name = "TestUploadWizard"
	# load() (not preload) so a broken test script fails here at runtime
	# with a clear message instead of failing the builder's own compilation.
	var test_script: Script = load(TEST_SCRIPT_PATH)
	if test_script == null:
		push_error("[TestUploadWizardBuilder] Failed to load " + TEST_SCRIPT_PATH)
		return
	root.set_script(test_script)

	# Pack and save.
	var packed := PackedScene.new()
	var result := packed.pack(root)
	if result != OK:
		push_error("[TestUploadWizardBuilder] Failed to pack scene: %d" % result)
		return

	result = ResourceSaver.save(packed, SCENE_PATH)
	if result != OK:
		push_error("[TestUploadWizardBuilder] Failed to save scene: %d" % result)
		return

	# Safety net (same workaround as upload_wizard_builder/
	# test_upload_wizard_logic_builder): if set_script() was ever rejected
	# (e.g. an autoload-referencing script compiled under -s), pack() would
	# write the scene as a bare Node and the main-scene run would hang.
	# Re-attach textually and verify it stuck; a no-op when pack() already
	# persisted the reference.
	_append_root_script(SCENE_PATH, test_script, "TestUploadWizard")

	print("[TestUploadWizardBuilder] Scene saved to: " + SCENE_PATH)


## Append the root node's script reference to a saved .tscn file.
## Needed when the test script cannot compile under `-s` mode: set_script()
## is then silently rejected and pack() writes the scene without the
## reference. Appending only needs the script's path string.
func _append_root_script(scene_path: String, script_res: Script, node_name: String) -> void:
	if script_res == null:
		push_error("[TestUploadWizardBuilder] Test script resource is null")
		return

	var file := FileAccess.open(scene_path, FileAccess.READ)
	if file == null:
		push_error("[TestUploadWizardBuilder] Cannot read scene: %s" % scene_path)
		return
	var content := file.get_as_text()
	file.close()

	# Skip if the reference is already present — appending twice would
	# duplicate the ext_resource.
	var ext_marker := "[ext_resource type=\"Script\" path=\"%s\"" % script_res.resource_path
	if content.contains(ext_marker):
		print("[TestUploadWizardBuilder] Root script already attached: %s" % script_res.resource_path)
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
			push_error("[TestUploadWizardBuilder] Malformed root node line")
			return
	else:
		push_error("[TestUploadWizardBuilder] Could not find root node '%s' in scene" % node_name)
		return

	file = FileAccess.open(scene_path, FileAccess.WRITE)
	if file == null:
		push_error("[TestUploadWizardBuilder] Cannot write scene: %s" % scene_path)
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
		push_error("[TestUploadWizardBuilder] Root script reference missing after append")
		return
	print("[TestUploadWizardBuilder] Root script persisted: %s" % script_res.resource_path)