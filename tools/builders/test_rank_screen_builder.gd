## Scene builder: tools/tests/test_rank_screen.tscn
## Generates the headless rank-screen regression-test runner scene for
## Phase 2 Task 6 (rank screen, Issue #67).
##
## The test scene is run as the MAIN scene so native autoloads exist:
##   godot --headless --path . res://tools/tests/test_rank_screen.tscn
##
## Usage: godot --headless --path . -s res://tools/builders/test_rank_screen_builder.gd

extends SceneTree

const SCENE_PATH: String = "res://tools/tests/test_rank_screen.tscn"
const TEST_SCRIPT_PATH: String = "res://tools/tests/test_rank_screen.gd"


func _init() -> void:
	print("[TestRankScreenBuilder] Creating test_rank_screen.tscn...")
	_build_test_scene()
	print("[TestRankScreenBuilder] Done!")
	quit()


func _build_test_scene() -> void:
	# Root Node carrying the test script. Runs the suite in _ready(),
	# then quits the tree itself (exit code 0 pass / 1 fail).
	var root := Node.new()
	root.name = "TestRankScreen"
	# load() (not preload) so a broken test script fails here at runtime
	# with a clear message instead of failing the builder's own compilation.
	var test_script: Script = load(TEST_SCRIPT_PATH)
	if test_script == null:
		push_error("[TestRankScreenBuilder] Failed to load " + TEST_SCRIPT_PATH)
		return
	root.set_script(test_script)

	# Pack and save.
	var packed := PackedScene.new()
	var result := packed.pack(root)
	if result != OK:
		push_error("[TestRankScreenBuilder] Failed to pack scene: %d" % result)
		return

	result = ResourceSaver.save(packed, SCENE_PATH)
	if result != OK:
		push_error("[TestRankScreenBuilder] Failed to save scene: %d" % result)
		return

	print("[TestRankScreenBuilder] Scene saved to: " + SCENE_PATH)