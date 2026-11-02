## Upload Wizard — Allows users to upload audio files and auto-generate beatmaps.
class_name UploadWizard extends Control

@onready var song_file_label: Label = $VBoxContainer/SongFileLabel
@onready var browse_button: Button = $VBoxContainer/BrowseButton
@onready var difficulty_combo: OptionButton = $VBoxContainer/DifficultyCombo
@onready var bpm_label: Label = $VBoxContainer/BPMLabel
@onready var analyze_button: Button = $VBoxContainer/AnalyzeButton
@onready var progress_bar: ProgressBar = $VBoxContainer/ProgressBar
@onready var status_label: Label = $VBoxContainer/StatusLabel


var selected_file: String = ""
var detected_bpm: float = 120.0


func _ready() -> void:
	# Set difficulty options
	difficulty_combo.add_item("Easy")
	difficulty_combo.add_item("Normal")
	difficulty_combo.add_item("Hard")
	difficulty_combo.add_item("Expert")
	difficulty_combo.selected = 1  # Default: Normal
	status_label.text = "Select an audio file to begin."
	progress_bar.visible = false


func _on_browse_pressed() -> void:
	# For Phase 1, use a file dialog to pick an audio file
	# Godot 4 doesn't have a built-in file picker for this context,
	# so we'll create one as a Control node.
	var dialog := FileDialog.new()
	dialog.title = "Select Audio File"
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.filters = PackedStringArray([
		"*.mp3;MP3 Audio",
		"*.ogg;OGG Vorbis",
		"*.wav;WAV Audio",
		"*.flac;FLAC Audio",
	])
	add_child(dialog)

	dialog.file_selected.connect(_on_file_selected)
	dialog.popup_centered(Vector2i(600, 400))


func _on_file_selected(path: String) -> void:
	selected_file = path
	song_file_label.text = path
	status_label.text = "File selected: %s" % path.get_file()
	analyze_button.disabled = false


func _on_analyze_pressed() -> void:
	if selected_file == "":
		status_label.text = "Please select a file first."
		return

	# Phase 1: Auto-detect beats (simplified)
	# For now, we'll generate a default beatmap with placeholder notes.
	# The full beat detector (spectral flux) comes in Phase 2.
	analyze_button.disabled = true
	progress_bar.visible = true
	progress_bar.value = 0.0
	status_label.text = "Analyzing audio..."

	# Simulate analysis progress (replace with actual detection in Phase 2)
	var timer := Timer.new()
	timer.wait_time = 0.1
	timer.one_shot = true
	add_child(timer)

	var steps: int = 10
	for i in range(steps):
		var step = i
		await get_tree().create_timer(0.1).timeout
		progress_bar.value = float(step + 1) / float(steps) * 100.0
		await timer.timeout

	status_label.text = "Analysis complete! BPM: %.1f (default)" % detected_bpm
	bpm_label.text = "Estimated BPM: %.1f" % detected_bpm
	analyze_button.disabled = false
	progress_bar.visible = false

	# Save placeholder beatmap
	_save_placeholder_beatmap()


func _save_placeholder_beatmap() -> void:
	"""Save a placeholder beatmap with evenly-spaced notes."""
	var beatmap := Beatmap.new()
	beatmap.song_file_path = selected_file
	beatmap.song_title = selected_file.get_file().get_basename()
	beatmap.artist = "Unknown Artist"
	beatmap.bpm = detected_bpm
	beatmap.difficulty = difficulty_combo.selected
	beatmap.scroll_speed = Beatmap.get_scroll_speed(beatmap.difficulty)
	beatmap.total_duration = 60.0  # Placeholder
	beatmap.generated_at = Time.get_datetime_string_from_system()

	# Generate evenly-spaced notes for testing
	var beat_interval: float = 60.0 / beatmap.bpm
	for t in range(beat_interval, beatmap.total_duration, beat_interval):
		var note_type: String = "left" if randi() % 2 == 0 else "right"
		beatmap.add_note(t, note_type)

	beatmap.sort_notes()

	# Save to user://savegame/beatmaps/
	var save_dir: String = "user://savegame/beatmaps/"
	DirAccess.make_dir_absolute(save_dir)
	var save_path: String = save_dir + beatmap.song_title + ".json"
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file != null:
		file.store_string(beatmap.to_json())
		file.close()
		status_label.text = "Beatmap saved to: %s" % save_path

	# Clean up timer
	for child in get_children():
		if child is Timer:
			child.queue_free()


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
