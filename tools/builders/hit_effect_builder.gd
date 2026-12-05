## Scene builder: hit_effect.tscn
## Generates the expanding-ring hit effect spawned at the hit zone on hits
## (Phase 2 Task 4, Issue #65).
## Usage: Run headless via `godot --headless -s res://tools/builders/hit_effect_builder.gd`

extends SceneTree

const SCENE_PATH: String = "res://scenes/hit_effect.tscn"


func _init() -> void:
	print("[HitEffectBuilder] Creating hit_effect.tscn...")
	_build_hit_effect_scene()
	print("[HitEffectBuilder] Done!")
	quit()


func _build_hit_effect_scene() -> void:
	# Root Node2D with hit_effect script. The ring is drawn by _draw(),
	# so no children are needed — it's a self-drawing node.
	var root := Node2D.new()
	root.name = "HitEffect"
	root.set_script(preload("res://scripts/gameplay/hit_effect.gd"))

	# Pack and save.
	var packed := PackedScene.new()
	var result := packed.pack(root)
	if result != OK:
		push_error("[HitEffectBuilder] Failed to pack scene: %d" % result)
		return

	result = ResourceSaver.save(packed, SCENE_PATH)
	if result != OK:
		push_error("[HitEffectBuilder] Failed to save scene: %d" % result)
		return

	print("[HitEffectBuilder] Scene saved to: " + SCENE_PATH)