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
	ScoringSystem.reset()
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
	print("[Gameplay] Finished. Score: %d  Combo: %d  Max Combo: %d  Accuracy: %.2f" % [ScoringSystem.score, ScoringSystem.combo, ScoringSystem.max_combo, ScoringSystem.get_accuracy()])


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
	# Clean up dead notes and track processed indices.
	var idx: int = 0
	for note in _active_notes:
		if is_instance_valid(note):
			if note.get("is_hit") as bool or note.get("is_missed") as bool:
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
	# Delegate scoring to ScoringSystem with quality based on timing.
	var hit_quality: String = _determine_hit_quality(note_idx)
	if hit_quality == "perfect":
		ScoringSystem.perfect_hit()
	else:
		ScoringSystem.good_hit()
	# Forward signals from ScoringSystem.
	score_changed.emit(ScoringSystem.score)
	combo_changed.emit(ScoringSystem.combo)


func _on_note_miss(note_idx: int) -> void:
	if note_idx not in _processed_indices:
		_processed_indices.append(note_idx)
	ScoringSystem.miss()
	# Forward signals from ScoringSystem.
	score_changed.emit(ScoringSystem.score)
	combo_changed.emit(ScoringSystem.combo)


## Determine hit quality based on how close the note is to the hit zone center.
## Returns "perfect" if within 20px, "good" otherwise.
func _determine_hit_quality(note_idx: int) -> String:
	if note_idx >= _active_notes.size():
		return "good"
	var note: Node2D = _active_notes[note_idx]
	if not is_instance_valid(note):
		return "good"
	var distance: float = abs(note.position.x - hit_zone_x)
	if distance <= 20.0:
		return "perfect"
	return "good"


# --- Public API ---

## Handle Escape key for pause toggle.
## D / K keys are handled by InputManager via _unhandled_input.
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed:
		pause_game()


## Get the list of currently active (not yet hit/missed) notes.
## Called by InputManager to query notes for hit evaluation.
func get_active_notes() -> Array[Node2D]:
	return _active_notes


## Evaluate a hit for the given side.
## Called by InputManager when the player presses D or K.
func evaluate_hit(side: String) -> void:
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
