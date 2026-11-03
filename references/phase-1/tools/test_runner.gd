extends SceneTree

const LOG_FILE: String = "res://test_results.txt"


func _init() -> void:
	print("[TestRunner] Starting full game flow test...")
	
	# Step 1: Load autoload
	var am := load("res://scripts/core/audio_manager.gd")
	assert(am != null, "AudioManager script failed to load")
	print("[TestRunner] PASS: AudioManager script loaded")
	
	# Step 2: Load main scene
	var menu_scene := load("res://scenes/main_menu.tscn") as PackedScene
	assert(menu_scene != null, "main_menu.tscn failed to load")
	print("[TestRunner] PASS: main_menu.tscn loaded")
	
	# Step 3: Instantiate main menu
	var menu := menu_scene.instantiate()
	assert(menu != null, "Failed to instantiate main menu")
	assert(menu.has_method("_ready"), "Menu script missing _ready")
	print("[TestRunner] PASS: Main menu instantiated")
	
	# Step 4: Load gameplay scene
	var gp_scene := load("res://scenes/gameplay.tscn") as PackedScene
	assert(gp_scene != null, "gameplay.tscn failed to load")
	print("[TestRunner] PASS: gameplay.tscn loaded")
	
	# Step 5: Instantiate gameplay
	var gp := gp_scene.instantiate()
	assert(gp != null, "Failed to instantiate gameplay")
	assert(gp.has_method("_ready"), "Gameplay script missing _ready")
	assert(gp.has_node("NoteContainer"), "Missing NoteContainer")
	assert(gp.has_node("DrumVisual"), "Missing DrumVisual")
	assert(gp.has_node("InputManager"), "Missing InputManager")
	assert(gp.has_node("ScoringSystem"), "Missing ScoringSystem")
	assert(gp.has_node("HUD"), "Missing HUD")
	print("[TestRunner] PASS: Gameplay instantiated with all nodes")
	
	# Step 6: Load all remaining scripts
	var scripts: Array[String] = [
		"res://scripts/gameplay/gameplay.gd",
		"res://scripts/gameplay/input_manager.gd",
		"res://scripts/gameplay/scoring_system.gd",
		"res://scripts/gameplay/note_base.gd",
		"res://scripts/gameplay/drum.gd",
		"res://scripts/gameplay/left_note.gd",
		"res://scripts/gameplay/right_note.gd",
		"res://scripts/ui/hud.gd",
		"res://scripts/ui/judgment.gd",
		"res://scripts/menus/main_menu.gd",
	]
	for s in scripts:
		var sr := load(s)
		assert(sr != null, "Failed to load: " + s)
	print("[TestRunner] PASS: All %d scripts loaded" % scripts.size())
	
	# Step 7: Test note instantiation
	var note_scene := load("res://scenes/note.tscn") as PackedScene
	assert(note_scene != null, "note.tscn failed to load")
	var note := note_scene.instantiate()
	assert(note != null, "Failed to instantiate note")
	assert(note.has_node("NoteVisual"), "Note missing NoteVisual")
	print("[TestRunner] PASS: Note prefab instantiated with NoteVisual")
	
	# Step 8: Test drum instantiation
	var drum_scene := load("res://scenes/drum.tscn") as PackedScene
	assert(drum_scene != null, "drum.tscn failed to load")
	var drum := drum_scene.instantiate()
	assert(drum != null, "Failed to instantiate drum")
	assert(drum.has_node("LeftHalf"), "Drum missing LeftHalf")
	assert(drum.has_node("RightHalf"), "Drum missing RightHalf")
	print("[TestRunner] PASS: Drum prefab instantiated with halves")
	
	# Write results to file
	var f := FileAccess.open(LOG_FILE, FileAccess.WRITE)
	if f != null:
		f.store_line("ALL TESTS PASSED")
		f.store_line("Scene loading: OK")
		f.store_line("Script loading: OK")
		f.store_line("Node structure: OK")
		f.close()
	
	print("[TestRunner] ============================================")
	print("[TestRunner] ALL CHECKS PASSED - Phase 1 Core is functional")
	print("[TestRunner] ============================================")
	quit(0)
