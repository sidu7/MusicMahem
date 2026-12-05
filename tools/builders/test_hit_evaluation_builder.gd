## Scene builder: tools/tests/test_hit_evaluation.tscn
## Generates the headless regression-test runner scene for Phase 2 Task 2
## (side-aware input verification, Issue #63).
##
## The test scene is run as the MAIN scene so native autoloads exist:
##   godot --headless --path . res://tools/tests/test_hit_evaluation.tscn
##
## Usage: godot --headless --path . -s res://tools/builders/test_hit_evaluation_builder.gd

extends SceneTree

const SCENE_PATH: String = "res://tools/tests/test_hit_evaluation.tscn"
const TEST_SCRIPT_PATH: String = "res://tools/tests/test_hit_evaluation.gd"


func _init() -> void:
	print("[TestHitEvalBuilder] Creating test_hit_evaluation.tscn...")
	_build_test_scene()
	print("[TestHitEvalBuilder] Done!")
	quit()


func _build_test_scene() -> void:
	# Root Node carrying the test script. Runs the suite in _ready(),
	# then quits the tree itself (exit code 0 pass / 1 fail).
	var root := Node.new()
	root.name = "TestHitEvaluation"
	# load() (not preload) so a broken test script fails here at runtime
	# with a clear message instead of failing the builder's own compilation.
	var test_script: Script = load(TEST_SCRIPT_PATH)
	if test_script == null:
		push_error("[TestHitEvalBuilder] Failed to load " + TEST_SCRIPT_PATH)
		return
	root.set_script(test_script)

	# Pack and save.
	var packed := PackedScene.new()
	var result := packed.pack(root)
	if result != OK:
		push_error("[TestHitEvalBuilder] Failed to pack scene: %d" % result)
		return

	result = ResourceSaver.save(packed, SCENE_PATH)
	if result != OK:
		push_error("[TestHitEvalBuilder] Failed to save scene: %d" % result)
		return

	print("[TestHitEvalBuilder] Scene saved to: " + SCENE_PATH)