# 13 — Save System

## Purpose
Manages persistent data: high scores, beatmaps, and user settings across game sessions.

## File Paths
- Script: `scripts/data/save_manager.gd`

## File Layout

```
user://savegame/
├── scores.json          # High scores per song
├── settings.cfg         # User settings (ConfigFile format)
└── beatmaps/
    ├── SongTitle.json   # Beatmap data (JSON)
    └── ...
```

## 13a — Scores (`scores.json`)

### Format
```json
{
  "user://music/MySong.ogg": {
    "best_score": 15420,
    "best_rank": "A",
    "best_accuracy": 94.5,
    "best_combo": 45,
    "played_at": "2026-11-02T12:00:00Z"
  },
  "user://music/AnotherSong.ogg": {
    "best_score": 8200,
    "best_rank": "B",
    "best_accuracy": 82.1,
    "best_combo": 22,
    "played_at": "2026-11-02T14:30:00Z"
  }
}
```

### API

```gdscript
class_name SaveManager extends Node

const SCORES_PATH = "user://savegame/scores.json"
const BEATMAPS_DIR = "user://savegame/beatmaps/"

func _init() -> void:
    # Ensure save directory exists
    DirAccess.make_dir_absolute("user://savegame/")
    DirAccess.make_dir_absolute(BEATMAPS_DIR)

func save_high_score(beatmap: Beatmap, scoring: ScoringSystem) -> bool:
    var scores = load_scores()
    var song_path = beatmap.song_file_path
    var accuracy = scoring.get_accuracy()
    var rank = scoring.get_rank()

    # Only save if it's a new best (or no previous score exists)
    var existing = scores.get(song_path)
    if existing:
        if scoring.score >= existing.get("best_score", 0):
            scores[song_path] = {
                "best_score": scoring.score,
                "best_rank": rank,
                "best_accuracy": accuracy,
                "best_combo": scoring.max_combo,
                "played_at": Time.get_datetime_string_from_system(),
            }
        else:
            return False  # Not a new best
    else:
        scores[song_path] = {
            "best_score": scoring.score,
            "best_rank": rank,
            "best_accuracy": accuracy,
            "best_combo": scoring.max_combo,
            "played_at": Time.get_datetime_string_from_system(),
        }

    save_scores(scores)
    return True

func load_scores() -> Dictionary:
    var file = FileAccess.open(SCORES_PATH, FileAccess.READ)
    if not file:
        return {}
    var data = JSON.parse_string(file.get_as_text())
    if data is Dictionary:
        return data
    return {}

func save_scores(scores: Dictionary) -> void:
    var file = FileAccess.open(SCORES_PATH, FileAccess.WRITE)
    file.store_string(JSON.stringify(scores, "  "))

func get_high_score(song_path: String) -> int:
    var scores = load_scores()
    var entry = scores.get(song_path)
    if entry:
        return entry.get("best_score", 0)
    return 0
```

---

## 13b — Beatmaps (`beatmaps/`)

### Save Beatmap

```gdscript
func save_beatmap(beatmap: Beatmap) -> String:
    # Copy music file to save directory if not already there
    var music_dir = "user://music/"
    DirAccess.make_dir_absolute(music_dir)

    var music_filename = beatmap.song_title + ".ogg"
    var saved_music_path = music_dir + music_filename

    # Check if file already copied
    if not FileAccess.file_exists(saved_music_path):
        if FileAccess.file_exists(beatmap.song_file_path):
            # Copy the file
            var src = FileAccess.open(beatmap.song_file_path, FileAccess.READ)
            var dst = FileAccess.open(saved_music_path, FileAccess.WRITE)
            if src and dst:
                dst.store_buffer(src.get_buffer(src.get_length()))
                src.close()
            dst.close()
        else:
            push_error("Music file not found: " + beatmap.song_file_path)
            return ""

    # Update beatmap to use saved music path
    beatmap.song_file_path = saved_music_path

    # Save beatmap JSON
    var beatmap_dir = BEATMAPS_DIR
    var beatmap_path = beatmap_dir + beatmap.song_title + ".json"

    var file = FileAccess.open(beatmap_path, FileAccess.WRITE)
    file.store_string(beatmap.to_json())
    file.close()

    return beatmap_path
```

### Load Beatmap

```gdscript
func load_beatmap(title: String) -> Beatmap:
    var beatmap_path = BEATMAPS_DIR + title + ".json"
    if not FileAccess.file_exists(beatmap_path):
        return null

    var file = FileAccess.open(beatmap_path, FileAccess.READ)
    var json_str = file.get_as_text()
    file.close()

    var beatmap = Beatmap.new()
    beatmap.from_json(json_str)
    return beatmap

func delete_beatmap(title: String) -> bool:
    var beatmap_path = BEATMAPS_DIR + title + ".json"
    var music_path = "user://music/" + title + ".ogg"

    if FileAccess.file_exists(beatmap_path):
        DirAccess.remove_absolute(beatmap_path)

    if FileAccess.file_exists(music_path):
        DirAccess.remove_absolute(music_path)

    return true
```

### List All Beatmaps

```gdscript
func list_beatmaps() -> Array[Beatmap]:
    var result: Array[Beatmap] = []
    var dir = DirAccess.open(BEATMAPS_DIR)
    if not dir:
        return result

    dir.list_dir_begin()
    var file_name = dir.get_next()
    while file_name != "":
        if file_name.ends_with(".json"):
            var beatmap = load_beatmap(file_name.get_basename())
            if beatmap:
                result.append(beatmap)
        file_name = dir.get_next()

    # Sort by title
    result.sort_custom(func(a, b): return a.song_title < b.song_title)
    return result
```

---

## 13c — Settings (`settings.cfg`)

Settings are managed via Godot's `ConfigFile` class, as documented in `docs/07-gameplay-input.md`.

```gdscript
const SETTINGS_PATH = "user://savegame/settings.cfg"

func save_settings(don_key: int, ka_key: int, scroll_speed: float,
                   master_volume: float, music_volume: float, sfx_volume: float) -> void:
    var config = ConfigFile.new()
    config.set_value("controls", "don_key", don_key)
    config.set_value("controls", "ka_key", ka_key)
    config.set_value("gameplay", "scroll_speed", scroll_speed)
    config.set_value("audio", "master_volume", master_volume)
    config.set_value("audio", "music_volume", music_volume)
    config.set_value("audio", "sfx_volume", sfx_volume)
    config.save(SETTINGS_PATH)

func load_settings() -> Dictionary:
    var config = ConfigFile.new()
    var err = config.load(SETTINGS_PATH)
    if err != OK:
        return {
            "don_key": 45,       # Default: D key
            "ka_key": 38,        # Default: K key
            "scroll_speed": 1.0,
            "master_volume": 0.0,
            "music_volume": 0.0,
            "sfx_volume": 0.0,
        }

    return {
        "don_key": config.get_value("controls", "don_key", 45),
        "ka_key": config.get_value("controls", "ka_key", 38),
        "scroll_speed": config.get_value("gameplay", "scroll_speed", 1.0),
        "master_volume": config.get_value("audio", "master_volume", 0.0),
        "music_volume": config.get_value("audio", "music_volume", 0.0),
        "sfx_volume": config.get_value("audio", "sfx_volume", 0.0),
    }
```
