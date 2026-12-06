extends Node2D
## Gameplay controller — manages note spawning from a chart,
## runs the game loop using the song clock, and handles hit evaluation.
##
## The song clock (AudioManager.get_elapsed_ms()) is the sole timing source.

const _GameConstants = preload("res://scripts/core/game_constants.gd")
const _NoteBase = preload("res://scripts/gameplay/note_base.gd")
const _DrumVisual = preload("res://scripts/ui/drum_visual.gd")
const _HitEffectScene = preload("res://scenes/hit_effect.tscn")
const _HitEffectScript = preload("res://scripts/gameplay/hit_effect.gd")
## Rank screen shown when the song finishes (Phase 2 Task 6, Issue #67).
const _RankScreenScene = preload("res://scenes/rank_screen.tscn")
## Mixed test chart provider (Phase 2 Task 7, Issue #68) — doubles, rapid
## sequences, and side routing for deterministic gameplay testing.
const _TestChartMixed = preload("res://scripts/gameplay/test_chart_mixed.gd")
## Note positions are computed from chart time, never accumulated with delta.


## Emitted when the player's score changes.
signal score_changed(new_score: int)
## Emitted when the player's combo changes.
signal combo_changed(new_combo: int)
## Emitted when the song finishes, with the final results dictionary from
## ScoringSystem.get_results() (contract: Phase 1 Task 3). The rank screen
## (Phase 2 Task 6) is shown with these results; Phase 5 adds high-score flow.
signal game_finished(results: Dictionary)


## Game states.
enum GameState { PLAYING, PAUSED, FINISHED }


# --- Configuration ---

## When true, _ready() swaps the hardcoded chart below for the deterministic
## mixed test chart (scripts/gameplay/test_chart_mixed.gd): doubles, rapid
## sequences, and side routing (Phase 2 Task 7). Default false keeps the
## shipped chart, so scenes/gameplay.tscn needs no rebuild; test scenes flip
## this in code before adding the node to the tree.
@export var use_mixed_chart: bool = false


# --- Internal state ---

var _game_state: GameState = GameState.PLAYING
var _song_start_ms: float = 0.0
var _local_elapsed_ms: float = 0.0

var _active_notes: Array[_NoteBase] = []
var _processed_indices: PackedInt32Array = PackedInt32Array()
var _spawned_indices: PackedInt32Array = PackedInt32Array()
var _note_to_index: Dictionary = {}

var _note_pool: PackedScene
var _note_scene_path: String = "res://scenes/note_base.tscn"


# --- Hardcoded test chart ---

var _chart: Array[Dictionary] = [
	# Sparse section — every ~167ms (about 360 BPM feel)
	{"time": 1250,  "side": "left"},
	{"time": 1417,  "side": "right"},
	{"time": 1583,  "side": "left"},
	{"time": 1750,  "side": "right"},
	{"time": 1917,  "side": "left"},
	{"time": 2083,  "side": "right"},
	{"time": 2250,  "side": "left"},
	{"time": 2417,  "side": "right"},
	# Syncopated pattern — 500ms gaps
	{"time": 11250, "side": "left"},
	{"time": 11750, "side": "right"},
	{"time": 12250, "side": "left"},
	{"time": 12750, "side": "right"},
	# Fast run — 150ms gaps
	{"time": 14000, "side": "left"},
	{"time": 14150, "side": "right"},
	{"time": 14300, "side": "left"},
	{"time": 14450, "side": "right"},
	{"time": 14600, "side": "left"},
	{"time": 14750, "side": "right"},
	{"time": 15000, "side": "left"},
	# Closing section — 250ms gaps
	{"time": 15500, "side": "right"},
	{"time": 15750, "side": "left"},
	{"time": 16000, "side": "right"},
	{"time": 16250, "side": "left"},
	{"time": 16500, "side": "right"},
	{"time": 16750, "side": "left"},
	{"time": 17000, "side": "right"},
	{"time": 17250, "side": "left"},
	{"time": 17500, "side": "right"},
	{"time": 17750, "side": "left"},
	{"time": 18000, "side": "right"},
]


# --- Nodes ---

@onready var note_container: Node2D = $NoteContainer
## Drum visual (drum_visual.gd) — flashes the hit half via flash(side).
## Null when this script runs detached (e.g. headless hit-eval tests).
@onready var drum: _DrumVisual = get_node_or_null("Drum") as _DrumVisual
## Effects container (contract: direct child of root) — hit effects are
## parented here. Null when this script runs detached (headless tests).
@onready var effects: Node2D = get_node_or_null("Effects") as Node2D


# --- Lifecycle ---

func _ready() -> void:
	# Contract: the gameplay root belongs to the "gameplay" group.
	# (Groups are runtime state and are not serialized into .tscn files.)
	add_to_group("gameplay")

	# Optional mixed chart (Phase 2 Task 7, Issue #68): flip use_mixed_chart
	# in code before adding this node to the tree; _ready() then loads the
	# deterministic doubles/rapid-sequence chart instead of the hardcoded one.
	if use_mixed_chart:
		_chart = _TestChartMixed.get_mixed_chart()

	# Load note scene pool.
	_note_pool = preload("res://scenes/note_base.tscn")
	if _note_pool == null:
		printerr("[Gameplay] Note scene not found at: %s" % _note_scene_path)

	# Auto-start the game loop.
	if _game_state == GameState.PLAYING:
		start_game()
	
	print("[Gameplay] _ready: chart_size=%d spawned=%d" % [_chart.size(), _spawned_indices.size()])


func get_game_state() -> GameState:
	return _game_state


func start_game() -> void:
	"""Begin a gameplay session."""
	_game_state = GameState.PLAYING
	_song_start_ms = 0.0
	_local_elapsed_ms = 0.0
	_active_notes.clear()
	_processed_indices.clear()
	_spawned_indices.clear()
	ScoringSystem.reset()

	# Play the test click track using AudioManager (R5: song clock drives
	# note positions; the 120 BPM track is generated by tools/generate_test_audio.gd).
	var audio_path: String = "res://assets/audio/test_120bpm.wav"
	if not FileAccess.file_exists(audio_path):
		audio_path = "res://assets/audio/click.wav"
	if FileAccess.file_exists(audio_path):
		AudioManager.play_song(audio_path)
		print("[Gameplay] Starting song: %s" % audio_path)
	else:
		print("[Gameplay] WARNING: no test audio found, starting without audio")


func pause_game() -> void:
	"""Pause or resume the game."""
	if _game_state == GameState.PLAYING:
		_game_state = GameState.PAUSED
		set_process(false)
		# Freeze the song clock instead of stopping it, so resume()
		# continues from the exact paused position.
		AudioManager.pause()
	elif _game_state == GameState.PAUSED:
		_game_state = GameState.PLAYING
		AudioManager.resume()
		set_process(true)


func finish_game() -> void:
	"""Transition to finished state and show the rank screen (Phase 2 Task 6)."""
	_game_state = GameState.FINISHED
	set_process(false)
	# R5: stop the song clock when the game finishes.
	AudioManager.stop()
	# Unpause the tree if the game finished while paused, so the rank screen
	# is interactive (task-06 spec).
	if get_tree().paused:
		get_tree().paused = false
	var results: Dictionary = ScoringSystem.get_results()
	print("[Gameplay] Game finished. Results: %s" % results)
	# Notify listeners with the final results (contract: game_finished).
	game_finished.emit(results)
	_show_rank_screen(results)
	# Auto-exit headless test runs after the game finishes.
	# Windowed runs stay open so results can be inspected.
	if DisplayServer.get_name() == "headless":
		var t: Timer = Timer.new()
		add_child(t)
		t.wait_time = 0.5
		t.one_shot = true
		t.timeout.connect(func(): get_tree().quit(0))
		t.start()


## Instantiate the rank screen under UILayer (CanvasLayer, so the full-rect
## Control resolves against the viewport) and populate it with the final
## results (Phase 2 Task 6, Issue #67).
func _show_rank_screen(results: Dictionary) -> void:
	var ui_layer: CanvasLayer = $UILayer
	var rank_screen: Control = _RankScreenScene.instantiate()
	rank_screen.name = "RankScreen"
	ui_layer.add_child(rank_screen)
	rank_screen.show_results(results)


# --- Main loop ---

func _process(delta: float) -> void:
	if _game_state == GameState.PAUSED or _game_state == GameState.FINISHED:
		return

	# Song clock is the sole clock (Bug #2 fix).
	# Fallback: in headless mode delta may be 0; enforce a minimum for the clock.
	var effective_delta: float = delta
	if effective_delta < 1.0 / 60.0:
		effective_delta = 1.0 / 60.0

	var song_time_ms: float
	if AudioManager.is_playing:
		song_time_ms = AudioManager.get_elapsed_ms()
	else:
		_local_elapsed_ms += effective_delta * 1000.0
		song_time_ms = _local_elapsed_ms

	# Spawn notes based on chart timing.
	_spawn_notes(song_time_ms)

	# Update all active note positions from song clock (timing model fix).
	_update_note_positions(song_time_ms)

	# Auto-miss notes that passed the miss window.
	_evaluate_auto_misses(song_time_ms)

	# Prune inactive notes from _active_notes (Bug #9 fix).
	_prune_inactive_notes()

	# Check if all notes have been evaluated.
	if _is_game_finished():
		finish_game()


# --- Spawning ---

func _spawn_notes(song_time_ms: float) -> void:
	var idx: int = 0
	for entry in _chart:
		if idx in _spawned_indices:
			idx += 1
			continue
		var beat_time_ms: float = entry["time"] as float
		var travel_time_ms: float = (_GameConstants.NOTE_SPAWN_X - _GameConstants.HIT_ZONE_X) / _GameConstants.NOTE_SPEED * 1000.0
		var spawn_time_ms: float = beat_time_ms - travel_time_ms
		if song_time_ms >= spawn_time_ms:
			_spawn_note(entry, idx)
			_spawned_indices.append(idx)
		idx += 1


func _spawn_note(entry: Dictionary, idx: int) -> void:
	if _note_pool == null:
		printerr("[Gameplay] Note pool is null, cannot spawn.")
		return

	var note: _NoteBase = _note_pool.instantiate() as _NoteBase
	if note == null:
		printerr("[Gameplay] Failed to instantiate note scene.")
		return

	# Configure note via setup() — the contract method.
	# NoteBase._apply_side_visual() sets Body.color from `side` (single source
	# of truth); the controller must not duplicate color logic here.
	var note_side: String = entry["side"] as String
	note.setup(note_side, float(entry["time"]), _GameConstants.NOTE_SPEED)

	# Connect to hit / miss signals.
	note.hit_emitted.connect(_on_note_hit)
	note.miss_emitted.connect(_on_note_miss)

	# Add to scene and track.
	note_container.add_child(note)
	note.position.x = _GameConstants.NOTE_SPAWN_X
	note.position.y = _GameConstants.NOTE_LANE_Y

	print("[Gameplay] Spawned note idx=%d side=%s chart_time=%dms" % [
		idx, note_side, int(entry["time"])
	])
	_active_notes.append(note)
	_note_to_index[note] = idx


# --- Position updates ---

## Update all active note positions from the song clock.
## Formula: position.x = HIT_ZONE_X + ((chart_time_ms - song_time_ms) / 1000.0) * note_speed
func _update_note_positions(song_time_ms: float) -> void:
	for note in _active_notes:
		if is_instance_valid(note):
			note.update_position(song_time_ms)


# --- Hit / Miss evaluation ---

## Auto-miss notes that have passed the miss window.
func _evaluate_auto_misses(song_time_ms: float) -> void:
	for note in _active_notes:
		if is_instance_valid(note) and not note.is_hit and not note.is_missed:
			var delta: float = note.timing_delta_ms(song_time_ms)
			if delta < -_GameConstants.MISS_WINDOW_MS:
				note.mark_miss()


## Prune inactive notes from _active_notes (Bug #9 fix).
func _prune_inactive_notes() -> void:
	var active: Array[_NoteBase] = []
	for note in _active_notes:
		if is_instance_valid(note) and not note.is_hit and not note.is_missed:
			active.append(note)
		else:
			_note_to_index.erase(note)
	_active_notes = active


# --- Game completion ---

func _is_game_finished() -> bool:
	return _spawned_indices.size() >= _chart.size() and _processed_indices.size() >= _chart.size()


# --- Scoring ---

func _on_note_hit(note: _NoteBase) -> void:
	var idx: int = _note_to_index.get(note, -1)
	if idx >= 0 and idx not in _processed_indices:
		_processed_indices.append(idx)
	# Phase 2 Task 3: flash the drum half matching the hit note's side.
	# hit_emitted fires exactly once per successful hit (idempotent
	# mark_hit()), so misses never flash. Null-guarded for detached tests.
	if drum != null:
		drum.flash(note.side)
	# Phase 2 Task 4: spawn the expanding ring at the hit zone for the hit
	# note's side. Misses never reach this handler, so no ring on a miss.
	_spawn_hit_effect(note.side)
	score_changed.emit(ScoringSystem.score)
	combo_changed.emit(ScoringSystem.combo)


## Spawn a hit effect (expanding ring) under the Effects container at the
## contract hit-zone position, colored by the hit note's side. The effect
## frees itself when its animation completes (no node accumulation).
func _spawn_hit_effect(side: String) -> void:
	if effects == null:
		return
	var fx: _HitEffectScript = _HitEffectScene.instantiate() as _HitEffectScript
	if fx == null:
		printerr("[Gameplay] Failed to instantiate hit effect scene.")
		return
	fx.setup(side)
	effects.add_child(fx)


func _on_note_miss(note: _NoteBase) -> void:
	var idx: int = _note_to_index.get(note, -1)
	if idx >= 0 and idx not in _processed_indices:
		_processed_indices.append(idx)
		ScoringSystem.miss()
	score_changed.emit(ScoringSystem.score)
	combo_changed.emit(ScoringSystem.combo)


# --- Public API ---

## Handle the pause action (pause_action — Escape by default).
## Never hardcode KEY_ESCAPE here; the action is the contract.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_action"):
		pause_game()


## Get the current song time in milliseconds.
## The song clock (AudioManager) is the sole timing source while audio
## plays; otherwise fall back to the monotonic local clock used by _process
## (headless runs with no audio driver output).
func _get_song_time_ms() -> float:
	if AudioManager.is_playing:
		return AudioManager.get_elapsed_ms()
	return _local_elapsed_ms


## Get the list of currently active (not yet hit/missed) notes.
func get_active_notes() -> Array[_NoteBase]:
	return _active_notes


## Evaluate a hit for the given side.
## Filters by side first, then picks the note with smallest timing delta (Bug #4 fix).
func evaluate_hit(side: String) -> void:
	if _game_state != GameState.PLAYING:
		return

	var song_time_ms: float = _get_song_time_ms()
	var best_note: _NoteBase = null
	var best_delta: float = INF

	for note in _active_notes:
		if not is_instance_valid(note):
			continue
		if note.is_hit or note.is_missed:
			continue
		if note.side != side:
			continue
		var delta: float = abs(note.timing_delta_ms(song_time_ms))
		if delta < best_delta:
			best_delta = delta
			best_note = note

	if best_note != null and best_delta <= _GameConstants.GOOD_WINDOW_MS:
		# Determine quality.
		if best_delta <= _GameConstants.PERFECT_WINDOW_MS:
			best_note.mark_hit()
			ScoringSystem.perfect_hit()
		else:
			best_note.mark_hit()
			ScoringSystem.good_hit()
		score_changed.emit(ScoringSystem.score)
		combo_changed.emit(ScoringSystem.combo)
	else:
		# Wrong-side input or too far — ignore (no penalty).
		pass


# --- Cleanup ---

func stop_game() -> void:
	"""End the gameplay session and clean up all notes."""
	for note in _active_notes:
		if is_instance_valid(note):
			note.queue_free()
	_active_notes.clear()
	_processed_indices.clear()
	_spawned_indices.clear()
	_game_state = GameState.FINISHED
