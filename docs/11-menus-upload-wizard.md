# 11 — Upload Wizard

## Purpose
Guides the user through uploading a music file, analyzing it for beats, and generating an initial beatmap.

## File Paths
- Script: `scripts/menus/upload_wizard.gd`
- Scene: `scenes/upload_wizard.tscn`

## Layout

```
Control (upload_wizard.gd)
│
├── ColorRect (background)
│
└── CenterContainer
    └── VBoxContainer (width: 500)
        ├── TitleLabel ("Upload a Song")
        ├── Separator
        │
        ├── HBoxContainer
        │   ├── SongFileLabel ("No file selected")
        │   └── BrowseButton ("Browse...")
        │
        ├── HBoxContainer
        │   ├── Label ("Difficulty:")
        │   └── OptionButton (Easy / Normal / Hard / Expert)
        │
        ├── HBoxContainer
        │   ├── Label ("BPM:")
        │   └── SpinBox (auto-filled, editable)
        │
        ├── HBoxContainer
        │   ├── Label ("Title:")
        │   └── LineEdit (auto-filled from filename, editable)
        │
        ├── HBoxContainer
        │   ├── Label ("Artist:")
        │   └── LineEdit (default: "Unknown", editable)
        │
        ├── AnalyzeButton ("Analyze & Generate")
        ├── ProgressBar (hidden by default)
        ├── StatusLabel ("")
        │
        ├── Separator
        ├── BackButton ("← Back")
        └── EditorButton (hidden until analysis complete) ("Open Editor →")
```

## State Machine

```
IDLE
  │
  ├─► [User selects file] ──► FILE_SELECTED
  │                              │
  │                              ├─► [User clicks Analyze] ──► ANALYZING
  │                              │                              │
  │                              │                              ├─► DONE
  │                              │                              │       │
  │                              │                              │       └─► [Click Open Editor] ──► EDITOR_OPENED
  │                              │                              │
  │                              │                              └─► ERROR
  │                              │                                      │
  │                              │                                      └─► [Retry] ──► IDLE
  │
  └─► [Click Back] ──► (go to song browser)
```

## Core Logic

```gdscript
enum State { IDLE, FILE_SELECTED, ANALYZING, DONE, ERROR }

var state: State = State.IDLE
var selected_file: String = ""
var detected_bpm: float = 0.0
var detected_beats: Array[float] = []
var current_beatmap: Beatmap = null

func _ready() -> void:
    state = State.IDLE
    _update_ui()

func _on_browse_button_pressed() -> void:
    # Open file picker dialog
    var dialog = FileDialog.new()
    dialog.title = "Select Music File"
    dialog.access = FileDialog.ACCESS_FILESYSTEM
    dialog.filters = PackedStringArray(["*.mp3;MP3 Audio", "*.ogg;Ogg Vorbis", "*.wav;WAV Audio", "*.flac;FLAC Audio"])
    dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
    get_tree().root.add_child(dialog)

    dialog.file_selected.connect(_on_file_selected)
    dialog.canceled.connect(func(): dialog.queue_free())

func _on_file_selected(path: String) -> void:
    selected_file = path
    song_file_label.text = path.get_file()  # Show just the filename
    state = State.FILE_SELECTED

    # Extract title from filename (remove extension)
    var title = path.get_file().get_basename()
    # Replace underscores, hyphens with spaces
    title = title.replace("_", " ").replace("-", " ")
    # Capitalize
    title = title.capitalize()
    title_input.text = title

    # Clear previous analysis
    bpm_input.value = 0.0
    status_label.text = ""

    _update_ui()

func _on_analyze_button_pressed() -> void:
    if selected_file == "":
        status_label.text = "Please select a music file first."
        return

    state = State.ANALYZING
    _update_ui()

    # Start background beat detection
    var detector = BeatDetector.new()
    detector.start_background_analysis(selected_file, Callable(self, "_on_analysis_complete"))

func _on_analysis_complete(result: Dictionary) -> void:
    if result.has("error"):
        state = State.ERROR
        status_label.text = "Error: " + result["error"]
        _update_ui()
        return

    detected_bpm = result.bpm
    detected_beats = result.beat_times
    bpm_input.value = detected_bpm

    # Generate the beatmap
    var difficulty = difficulty_option.selected
    current_beatmap = BeatmapGenerator.new().generate(
        detected_beats,
        detected_bpm,
        Beatmap.Difficulty.values()[difficulty],
        result.duration,
        title_input.text,
        artist_input.text,
        selected_file
    )

    state = State.DONE
    status_label.text = "Analysis complete! %d beats detected." % detected_beats.size()
    _update_ui()

func _on_editor_button_pressed() -> void:
    if current_beatmap == null:
        return

    var editor_scene = preload("res://scenes/beatmap_editor.tscn")
    var editor = editor_scene.instantiate()
    editor.set_beatmap(current_beatmap)
    get_tree().root.add_child(editor)

func _on_back_button_pressed() -> void:
    get_tree().change_scene_to_file("res://scenes/song_browser.tscn")

func _update_ui() -> void:
    match state:
        State.IDLE:
            analyze_button.disabled = true
            editor_button.visible = false
            progress_bar.visible = false
        State.FILE_SELECTED:
            analyze_button.disabled = false
            editor_button.visible = false
            progress_bar.visible = false
        State.ANALYZING:
            analyze_button.disabled = true
            editor_button.visible = false
            progress_bar.visible = true
            progress_bar.value = 0.0
        State.DONE:
            analyze_button.disabled = true
            editor_button.visible = true
            progress_bar.visible = false
        State.ERROR:
            analyze_button.disabled = false
            editor_button.visible = false
            progress_bar.visible = false
```

## File Copy on Save

When the user saves the beatmap from the editor, the music file should be copied to the game's save directory:

```gdscript
func copy_music_to_save(beatmap: Beatmap) -> void:
    var save_dir = "user://music/"
    DirAccess.make_dir_absolute(save_dir)

    var src = FileAccess.open(beatmap.song_file_path, FileAccess.READ)
    var dst_path = save_dir + beatmap.song_title + ".ogg"
    DirAccess.make_dir_absolute(save_dir)

    # Transcode to OGG if needed (future)
    var file = FileAccess.open(dst_path, FileAccess.WRITE)
    if src:
        file.store_buffer(src.get_buffer(src.get_length()))
        src.close()
    file.close()

    beatmap.song_file_path = dst_path
```

## Error Handling

| Error | Cause | Recovery |
|-------|-------|----------|
| File not found | Corrupted or moved file | Show error, let user re-select |
| Unsupported format | Not a valid audio file | Show error, let user re-select |
| Empty audio | Silenced or zero-length file | Show error, let user re-select |
| Beat detection fails | Corrupted file, unusual format | Show error, allow manual editor |
