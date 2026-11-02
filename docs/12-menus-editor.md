# 12 — Beatmap Editor

## Purpose
Allows the user to review, add, delete, and move notes in the auto-generated beatmap before saving.

## File Paths
- Script: `scripts/menus/beatmap_editor.gd`
- Scene: `scenes/beatmap_editor.tscn`

## Layout

```
Node2D (beatmap_editor.gd)
│
├── Camera2D
│
├── AudioStreamPlayer (plays the uploaded song)
│
├── NoteContainer
│   └── [NoteBase instances — spawned from beatmap.notes]
│
├── DrumVisual (drum.tscn instance)
│
├── TimelineControl (custom Control, anchored bottom)
│   ├── Playhead (vertical line)
│   ├── BeatMarkers (thin vertical lines at each beat time)
│   └── NoteMarkers (colored circles on the line at note times)
│
├── ControlBar (HBoxContainer, anchored bottom above timeline)
│   ├── PlayPauseButton
│   ├── ZoomInButton
│   ├── ZoomOutButton
│   ├── SnapToggle (button — snap to nearest beat)
│   ├── AddLeftButton
│   ├── AddRightButton
│   ├── SaveButton
│   └── BackButton
│
└── InfoBar (HBoxContainer, top-left)
    ├── SongTitleLabel
    ├── BPMLabel
    ├── DifficultyLabel
    └── NoteCountLabel ("0 / 0 notes")
```

## Timeline Control

The timeline shows a scrollable view of the song duration with beat and note markers.

### Timeline Properties
- `total_duration`: Total song length in seconds.
- `pixels_per_second`: Zoom level (default: 50 px/s, ranges from 10 to 200).
- `playhead_time`: Current playback position.
- `snap_to_beat`: Boolean — when true, placing a note snaps to the nearest detected beat.

### Timeline Rendering

```gdscript
class_name TimelineControl extends Control

@export var total_duration: float = 180.0
@export var pixels_per_second: float = 50.0

var beat_times: Array[float] = []
var note_times: Array[float] = []
var note_types: Array[String] = []

var playhead_time: float = 0.0
var snap_to_beat: bool = true

func _draw() -> void:
    # Draw beat markers
    for beat in beat_times:
        var x = beat * pixels_per_second
        draw_line(Vector2(x, 0), Vector2(x, 30), Color(0.5, 0.5, 0.5), 1)

    # Draw note markers
    for i in range(note_times.size()):
        var x = note_times[i] * pixels_per_second
        var color = Color("#FF3B3B") if note_types[i] == "left" else Color("#3B8BFF")
        draw_circle(Vector2(x, 15), 5, color)

    # Draw playhead
    var playhead_x = playhead_time * pixels_per_second
    draw_line(Vector2(playhead_x, 0), Vector2(playhead_x, 30), Color.WHITE, 2)

func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.pressed:
        if event.button_index == MOUSE_BUTTON_LEFT:
            var click_time = event.position.x / pixels_per_second
            if snap_to_beat:
                click_time = _snap_to_nearest_beat(click_time)
            _on_note_clicked(click_time)

func _snap_to_nearest_beat(time: float) -> float:
    var closest = time
    var closest_diff = INF
    for beat in beat_times:
        var diff = abs(beat - time)
        if diff < closest_diff:
            closest_diff = diff
            closest = beat
    return closest

func _on_note_clicked(time: float) -> void:
    emit_signal("note_click", time)
```

## Editor Functions

### Loading a Beatmap

```gdscript
var current_beatmap: Beatmap = null

func set_beatmap(beatmap: Beatmap) -> void:
    current_beatmap = beatmap

    # Set audio
    var audio = get_node("AudioStreamPlayer")
    # Load the song file (copy to save dir if needed)
    audio.stream = load(beatmap.song_file_path)
    audio.play()

    # Populate timeline
    var timeline = get_node("TimelineControl")
    timeline.total_duration = beatmap.total_duration
    timeline.bpm = beatmap.bpm
    # Extract beat times from beatmap notes and detected beats
    timeline.note_times = []
    timeline.note_types = []
    for note in beatmap.notes:
        timeline.note_times.append(note["time"])
        timeline.note_types.append(note["type"])
    timeline.notes = beatmap.notes

    # Spawn visual notes
    spawn_visual_notes(beatmap)

    # Update info bar
    get_node("InfoBar/SongTitleLabel").text = beatmap.song_title
    get_node("InfoBar/BPMLabel").text = "BPM: %.1f" % beatmap.bpm
    get_node("InfoBar/DifficultyLabel").text = ["Easy", "Normal", "Hard", "Expert"][beatmap.difficulty]
    get_node("InfoBar/NoteCountLabel").text = "%d notes" % beatmap.notes.size()
```

### Adding Notes

```gdscript
func _on_add_left_button_pressed() -> void:
    add_note_at_time(current_beatmap, "left")

func _on_add_right_button_pressed() -> void:
    add_note_at_time(current_beatmap, "right")

func add_note_at_time(beatmap: Beatmap, type: String) -> void:
    # Add at current playhead position
    var audio = get_node("AudioStreamPlayer")
    var current_time = audio.get_time()

    # Snap if enabled
    if get_node("ControlBar/SnapToggle").button_pressed:
        current_time = _snap_to_nearest_beat(current_time)

    beatmap.notes.append({ "time": current_time, "type": type })
    beatmap.notes.sort_custom(func(a, b): return a["time"] < b["time"])
    refresh_visual_notes()
```

### Deleting Notes

```gdscript
func _on_timeline_note_clicked(note_index: int) -> void:
    current_beatmap.notes.remove_at(note_index)
    refresh_visual_notes()
```

### Moving Notes

```gdscript
# Implemented via timeline click: user clicks a note marker, then clicks
# a new position. The note's time is updated.
func _on_timeline_note_double_clicked(note_index: int, new_time: float) -> void:
    current_beatmap.notes[note_index]["time"] = new_time
    current_beatmap.notes.sort_custom(func(a, b): return a["time"] < b["time"])
    refresh_visual_notes()
```

### Refreshing Visual Notes

```gdscript
func refresh_visual_notes() -> void:
    # Clear existing visual notes
    for note in get_node("NoteContainer").get_children():
        note.queue_free()

    # Re-spawn from updated beatmap
    spawn_visual_notes(current_beatmap)

    # Update note count
    get_node("InfoBar/NoteCountLabel").text = "%d notes" % current_beatmap.notes.size()

    # Update timeline
    get_node("TimelineControl").note_times = []
    get_node("TimelineControl").note_types = []
    for note in current_beatmap.notes:
        get_node("TimelineControl").note_times.append(note["time"])
        get_node("TimelineControl").note_types.append(note["type"])
    get_node("TimelineControl").queue_redraw()
```

### Saving the Beatmap

```gdscript
func _on_save_button_pressed() -> void:
    # Copy music file to save directory
    var save = get_node("../../SaveManager")
    var saved_path = save.save_beatmap(current_beatmap)

    if saved_path:
        # Show success message
        var dialog = AcceptDialog.new()
        dialog.title = "Saved!"
        dialog.dialog_text = "Beatmap saved:\n%s" % saved_path
        get_tree().root.add_child(dialog)
        dialog.popup_centered()
    else:
        var dialog = AcceptDialog.new()
        dialog.title = "Error"
        dialog.dialog_text = "Failed to save beatmap."
        get_tree().root.add_child(dialog)
        dialog.popup_centered()

func _on_back_button_pressed() -> void:
    # Save before leaving
    var save = get_node("../../SaveManager")
    if current_beatmap and current_beatmap.notes.size() > 0:
        save.save_beatmap(current_beatmap)
    get_tree().change_scene_to_file("res://scenes/song_browser.tscn")
```

### Regenerating Chart

```gdscript
func _on_regenerate_button_pressed() -> void:
    # Re-run beat detection with current BPM
    var detector = BeatDetector.new()
    detector.start_background_analysis(current_beatmap.song_file_path, Callable(self, "_on_regeneration_complete"))

func _on_regeneration_complete(result: Dictionary) -> void:
    if result.has("error"):
        push_error("Regeneration failed: " + result["error"])
        return

    # Regenerate chart with current difficulty
    current_beatmap.bpm = result.bpm
    current_beatmap.notes = BeatmapGenerator.new()._generate_for_difficulty(
        result.beat_times,
        current_beatmap.difficulty
    )
    refresh_visual_notes()
    get_node("AudioStreamPlayer").stream = load(current_beatmap.song_file_path)
```
