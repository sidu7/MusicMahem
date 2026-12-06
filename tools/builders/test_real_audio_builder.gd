## Scene builder: tools/tests/test_real_audio.tscn
## Generates the headless real-audio end-to-end test runner scene for
## Phase 2 Task 8 (real 120 BPM click track playthrough, Issue #69).
##
## The test scene is run as the MAIN scene so native autoloads exist:
##   godot --headless --path . res://tools/tests/test_real_audio.tscn --quit-after 15000
##
## The harness script instantiates the gameplay scene itself at runtime
## (default chart = real chart), so the packed scene is just the root Node
## carrying the test script.
##
## Usage: godot --headless --path . -s res://tools/builders/test_real_audio_builder.gd

extends SceneTree

const SCENE_PATH: String = "res://tools/tests/test_real_audio.tscn"
const TEST_SCRIPT_PATH: String = "res://tools/tests/test_real_audio.gd"


func _init() -> void:
	print("[TestRealAudioBuilder] Creating test_real_audio.tscn...")
	_build_test_scene()
	print("[TestRealAudioBuilder] Done!")
	quit()


func _build_test_scene() -> void:
	# Root Node carrying the test script. Runs the suite in _ready(),
	# then quits the tree itself (exit code 0 pass / 1 fail).
	var root := Node.new()
	root.name = "TestRealAudio"
	# load() (not preload) so a broken test script fails here at runtime
	# with a clear message instead of failing the builder's own compilation.
	var test_script: Script = load(TEST_SCRIPT_PATH)
	if test_script == null:
		push_error("[TestRealAudioBuilder] Failed to load " + TEST_SCRIPT_PATH)
		return
	root.set_script(test_script)

	# Pack and save.
	var packed := PackedScene.new()
	var result := packed.pack(root)
	if result != OK:
		push_error("[TestRealAudioBuilder] Failed to pack scene: %d" % result)
		return

	result = ResourceSaver.save(packed, SCENE_PATH)
	if result != OK:
		push_error("[TestRealAudioBuilder] Failed to save scene: %d" % result)
		return

	print("[TestRealAudioBuilder] Scene saved to: " + SCENE_PATH)