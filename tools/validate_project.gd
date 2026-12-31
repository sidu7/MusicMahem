## R6 structural validation for the Phase 1 stabilization gate.
## Checks (per docs/implementation-phases.md R6):
##   - autoloads exist (AudioManager, ScoringSystem, InputManager, GameSession)
##   - gameplay.tscn root has gameplay.gd
##   - required nodes exist (NoteContainer, Drum, Effects, UILayer/HUD, UILayer/Judgment)
##   - GameConstants values match docs/00-project-contracts.md
##   - ScoringSystem combo starts at 1
## Plus: input actions (left/right/pause), audio buses (Master/Music/SFX),
## note_base.tscn script methods required by the note lifecycle contract,
## and the AudioFileService static API (Phase 3 Task 7).
##
## Usage: godot --headless --path . -s res://tools/validate_project.gd

extends SceneTree

var _checks: int = 0
var _failures: int = 0


func _init() -> void:
	print("[validate] Running structural validation...")
	_check_autoloads()
	_check_gameplay_scene()
	_check_game_constants()
	_check_scoring_system()
	_check_note_lifecycle()
	_check_input_actions()
	_check_audio_buses()
	_check_audio_file_service()

	if _failures == 0:
		print("[validate] PASS — %d checks, 0 failures" % _checks)
		quit(0)
	else:
		printerr("[validate] FAIL — %d checks, %d failures" % [_checks, _failures])
		quit(1)


func _ok(label: String, condition: bool, detail: String = "") -> void:
	_checks += 1
	if condition:
		print("[validate]   OK  %s" % label)
	else:
		_failures += 1
		var suffix: String = "" if detail.is_empty() else " (%s)" % detail
		printerr("[validate]   FAIL %s%s" % [label, suffix])


## --- R6: autoloads -------------------------------------------------------

func _check_autoloads() -> void:
	print("[validate] Autoloads:")
	for name in ["AudioManager", "ScoringSystem", "InputManager", "GameSession"]:
		var path: String = ProjectSettings.get_setting("autoload/%s" % name, "")
		_ok("autoload %s" % name, not path.is_empty(), path)


## --- R6: gameplay scene structure ----------------------------------------
## Inspected textually (not by instantiation) because compiling gameplay.gd
## requires autoload singletons, which are not registered during `-s` runs.

func _check_gameplay_scene() -> void:
	print("[validate] Gameplay scene:")
	var path: String = "res://scenes/gameplay.tscn"
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	_ok("scenes/gameplay.tscn exists", file != null)
	if file == null:
		return
	var text: String = file.get_as_text()
	file.close()

	_ok("root node named Gameplay", text.contains('[node name="Gameplay"'))
	_ok("root script is gameplay.gd",
		text.contains('type="Script" path="res://scripts/gameplay/gameplay.gd"'))

	# Required direct children (contract node names).
	for child_name in ["Background", "NoteContainer", "Drum", "Effects", "UILayer"]:
		_ok("child %s" % child_name, text.contains('[node name="%s"' % child_name))
	# UI children.
	_ok("UILayer/HUD", text.contains('[node name="HUD" type="CanvasLayer" parent="UILayer"'))
	_ok("UILayer/Judgment", text.contains('[node name="Judgment" type="CanvasLayer" parent="UILayer"'))
	# Drum is an instanced scene at the hit zone.
	_ok("Drum instanced from drum.tscn", text.contains('path="res://scenes/drum.tscn"'))
	_ok("Drum positioned at hit zone (280, 360)", text.contains("position = Vector2(280, 360)"))


## --- R6: GameConstants match the contract --------------------------------

func _check_game_constants() -> void:
	print("[validate] GameConstants:")
	var gc := load("res://scripts/core/game_constants.gd")
	_ok("game_constants.gd loads", gc != null)
	if gc == null:
		return
	_ok("VIEWPORT_SIZE == (1280, 720)", gc.VIEWPORT_SIZE == Vector2(1280.0, 720.0), str(gc.VIEWPORT_SIZE))
	_ok("HIT_ZONE_X == 280", gc.HIT_ZONE_X == 280.0, str(gc.HIT_ZONE_X))
	_ok("HIT_ZONE_Y == 360", gc.HIT_ZONE_Y == 360.0, str(gc.HIT_ZONE_Y))
	_ok("HIT_ZONE_POSITION == (280, 360)", gc.HIT_ZONE_POSITION == Vector2(280.0, 360.0), str(gc.HIT_ZONE_POSITION))
	_ok("NOTE_SPAWN_X == 1100", gc.NOTE_SPAWN_X == 1100.0, str(gc.NOTE_SPAWN_X))
	_ok("NOTE_LANE_Y == 360", gc.NOTE_LANE_Y == 360.0, str(gc.NOTE_LANE_Y))
	_ok("NOTE_SPEED == 420", gc.NOTE_SPEED == 420.0, str(gc.NOTE_SPEED))
	_ok("PERFECT_WINDOW_MS == 45", gc.PERFECT_WINDOW_MS == 45.0, str(gc.PERFECT_WINDOW_MS))
	_ok("GOOD_WINDOW_MS == 120", gc.GOOD_WINDOW_MS == 120.0, str(gc.GOOD_WINDOW_MS))
	_ok("MISS_WINDOW_MS == 180", gc.MISS_WINDOW_MS == 180.0, str(gc.MISS_WINDOW_MS))
	_ok("PERFECT_SCORE == 300", gc.PERFECT_SCORE == 300, str(gc.PERFECT_SCORE))
	_ok("GOOD_SCORE == 100", gc.GOOD_SCORE == 100, str(gc.GOOD_SCORE))
	_ok("SONG_START_DELAY_MS == 1000", gc.SONG_START_DELAY_MS == 1000.0, str(gc.SONG_START_DELAY_MS))


## --- R6: ScoringSystem combo starts at 1 ---------------------------------

func _check_scoring_system() -> void:
	print("[validate] ScoringSystem:")
	# Use a fresh instance so autoload state is not mutated.
	var script: Script = load("res://scripts/core/scoring_system.gd")
	_ok("scoring_system.gd loads", script != null)
	if script == null:
		return
	var sys: Node = script.new()
	_ok("fresh instance created", sys != null)
	if sys == null:
		return
	_ok("combo starts at 0 before any hit", sys.combo == 0, str(sys.combo))
	sys.perfect_hit()
	_ok("first hit sets combo == 1", sys.combo == 1, str(sys.combo))
	sys.perfect_hit()
	_ok("second hit increments combo == 2", sys.combo == 2, str(sys.combo))
	sys.miss()
	_ok("miss resets combo == 0", sys.combo == 0, str(sys.combo))
	_ok("max_combo == 2", sys.max_combo == 2, str(sys.max_combo))
	_ok("judgment_emitted signal exists", sys.has_signal("judgment_emitted"))
	_ok("score_changed signal exists", sys.has_signal("score_changed"))
	_ok("combo_changed signal exists", sys.has_signal("combo_changed"))
	_ok("get_rank() returns a letter", sys.get_rank() in ["S", "A", "B", "C", "D"], sys.get_rank())
	sys.free()


## --- Note lifecycle contract ----------------------------------------------

func _check_note_lifecycle() -> void:
	print("[validate] Note lifecycle:")
	var scene: PackedScene = load("res://scenes/note_base.tscn") as PackedScene
	_ok("scenes/note_base.tscn loads", scene != null)
	if scene == null:
		return
	var note: Node = scene.instantiate()
	var script: Script = note.get_script() as Script
	_ok("note root has note_base.gd script",
		script != null and script.resource_path.ends_with("note_base.gd"),
		script.resource_path if script != null else "no script")
	note.free()
	if script == null:
		return
	for method in ["setup", "update_position", "timing_delta_ms", "mark_hit", "mark_miss"]:
		_ok("note script has %s()" % method, script.get_script_method_list().any(func(m: Dictionary) -> bool: return m.name == method))


## --- Input actions ---------------------------------------------------------

func _check_input_actions() -> void:
	print("[validate] Input actions:")
	for action in ["left_action", "right_action", "pause_action"]:
		_ok("InputMap has %s" % action, InputMap.has_action(action))


## --- Audio buses ------------------------------------------------------------

func _check_audio_buses() -> void:
	print("[validate] Audio buses:")
	for bus in ["Master", "Music", "SFX"]:
		_ok("bus %s exists" % bus, AudioServer.get_bus_index(bus) >= 0)


## --- AudioFileService static API (Phase 3 Task 7) --------------------------

func _check_audio_file_service() -> void:
	print("[validate] AudioFileService:")
	var script: Script = load("res://scripts/audio/audio_file_service.gd")
	_ok("audio_file_service.gd loads", script != null)
	if script == null:
		return
	_ok("declares class_name AudioFileService",
			script.get_global_name() == "AudioFileService", script.get_global_name())
	for method in ["validate", "duration_seconds", "destination_path",
			"unique_destination_path", "copy_to_user_songs",
			"ensure_wav_for_analysis", "ffmpeg_available"]:
		_ok("has static %s()" % method,
				script.get_script_method_list().any(
					func(m: Dictionary) -> bool: return m.name == method))
	var constants: Dictionary = script.get_script_constant_map()
	_ok("MAX_BYTES == 100 MB", constants.get("MAX_BYTES") == 100 * 1024 * 1024,
			str(constants.get("MAX_BYTES")))
	_ok("SUPPORTED_EXTENSIONS == wav/ogg/mp3",
			constants.get("SUPPORTED_EXTENSIONS") == ["wav", "ogg", "mp3"],
			str(constants.get("SUPPORTED_EXTENSIONS")))
	_ok("MIN_DURATION_SECONDS == 5", constants.get("MIN_DURATION_SECONDS") == 5.0,
			str(constants.get("MIN_DURATION_SECONDS")))
	_ok("MAX_DURATION_SECONDS == 30 min", constants.get("MAX_DURATION_SECONDS") == 1800.0,
			str(constants.get("MAX_DURATION_SECONDS")))