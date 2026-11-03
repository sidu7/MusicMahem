class_name GameplayController extends Node2D
"""Main gameplay controller ΓÇö spawns notes from a hardcoded chart,
updates note positions, and handles song start/end lifecycle."""


# ΓöÇΓöÇ References ΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇ

@onready var note_container: Node2D = $NoteContainer
@onready var drum_visual: Node = $DrumVisual
@onready var hud: Node = $HUD
@onready var input_manager: Node = $InputManager
@onready var scoring_system: Node = $ScoringSystem

# Hit zone X position (center of drum)
const HIT_ZONE_X: float = 640.0
# Scroll speed (pixels per second)
const SCROLL_SPEED: float = 400.0

# ΓöÇΓöÇ Chart data ΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇ
# Hardcoded beatmap for Phase 1 testing.
# Each entry: [song_time_seconds, NoteType.LEFT or NoteType.RIGHT]
var _chart: Array = [
	[0.5, NoteBase.NoteType.LEFT],
	[1.0, NoteBase.NoteType.RIGHT],
	[1.5, NoteBase.NoteType.LEFT],
	[2.0, NoteBase.NoteType.RIGHT],
	[2.5, NoteBase.NoteType.LEFT],
	[3.0, NoteBase.NoteType.RIGHT],
	[3.5, NoteBase.NoteType.LEFT],
	[4.0, NoteBase.NoteType.RIGHT],
	# Syncopated pattern
	[4.5, NoteBase.NoteType.LEFT],
	[4.75, NoteBase.NoteType.RIGHT],
	[5.0, NoteBase.NoteType.LEFT],
	[5.5, NoteBase.NoteType.RIGHT],
	[6.0, NoteBase.NoteType.LEFT],
	[6.5, NoteBase.NoteType.RIGHT],
	[7.0, NoteBase.NoteType.LEFT],
	[7.5, NoteBase.NoteType.RIGHT],
	[8.0, NoteBase.NoteType.LEFT],
	[8.5, NoteBase.NoteType.RIGHT],
	# Fast run
	[9.0, NoteBase.NoteType.LEFT],
	[9.15, NoteBase.NoteType.RIGHT],
	[9.3, NoteBase.NoteType.LEFT],
	[9.45, NoteBase.NoteType.RIGHT],
	[9.6, NoteBase.NoteType.LEFT],
	[9.75, NoteBase.NoteType.RIGHT],
	[10.0, NoteBase.NoteType.LEFT],
	[10.5, NoteBase.NoteType.RIGHT],
	[11.0, NoteBase.NoteType.LEFT],
	[11.5, NoteBase.NoteType.RIGHT],
	[12.0, NoteBase.NoteType.LEFT],
	[12.5, NoteBase.NoteType.RIGHT],
	[13.0, NoteBase.NoteType.LEFT],
	[13.5, NoteBase.NoteType.RIGHT],
	[14.0, NoteBase.NoteType.LEFT],
	[14.5, NoteBase.NoteType.RIGHT],
	[15.0, NoteBase.NoteType.LEFT],
	[15.5, NoteBase.NoteType.RIGHT],
]

# Track which chart entries have been spawned
var _spawned_indices: Array[int] = []

# All active note instances (for input manager to evaluate)
var all_notes: Array[NoteBase] = []

# Song start time reference
var _song_start_time: float = 0.0


# ΓöÇΓöÇ Lifecycle ΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇ

func _ready() -> void:
	# Connect scoring signals to HUD
	scoring_system.score_changed.connect(_on_score_changed)
	scoring_system.combo_changed.connect(_on_combo_changed)

	# Wait for input manager to have the all_notes reference
	_init_input_manager()


func _init_input_manager() -> void:
	"""Give InputManager a reference to our active notes array."""
	if is_instance_valid(input_manager):
		input_manager.call("_set_notes", all_notes)


func _get_audio() -> Node:
	"""Lazy reference to the AudioManager autoload."""
	return get_node("/root/AudioManager")


# ΓöÇΓöÇ Start / Stop ΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇ

func start_game(song_path: String = "") -> void:
	"""Begin a gameplay session."""
	_song_start_time = Time.get_ticks_msec() / 1000.0
	_spawned_indices.clear()

	# Reset scoring
	scoring_system.reset()

	# Load and play audio if a song path is provided
	if song_path != "" and song_path != "NONE":
		_get_audio().play_song(song_path)

	# Reset HUD
	if is_instance_valid(hud) and hud.has_method("reset"):
		hud.reset()

	print("[Gameplay] Song started at time: ", _song_start_time)


func stop_game() -> void:
	"""End the gameplay session and clean up notes."""
	_get_audio().stop()

	# Queue free all note instances
	for note in all_notes:
		if is_instance_valid(note):
			note.queue_free()
	all_notes.clear()
	_spawned_indices.clear()


# ΓöÇΓöÇ Main loop ΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇ

func _process(_delta: float) -> void:
	var current_time: float = Time.get_ticks_msec() / 1000.0 - _song_start_time

	# Check if song has finished
	if not _get_audio().is_playing() and current_time > 1.0:
		stop_game()
		return

	# Spawn notes based on chart
	_spawn_notes(current_time)

	# Update all active notes
	for note in all_notes:
		if is_instance_valid(note):
			note.hit_zone_x = HIT_ZONE_X
			note.scroll_speed = SCROLL_SPEED
			note.update_position(current_time)

		# Auto-miss notes that pass the hit zone
		if not note.is_hit and note.beat_time - current_time < -0.3:
			note.miss()
			scoring_system.on_note_missed()

			# Show judgment on HUD
			if is_instance_valid(hud) and hud.has_method("show_judgment"):
				hud.show_judgment("Miss")


# ΓöÇΓöÇ Spawning ΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇ

func _spawn_notes(current_time: float) -> void:
	for i in range(_chart.size()):
		if i in _spawned_indices:
			continue

		var beat_time: float = _chart[i][0] as float
		var note_type: NoteBase.NoteType = _chart[i][1] as NoteBase.NoteType

		# Spawn 1.5 seconds before the beat so the note scrolls in from off-screen
		if current_time >= beat_time - 1.5:
			_spawn_note(beat_time, note_type)
			_spawned_indices.append(i)


func _spawn_note(beat_time: float, note_type: NoteBase.NoteType) -> void:
	var note_packed: PackedScene = preload("res://scenes/note.tscn")
	if not note_packed:
		print("[Gameplay] WARNING: note.tscn not found!")
		return

	var note: NoteBase = note_packed.instantiate() as NoteBase
	if note == null:
		print("[Gameplay] WARNING: Failed to instantiate note scene!")
		return

	note.beat_time = beat_time
	note.note_type = note_type
	note.owner = self

	note_container.add_child(note)
	all_notes.append(note)


# ΓöÇΓöÇ Signal handlers ΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇ

func _on_score_changed(new_score: int) -> void:
	if is_instance_valid(hud) and hud.has_method("update_score"):
		hud.update_score(new_score)


func _on_combo_changed(new_combo: int) -> void:
	if is_instance_valid(hud) and hud.has_method("update_combo"):
		hud.update_combo(new_combo)
