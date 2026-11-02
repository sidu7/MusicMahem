# 10 — Main Menu & Song Browser

## 10a — Main Menu (`main_menu.gd`)

### Purpose
The first scene the player sees. Provides navigation to all game modes.

### File Paths
- Script: `scripts/menus/main_menu.gd`
- Scene: `scenes/main_menu.tscn`

### Layout

```
Control (main_menu.gd)
│
├── ColorRect (background — dark, 100% screen)
│
└── CenterContainer
    └── VBoxContainer (width: 300)
        ├── TitleLabel ("MusicMahem") — large, bold
        ├── Separator
        ├── PlayButton ("Play")
        ├── UploadButton ("Upload Song")
        ├── SettingsButton ("Settings")
        └── QuitButton ("Quit")
```

### Appearance (Placeholder)
- Background: Solid dark color (`#1A1A2E`).
- Title: Large text, white with slight glow (shadow).
- Buttons: Rounded rectangles, light gray (`#E0E0E0`), dark text.
- Hover effect: Button background brightens.
- Press effect: Button shrinks slightly.

```gdscript
func _ready() -> void:
    # Focus the Play button on start
    get_node("CenterContainer/VBoxContainer/PlayButton").grab_focus()

func _on_play_pressed() -> void:
    get_tree().change_scene_to_file("res://scenes/song_browser.tscn")

func _on_upload_pressed() -> void:
    get_tree().change_scene_to_file("res://scenes/upload_wizard.tscn")

func _on_settings_pressed() -> void:
    get_tree().change_scene_to_file("res://scenes/settings.tscn")

func _on_quit_pressed() -> void:
    get_tree().quit()
```

### Title Animation (Future)
The title could have a subtle animated color shift or pulse. For Phase 1, static text is fine.

---

## 10b — Song Browser (`song_browser.gd`)

### Purpose
Lists all available songs (beatmaps). The player selects a song to play.

### File Paths
- Script: `scripts/menus/song_browser.gd`
- Scene: `scenes/song_browser.tscn`

### Layout

```
Control (song_browser.gd)
│
├── ColorRect (background)
│
└── VBoxContainer (margins: 20)
    ├── HBoxContainer
    │   ├── TitleLabel ("Select a Song") — large
    │   └── UploadButton ("+ Upload")
    ├── HBoxContainer (spacer)
    │   ├── BackButton ("← Back")
    │   └── RefreshButton (icon)
    ├── ScrollContainer
    │   └── SongList (ItemList or GridContainer)
    └── HBoxContainer (bottom)
        └── StatusLabel ("X songs loaded")
```

### Song Entry Format
Each song in the list displays:
```
🎵 Song Title
   Artist — 120 BPM — Normal — Best: 15,420
```

### Loading Songs

```gdscript
var songs: Array[Dictionary] = []

func _ready() -> void:
    load_song_list()

func load_song_list() -> void:
    songs.clear()
    song_list.clear()

    var beatmap_dir = "user://savegame/beatmaps/"
    if not DirAccess.dir_exists_absolute(beatmap_dir):
        DirAccess.make_dir_absolute(beatmap_dir)
        return

    var dir = DirAccess.open(beatmap_dir)
    if dir:
        dir.list_dir_begin()
        var file_name = dir.get_next()
        while file_name != "":
            if file_name.ends_with(".json"):
                var beatmap_path = beatmap_dir + file_name
                var beatmap = load_beatmap(beatmap_path)
                if beatmap:
                    songs.append(beatmap)
                    song_list.add_item(_format_song_entry(beatmap))
            file_name = dir.get_next()

    status_label.text = "%d songs loaded" % songs.size()

func load_beatmap(path: String) -> Beatmap:
    var file = FileAccess.open(path, FileAccess.READ)
    if not file:
        return null
    var json_str = file.get_as_text()
    var beatmap = Beatmap.new()
    beatmap.from_json(json_str)
    return beatmap

func _format_song_entry(beatmap: Beatmap) -> String:
    var diff_text = ["Easy", "Normal", "Hard", "Expert"][beatmap.difficulty]
    var best_score = get_best_score(beatmap.song_file_path)
    return "🎵 %s\n   %s — %d BPM — %s — Best: %s" % [
        beatmap.song_title,
        beatmap.artist,
        beatmap.bpm,
        diff_text,
        str(best_score),
    ]
```

### Playing a Song

```gdscript
func _on_song_list_item_selected(index: int) -> void:
    var beatmap = songs[index]
    # Start gameplay with this beatmap
    var gameplay_scene = preload("res://scenes/gameplay.tscn")
    var gameplay = gameplay_scene.instantiate()
    gameplay.set_beatmap(beatmap)
    get_tree().root.add_child(gameplay)
    # Or use change_scene_to_file if you pass beatmap data via a global
```

### High Score Lookup

```gdscript
func get_best_score(song_path: String) -> int:
    var save = get_node("../../SaveManager") if has_node("../../SaveManager") else null
    if save:
        return save.get_high_score(song_path)
    return 0
```

---

## 10c — Navigation Flow

```
Main Menu
   │
   ├─► [Play] ──► Song Browser ──► [Select Song] ──► Gameplay
   │                                                        │
   │                                        ──► Rank Screen
   │                                                        │
   │                                        ──► Save Score
   │                                                        │
   │                                        ──► Back to Browser
   │
   ├─► [Upload Song] ──► Upload Wizard ──► [Analyze] ──► Editor
   │                                                          │
   │                                                  ──► Save to Browser
   │
   ├─► [Settings] ──► Settings
   │
   └─► [Quit] ──► Exit game
```

### Scene Transition Notes
- For Phase 1, use `get_tree().change_scene_to_file()` for full scene replacements (Main Menu ↔ Browser).
- For gameplay → rank screen, use a `CanvasLayer` overlay rather than a full scene change (saves loading time).
- For gameplay → back to browser, call `get_tree().change_scene_to_file()` to clean up all state.
