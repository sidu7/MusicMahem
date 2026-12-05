## Scene builder: tools/tests/test_hit_effect.tscn
## Generates the headless hit-effect regression-test runner scene for
## Phase 2 Task 4 (expanding ring, Issue #65).
##
## The test scene is run as the MAIN scene so native autoloads exist:
##   godot --headless --path . res://tools/tests/test_hit_effect.tscn
##
## Usage: godot --headless --path . -s res://tools/builders/test_hit_effect_builder.gd

extends SceneTree

const SCENE_PATH: String = "res://tools/tests/test_hit_effect.tscn"
const TEST_SCRIPT_PATH: String = "res://tools/tests/test_hit_effect.gd"


func _init() -> void:
	print("[TestHitEffectBuilder] Creating test_hit_effect.tscn...")
	_build_test_scene()
	print("[TestHitEffectBuilder] Done!")
	quit()


func _build_test_scene() -> void:
	# Root Node carrying the test script. Runs the suite in _ready(),
	# then quits the tree itself (exit code 0 pass / 1 fail).
	var root := Node.new()
	root.name = "TestHitEffect"
	# load() (not preload) so a broken test script fails here at runtime
	# with a clear message instead of failing the builder's own compilation.
	var test_script: Script = load(TEST_SCRIPT_PATH)
	if test_script == null:
		push_error("[TestHitEffectBuilder] Failed to load " + TEST_SCRIPT_PATH)
		return
	root.set_script(test_script)

	# Pack and save.
	var packed := PackedScene.new()
	var result := packed.pack(root)
	if result != OK:
		push_error("[TestHitEffectBuilder] Failed to pack scene: %d" % result)
		return

	result = ResourceSaver.save(packed, SCENE_PATH)
	if result != OK:
		push_error("[TestHitEffectBuilder] Failed to save scene: %d" % result)
		return

	print("[TestHitEffectBuilder] Scene saved to: " + SCENE_PATH)