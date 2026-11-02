## Gameplay — Main gameplay scene.
## Spawns notes from a beatmap, processes hits, tracks scoring.
class_name Gameplay extends Node2D

@onready var note_container: Node2D = $NoteContainer
@onready var drum: Drum = $DrumVisual
@onready var hud: HUD = $HUD
@onready var judgment: Judgment = $Judgment
@onready var hit_zone_marker: Node2D = $HitZoneMarker

var beatmap: Beatmap = null
var _active_notes: Array[NoteBase] = []
var _notes_index: int = 0

# Public accessors for other scripts
var active_notes: Array[NoteBase]:
	get: return _active_notes
var notes_index: int:
	get: return _notes_index
var _scoring_system: ScoringSystem = null
var _input_manager: InputManager = null
var _game_state: String = "playing"  # "playing", "paused", "finished"
var _song_start_time: float = 0.0

# Hit zone X position (where notes should be hit)
const HIT_ZONE_X: float = 200.0

# Note scene references
var _left_note_scene: PackedScene
var _right_note_scene: PackedScene


func _ready() -> void:
	# Preload note scenes
	_left_note_scene = preload("res://scenes/left_note.tscn")
	_right_note_scene = preload("res://scenes/right_note.tscn")

	# Initialize subsystems
	_scoring_system = ScoringSystem.new()
	_input_manager = InputManager.new()
	add_child(_input_manager)

	# Connect scoring signals to HUD and judgment
	_scoring_system.score_changed.connect(_on_score_changed)
	_scoring_system.combo_changed.connect(_on_combo_changed)
	_scoring_system.judgment_issued.connect(_on_judgment_issued)

	# Pass scoring system to HUD for accuracy display
	hud.set_scoring_system(_scoring_system)

	# Connect input signals
	_input_manager.left_pressed.connect(_on_left_pressed)
	_input_manager.right_pressed.connect(_on_right_pressed)

	# Set drum position
	drum.position.x = HIT_ZONE_X

	# Set hit zone marker
	hit_zone_marker.position.x = HIT_ZONE_X

	# Connect drum hit signals
	drum.left_hit.connect(_on_drum_hit_left)
	drum.right_hit.connect(_on_drum_hit_right)

	# Start game
	_scoring_system.reset()
	_game_state = "playing"
	_song_start_time = Engine.get_process_time()


func set_beatmap(bm: Beatmap) -> void:
	beatmap = bm
	if beatmap != null:
		_scoring_system.reset()
		notes_index = 0
		active_notes.clear()


func _process(delta: float) -> void:
	if _game_state != "playing":
		return

	# Get current song time from AudioManager
	var song_time: float = AudioManager.get_time()
	if song_time == 0.0 and beatmap != null:
		# Fallback: use elapsed time since game start
		song_time = Engine.get_process_time() - _song_start_time

	# Update all note positions
	for note in active_notes:
		note.song_time = song_time
		note.update_position(song_time)
		hit_zone_marker.position.x = HIT_ZONE_X

	# Check for auto-misses
	var to_remove: Array[int] = []
	for i in range(active_notes.size() - 1, -1, -1):
		var note = active_notes[i]
		if note.should_auto_miss(0.2):
			note.mark_miss()
			_scoring_system.process_judgment("Miss")
			to_remove.append(i)

	# Remove missed notes (in reverse to avoid index issues)
	for i in to_remove:
		if i < active_notes.size():
			var removed_note = active_notes.pop_at(i)
			removed_note.queue_free()

	# Spawn new notes that should be on screen
	_spawn_notes_for_time(song_time)

	# Check if song has ended
	if beatmap != null and song_time >= beatmap.total_duration:
		_end_song()


func _spawn_notes_for_time(current_time: float) -> void:
	"""Spawn notes that are approaching the hit zone."""
	if beatmap == null or beatmap.notes.size() == 0:
		return

	var spawn_window: float = 4.0  # Notes spawn within 4 seconds of hit zone

	while _notes_index < beatmap.notes.size():
		var note_data = beatmap.notes[_notes_index]
		var note_time: float = note_data["time"]

		# If the note is within the spawn window, create it
		if note_time - current_time <= spawn_window:
			_spawn_note(note_data)
			_notes_index += 1
		else:
			break


func _spawn_note(note_data: Dictionary) -> void:
	"""Create and add a note instance to the scene."""
	var note_type_str: String = note_data["type"]
	var note_time: float = note_data["time"]

	var note: NoteBase
	if note_type_str == "left":
		note = _left_note_scene.instantiate() as NoteBase
		note.note_type = NoteBase.NoteType.LEFT
	else:
		note = _right_note_scene.instantiate() as NoteBase
		note.note_type = NoteBase.NoteType.RIGHT

	note.beat_time = note_time
	note.scroll_speed = beatmap.scroll_speed
	note.set_hit_zone(HIT_ZONE_X)

	note_container.add_child(note)
	_active_notes.append(note)


func _on_left_pressed() -> void:
	"""Process a LEFT key press — find nearest unhit LEFT note."""
	_evaluate_input(NoteBase.NoteType.LEFT)
	drum.hit_left()


func _on_right_pressed() -> void:
	"""Process a RIGHT key press — find nearest unhit RIGHT note."""
	_evaluate_input(NoteBase.NoteType.RIGHT)
	drum.hit_right()


func _evaluate_input(type: NoteBase.NoteType) -> void:
	"""Find the nearest unhit note of the given type and evaluate."""
	if beatmap == null or active_notes.size() == 0:
		return

	var best_note: NoteBase = null
	var best_time_diff: float = INF

	for note in active_notes:
		if not note.is_active():
			continue
		if note.note_type != type:
			continue

		var time_diff: float = abs(note.beat_time - note.song_time)
		if time_diff < best_time_diff:
			best_time_diff = time_diff
			best_note = note

	if best_note == null:
		return

	# Evaluate the hit
	var judgment_str: String = InputManager.evaluate_hit(best_note, type)
	if judgment_str == "":
		return  # Too early/late — ignore

	# Apply judgment
	best_note.mark_hit(judgment_str)
	_scoring_system.process_judgment(judgment_str)


func _on_score_changed(new_score: int) -> void:
	hud.update_score(new_score)


func _on_combo_changed(new_combo: int) -> void:
	hud.update_combo(new_combo)


func _on_judgment_issued(judgment_str: String, points: int, combo: int) -> void:
	"""Show the judgment popup."""
	if judgment != null and judgment.visible == false:
		judgment.show_judgment(judgment_str, points)


func _on_drum_hit_left() -> void:
	pass  # Visual feedback handled in drum.gd


func _on_drum_hit_right() -> void:
	pass  # Visual feedback handled in drum.gd


func _end_song() -> void:
	if _game_state != "playing":
		return

	_game_state = "finished"
	AudioManager.stop()

	# Show rank screen
	_show_rank_screen()


func _show_rank_screen() -> void:
	"""Display the rank screen overlay."""
	# Create a rank screen overlay
	var overlay := CanvasLayer.new()
	add_child(overlay)

	var color_rect := ColorRect.new()
	color_rect.anchor_right = 1.0
	color_rect.anchor_bottom = 1.0
	color_rect.color = Color(0.1, 0.1, 0.15, 0.9)
	overlay.add_child(color_rect)

	var vbox := VBoxContainer.new()
	vbox.horizontal_alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	color_rect.add_child(vbox)

	# Title
	var title := Label.new()
	title.text = "Song Complete!"
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color.WHITE)
	vbox.add_child(title)

	# Rank
	var rank := Label.new()
	var rank_str: String = _scoring_system.get_rank()
	rank.text = rank_str
	rank.add_theme_font_size_override("font_size", 72)
	var rank_colors: Dictionary = {
		"S": Color("#FFD700"),
		"A": Color("#90EE90"),
		"B": Color("#87CEEB"),
		"C": Color("#DDA0DD"),
		"D": Color("#FF6B6B"),
	}
	rank.add_theme_color_override("font_color", rank_colors.get(rank_str, Color.WHITE))
	vbox.add_child(rank)

	# Score
	var score := Label.new()
	score.text = "Score: %d" % _scoring_system.score
	score.add_theme_font_size_override("font_size", 28)
	score.add_theme_color_override("font_color", Color.WHITE)
	vbox.add_child(score)

	# Stats
	var stats := Label.new()
	stats.text = "Perfect: %d | Good: %d | Ok: %d | Poor: %d | Miss: %d" % [
		_scoring_system.perfects,
		_scoring_system.goods,
		_scoring_system.oks,
		_scoring_system.poors,
		_scoring_system.misses,
	]
	stats.add_theme_font_size_override("font_size", 18)
	stats.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	vbox.add_child(stats)

	# Accuracy
	var acc := Label.new()
	acc.text = "Accuracy: %.1f%%" % _scoring_system.get_accuracy()
	acc.add_theme_font_size_override("font_size", 22)
	acc.add_theme_color_override("font_color", Color(1, 1, 1))
	vbox.add_child(acc)

	# Max combo
	var combo_label := Label.new()
	combo_label.text = "Max Combo: %d" % _scoring_system.max_combo
	combo_label.add_theme_font_size_override("font_size", 20)
	combo_label.add_theme_color_override("font_color", Color(1, 0.8, 0))
	vbox.add_child(combo_label)

	# Separator
	var sep := CenterContainer.new()
	vbox.add_child(sep)

	# Buttons row
	var btn_row := HBoxContainer.new()
	sep.add_child(btn_row)

	var retry_btn := Button.new()
	retry_btn.text = "Retry"
	retry_btn.pressed.connect(_on_retry)
	btn_row.add_child(retry_btn)

	var menu_btn := Button.new()
	menu_btn.text = "Back to Menu"
	menu_btn.pressed.connect(_on_back_to_menu)
	btn_row.add_child(menu_btn)


func _on_retry() -> void:
	get_tree().reload_current_scene()


func _on_back_to_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _unhandled_input(event: InputEvent) -> void:
	"""Handle pause toggle."""
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			if _game_state == "playing":
				AudioManager.pause()
				_game_state = "paused"
				_input_block()
				var pause_overlay := _create_pause_overlay()
				get_tree().root.add_child(pause_overlay)
			elif _game_state == "paused":
				AudioManager.resume()
				_game_state = "playing"
				_input_unblock()

	# Ignore gameplay keys during pause or after song ends
	if _game_state != "playing" and event is InputEventKey:
		if event.keycode == KEY_D or event.keycode == KEY_K or \
		   event.keycode == KEY_LEFT or event.keycode == KEY_RIGHT:
			accept_event()


func _input_block() -> void:
	# Disable input processing during pause
	pass


func _input_unblock() -> void:
	# Re-enable input processing
	pass


func _create_pause_overlay() -> CanvasLayer:
	var overlay := CanvasLayer.new()

	var color_rect := ColorRect.new()
	color_rect.anchor_right = 1.0
	color_rect.anchor_bottom = 1.0
	color_rect.color = Color(0, 0, 0, 0.5)
	overlay.add_child(color_rect)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	color_rect.add_child(vbox)

	var title := Label.new()
	title.text = "PAUSED"
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Color.WHITE)
	vbox.add_child(title)

	var resume_btn := Button.new()
	resume_btn.text = "Resume"
	resume_btn.pressed.connect(_on_resume)
	vbox.add_child(resume_btn)

	var quit_btn := Button.new()
	quit_btn.text = "Quit to Menu"
	quit_btn.pressed.connect(_on_quit_to_menu)
	vbox.add_child(quit_btn)

	return overlay


func _on_resume() -> void:
	AudioManager.resume()
	_game_state = "playing"
	for child in get_tree().root.get_children():
		if child is CanvasLayer and child != $HUD and child != $Judgment:
			child.queue_free()


func _on_quit_to_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
