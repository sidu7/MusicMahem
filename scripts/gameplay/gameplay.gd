extends Node2D
## Gameplay controller — manages note spawning from a chart,
## runs the game loop, and handles pause / end-of-song logic.


## Emitted when the player's score changes.
signal score_changed(new_score: int)
## Emitted when the player's combo changes.
signal combo_changed(new_combo: int)


## Game states.
enum GameState { PLAYING, PAUSED, FINISHED }


# --- Exported tuning ---

@export var note_speed: float = 400.0
@export var hit_zone_x: float = 640.0
@export var hit_window_range: float = 80.0
@export var spawn_offset: float = 1.25  # seconds before beat_time to spawn


# --- Internal state ---

var _game_state: GameState = GameState.FINISHED
var _elapsed_ms: float = 0.0
var _song_start_tick: int = 0

var _active_notes: Array[Node2D] = []
var _processed_indices: PackedInt32Array = PackedInt32Array()

var _score: int = 0
var _combo: int = 0

var _note_pool: PackedScene
var _note_scene_path: String = "res://scenes/note_base.tscn"


# --- Hardcoded test chart ---

var _chart: Array[Dictionary] = [
	{"time": 1250,  "side": "left"},
	{"time": 2500,  "side": "right"},
	{"time": 3750,  "side": "left"},
	{"time": 5000,  "side": "right"},
	{"time": 6250,  "side": "left"},
	{"time": 7500,  "side": "right"},
	{"time": 8750,  "side": "left"},
	{"time": 10000, "side": "right"},
	# Syncopated pattern
	{"time": 11250, "side": "left"},
	{"time": 11750, "side": "right"},
	{"time": 12250, "side": "left"},
	{"time": 12750, "side": "right"},
	# Fast run
	{"time": 14000, "side": "left"},
	{"time": 14150, "side": "right"},
	{"time": 14300, "side": "left"},
	{"time": 14450, "side": "right"},
	{"time": 14600, "side": "left"},
	{"time": 14750, "side": "right"},
	{"time": 15000, "side": "left"},
	{"time": 15500, "side": "right"},
	{"time": 16000, "side": "left"},
	{"time": 16500, "side": "right"},
	{"time": 17000, "side": "left"},
	{"time": 17500, "side": "right"},
	{"time": 18000, "side": "left"},
	{"time": 18500, "side": "right"},
	{"time": 19000, "side": "left"},
	{"time": 19500, "side": "right"},
	{"time": 20000, "side": "left"},
	{"time": 20500, "side": "right"},
]


# --- Nodes ---

@onready var note_container: Node2D = $NoteContainer


# --- Lifecycle ---

func _ready() -> void:
	# Load note scene pool.
	_note_pool = preload("res://scenes/note_base.tscn")
	if _note_pool == null:
		printerr("[Gameplay] Note scene not found at: %s" % _note_scene_path)


func get_game_state() -> GameState:
	return _game_state


func start_game() -> void:
	"""Begin a gameplay session."""
	_game_state = GameState.PLAYING
	_elapsed_ms = 0.0
	_song_start_tick = Time.get_ticks_msec()
	_active_notes.clear()
	_processed_indices.clear()
	_score = 0
	_combo = 0
	print("[Gameplay] Game started.")


func pause_game() -> void:
	"""Pause or resume the game."""
	if _game_state == GameState.PLAYING:
		_game_state = GameState.PAUSED
		set_process(false)
		print("[Gameplay] Paused.")
	elif _game_state == GameState.PAUSED:
		_game_state = GameState.PLAYING
		set_process(true)
		print("[Gameplay] Resumed.")


func finish_game() -> void:
	"""Transition to finished state."""
	_game_state = GameState.FINISHED
	set_process(false)
	print("[Gameplay] Finished. Score: %d  Combo: %d" % [_score, _combo])


# --- Main loop ---

func _process(delta: float) -> void:
	if _game_state == GameState.PAUSED or _game_state == GameState.FINISHED:
		return

	_elapsed_ms = float(Time.get_ticks_msec() - _song_start_tick)

	# Spawn notes based on chart timing.
	_spawn_notes()

	# Evaluate hits for notes near the hit zone.
	_evaluate_hits()

	# Handle missed notes (auto-miss by note_base, then remove from active).
	_handle_missed_notes()

	# Check if all notes have been evaluated.
	if _is_game_finished():
		finish_game()
		return


# --- Spawning ---

func _spawn_notes() -> void:
	var idx: int = 0
	for entry in _chart:
		if idx in _processed_indices:
			idx += 1
			continue
		var beat_time_ms: float = entry["time"] as float
		if _elapsed_ms >= beat_time_ms - (spawn_offset * 1000.0):
			_spawn_note(entry, idx)
		idx += 1


func _spawn_note(entry: Dictionary, idx: int) -> void:
	if _note_pool == null:
		printerr("[Gameplay] Note pool is null, cannot spawn.")
		return

	var note: Node2D = _note_pool.instantiate()
	if note == null:
		printerr("[Gameplay] Failed to instantiate note scene.")
		return

	# Configure note properties.
	var note_script: Script = note.get_script()
	if note_script is GDScript:
		note.set("note_speed", note_speed)
		note.set("hit_zone_position", hit_zone_x)
		note.set("hit_window_range", hit_window_range)
		note.set("side", entry["side"] as String)

	# Connect to hit / miss signals.
	if note.has_signal("hit_emitted"):
		note.hit_emitted.connect(_on_note_hit.bind(idx))
	if note.has_signal("miss_emitted"):
		note.miss_emitted.connect(_on_note_miss.bind(idx))

	# Add to scene and track.
	note_container.add_child(note)
	_active_notes.append(note)


# --- Hit / Miss evaluation ---

func _handle_missed_notes() -> void:
	var idx: int = 0
	for note in _active_notes:
		if is_instance_valid(note):
			if note.get("is_missed") as bool:
				if idx not in _processed_indices:
					_processed_indices.append(idx)
		idx += 1


func _evaluate_hits() -> void:
	var idx: int = 0
	for note in _active_notes:
		if not is_instance_valid(note):
			idx += 1
			continue
		var hit_val: bool = note.get("is_hit") as bool
		var miss_val: bool = note.get("is_missed") as bool
		if hit_val or miss_val:
			idx += 1
			continue
		var pos_x: float = note.position.x
		if pos_x >= hit_zone_x - hit_window_range and pos_x <= hit_zone_x + hit_window_range:
			var input_side: String = _get_input_side()
			if input_side != "":
				note.callp("hit", input_side)
				if idx not in _processed_indices:
					_processed_indices.append(idx)
		idx += 1


# --- Game completion ---

func _is_game_finished() -> bool:
	return _processed_indices.size() >= _chart.size()


# --- Scoring ---

func _on_note_hit(note_idx: int) -> void:
	if note_idx not in _processed_indices:
		_processed_indices.append(note_idx)
	_combo += 1
	var points: int = _calculate_score_points(note_idx)
	_score += points
	score_changed.emit(_score)
	combo_changed.emit(_combo)


func _on_note_miss(note_idx: int) -> void:
	if note_idx not in _processed_indices:
		_processed_indices.append(note_idx)
	_combo = 0
	score_changed.emit(_score)
	combo_changed.emit(_combo)


func _calculate_score_points(_note_idx: int) -> int:
	"""Simple scoring: 100 points per hit."""
	return 100


# --- Input ---

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			pause_game()
			return

		var input_side: String = _get_input_side_from_key(event)
		if input_side != "":
			_try_hit_note(input_side)


func _get_input_side() -> String:
	var side: String = ""
	if Input.is_action_just_pressed("left_action"):
		side = "left"
	if Input.is_action_just_pressed("right_action"):
		side = "right"
	return side


func _get_input_side_from_key(event: InputEvent) -> String:
	if event.keycode == KEY_D or event.keycode == 4194319:
		return "left"
	if event.keycode == KEY_K or event.keycode == 4194321:
		return "right"
	return ""


func _try_hit_note(side: String) -> void:
	for note in _active_notes:
		if not is_instance_valid(note):
			continue
		if note.get("is_hit") as bool or note.get("is_missed") as bool:
			continue
		var pos_x: float = note.position.x
		if pos_x >= hit_zone_x - hit_window_range and pos_x <= hit_zone_x + hit_window_range:
			note.callp("hit", side)
			break


# --- Cleanup ---

func stop_game() -> void:
	"""End the gameplay session and clean up all notes."""
	for note in _active_notes:
		if is_instance_valid(note):
			note.queue_free()
	_active_notes.clear()
	_processed_indices.clear()
	_game_state = GameState.FINISHED
