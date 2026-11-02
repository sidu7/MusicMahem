# 04 — Beatmap System

## 04a — Beatmap Data Model (`beatmap.gd`)

### Purpose
Represents a single song's note chart as a structured data object. Can be created programmatically (auto-charting) or manually (editor) and saved/loaded as JSON.

### File Paths
- Script: `scripts/data/beatmap.gd`

### Structure

```gdscript
class_name Beatmap extends RefCounted

enum Difficulty { EASY, NORMAL, HARD, EXPERT }

var song_file_path: String = ""
var song_title: String = "Unknown"
var artist: String = "Unknown"
var bpm: float = 120.0
var difficulty: Difficulty = Difficulty.NORMAL
var scroll_speed: float = 200.0  # pixels per second
var total_duration: float = 0.0
var notes: Array[Dictionary] = []  # [{ "time": float, "type": String }]
var generated_at: String = ""      # ISO timestamp

# Note types: "left" or "right"
```

### JSON Serialization

```gdscript
func to_dict() -> Dictionary:
    return {
        "song_file_path": song_file_path,
        "song_title": song_title,
        "artist": artist,
        "bpm": bpm,
        "difficulty": difficulty,  # stored as int (0-3)
        "scroll_speed": scroll_speed,
        "total_duration": total_duration,
        "notes": notes,
        "generated_at": generated_at,
    }

func to_json() -> String:
    return JSON.stringify(to_dict(), "  ")

func from_dict(data: Dictionary) -> void:
    song_file_path = data.get("song_file_path", "")
    song_title = data.get("song_title", "Unknown")
    artist = data.get("artist", "Unknown")
    bpm = data.get("bpm", 120.0)
    difficulty = data.get("difficulty", 1) as Difficulty
    scroll_speed = data.get("scroll_speed", 200.0)
    total_duration = data.get("total_duration", 0.0)
    notes = data.get("notes", [])
    generated_at = data.get("generated_at", "")

func from_json(json_str: String) -> void:
    var data = JSON.parse_string(json_str)
    if data is Dictionary:
        from_dict(data)
    else:
        push_error("Invalid beatmap JSON")
```

### File Storage
- Beatmap saved to: `user://savegame/beatmaps/<song_title>.json`
- Music file copied to: `user://music/<song_title>.ogg`
- When the user re-uploads a song with the same name, overwrite both.

---

## 04b — Difficulty Settings

Each difficulty level defines how the auto-chart generator populates notes.

| Difficulty | BPM Range | Scroll Speed | Note Density | Note Type Pattern | Subdivisions |
|------------|-----------|-------------|-------------|-------------------|-------------|
| **Easy** (0) | Any | 150 px/s | ~25% of beats | Only LEFT or only RIGHT (alternating per measure) | None |
| **Normal** (1) | Any | 200 px/s | ~50% of beats | Alternating LEFT / RIGHT | None |
| **Hard** (2) | 80–180 | 250 px/s | ~100% of beats | Dense LEFT/RIGHT mix, consecutive same-type allowed | 8th notes on repeats |
| **Expert** (3) | Any | 350 px/s | 100% + subdivisions | Complex patterns, back-to-back LEFT/RIGHT | 8th and 16th notes |

### Difficulty-Specific Logic

**Easy:**
- Select every 4th beat (or fewer).
- Use only one note type (LEFT) for the first half, then switch to RIGHT.
- Minimum gap between notes: 0.5 seconds.

**Normal:**
- Select every 2nd beat.
- Alternate LEFT / RIGHT strictly.
- Minimum gap: 0.3 seconds.

**Hard:**
- All beats become notes.
- Alternate LEFT / RIGHT, but allow 2–3 consecutive same-type notes periodically.
- Minimum gap: 0.2 seconds.
- Include 8th-note subdivisions every 8 beats.

**Expert:**
- All beats become notes.
- Dense alternation with patterns (LEFT-LEFT-RIGHT / RIGHT-RIGHT-LEFT).
- 8th-note subdivisions on every beat.
- 16th-note bursts on every 16th beat.
- Minimum gap: 0.1 seconds.

---

## 04c — Beatmap Generator (`beatmap_generator.gd`)

### Purpose
Takes beat times from the beat detector and produces a note chart based on the selected difficulty.

### File Paths
- Script: `scripts/data/beatmap_generator.gd`

### API

```gdscript
class_name BeatmapGenerator extends RefCounted

func generate(beat_times: Array[float], bpm: float, difficulty: Beatmap.Difficulty,
              duration: float, title: String, artist: String, song_path: String) -> Beatmap:
    var beatmap = Beatmap.new()
    beatmap.song_title = title
    beatmap.artist = artist
    beatmap.bpm = bpm
    beatmap.difficulty = difficulty
    beatmap.total_duration = duration
    beatmap.song_file_path = song_path
    beatmap.generated_at = Time.get_datetime_string_from_system()

    # Set scroll speed based on difficulty
    match difficulty:
        Beatmap.Difficulty.EASY: beatmap.scroll_speed = 150.0
        Beatmap.Difficulty.NORMAL: beatmap.scroll_speed = 200.0
        Beatmap.Difficulty.HARD: beatmap.scroll_speed = 250.0
        Beatmap.Difficulty.EXPERT: beatmap.scroll_speed = 350.0

    # Generate notes
    beatmap.notes = _generate_notes_for_difficulty(beat_times, difficulty)

    return beatmap

func _generate_notes_for_difficulty(beat_times: Array[float], diff: Beatmap.Difficulty) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    match diff:
        Beatmap.Difficulty.EASY:
            result = _generate_easy(beat_times)
        Beatmap.Difficulty.NORMAL:
            result = _generate_normal(beat_times)
        Beatmap.Difficulty.HARD:
            result = _generate_hard(beat_times)
        Beatmap.Difficulty.EXPERT:
            result = _generate_expert(beat_times)
    return result
```

### Generator Helper Methods

```gdscript
func _generate_easy(beat_times: Array[float]) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    var type = "left"
    for i in range(0, beat_times.size(), 4):  # Every 4th beat
        result.append({ "time": beat_times[i], "type": type })
        if i % 8 == 4:
            type = "right"  # Switch type halfway
    return result

func _generate_normal(beat_times: Array[float]) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    var type = "left"
    for i in range(0, beat_times.size(), 2):  # Every 2nd beat
        result.append({ "time": beat_times[i], "type": type })
        type = "right" if type == "left" else "left"
    return result

func _generate_hard(beat_times: Array[float]) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    var type = "left"
    var consecutive_count = 0
    for i in range(beat_times.size()):
        result.append({ "time": beat_times[i], "type": type })
        # Allow occasional consecutive same-type notes
        if randf() < 0.15 and consecutive_count < 2:
            consecutive_count += 1
        else:
            type = "right" if type == "left" else "left"
            consecutive_count = 0
    # Add 8th-note subdivisions every 8 beats
    for i in range(0, beat_times.size(), 8):
        if i + 1 < beat_times.size():
            var mid = (beat_times[i] + beat_times[i + 1]) / 2
            result.append({ "time": mid, "type": "left" if type == "right" else "right" })
    return result

func _generate_expert(beat_times: Array[float]) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    var type = "left"
    for i in range(beat_times.size()):
        result.append({ "time": beat_times[i], "type": type })
        type = "right" if type == "left" else "left"
        # Add 8th-note subdivision
        if i + 1 < beat_times.size():
            var mid = (beat_times[i] + beat_times[i + 1]) / 2
            result.append({ "time": mid, "type": type })
            type = "right" if type == "left" else "left"
            # Occasionally add 16th-note burst every 16 beats
            if i % 16 == 0 and i + 1 < beat_times.size():
                var third = beat_times[i] + (beat_times[i + 1] - beat_times[i]) / 3.0
                var fifth = beat_times[i] + 2.0 * (beat_times[i + 1] - beat_times[i]) / 3.0
                result.append({ "time": third, "type": "left" })
                result.append({ "time": fifth, "type": "right" })
    return result
```

### Sorting Notes
After generation, sort the notes array by `time`:

```gdscript
result.sort_custom(func(a, b): return a["time"] < b["time"])
```
