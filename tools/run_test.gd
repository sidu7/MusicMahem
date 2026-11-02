extends SceneTree

func _init() -> void:
	print("[Test] Starting scene load test...")
	
	# Load the main scene
	var scene := load("res://scenes/main_menu.tscn") as PackedScene
	if scene == null:
		push_error("[Test] Failed to load main_menu.tscn")
		quit(1)
		return
	print("[Test] main_menu.tscn loaded OK")
	
	# Try loading gameplay scene
	var gameplay := load("res://scenes/gameplay.tscn") as PackedScene
	if gameplay == null:
		push_error("[Test] Failed to load gameplay.tscn")
		quit(1)
		return
	print("[Test] gameplay.tscn loaded OK")
	
	# Try instantiating main menu
	var menu_scene := scene.instantiate()
	if menu_scene == null:
		push_error("[Test] Failed to instantiate main menu")
		quit(1)
		return
	print("[Test] Main menu instantiated OK")
	
	# Try instantiating gameplay
	var gp_scene := gameplay.instantiate()
	if gp_scene == null:
		push_error("[Test] Failed to instantiate gameplay")
		quit(1)
		return
	print("[Test] Gameplay instantiated OK")
	
	# Try loading all scripts
	var scripts: Array[String] = [
		"res://scripts/core/audio_manager.gd",
		"res://scripts/gameplay/gameplay.gd",
		"res://scripts/gameplay/input_manager.gd",
		"res://scripts/gameplay/scoring_system.gd",
		"res://scripts/gameplay/note_base.gd",
		"res://scripts/gameplay/drum.gd",
		"res://scripts/ui/hud.gd",
		"res://scripts/menus/main_menu.gd",
	]
	
	for s in scripts:
		var script_res := load(s)
		if script_res == null:
			push_error("[Test] Failed to load script: " + s)
			quit(1)
			return
		print("[Test] Script loaded: " + s)
	
	print("[Test] All checks passed!")
	quit(0)
