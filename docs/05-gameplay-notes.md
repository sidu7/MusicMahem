# 05 — Note System (Gameplay)

## 05a — Base Note Class (`note_base.gd`)

### Purpose
Base class for all note instances. Handles positioning, hit/miss state, and movement toward the hit zone.

### File Paths
- Script: `scripts/gameplay/note_base.gd`
- Scenes: `scenes/left_note.tscn`, `scenes/right_note.tscn`

### Structure

```gdscript
class_name NoteBase extends Node2D

enum NoteType { LEFT, RIGHT }

@export var note_type: NoteType = NoteType.LEFT
var beat_time: float = 0.0
var is_hit: bool = false
var judgment: String = ""  # "Perfect", "Good", "Ok", "Poor", "Miss", ""

# Runtime values (set at scene start)
var hit_zone_x: float = 0.0
var scroll_speed: float = 200.0  # pixels per second
var song_time: float = 0.0

# Visual
var note_visual: Node2D  # Reference to the colored circle child
```

### Positioning
Notes are positioned based on their `beat_time` relative to the current song time. This approach ensures frame-rate-independent accuracy:

```gdscript
func update_position(current_song_time: float) -> void:
    var time_diff = beat_time - current_song_time
    # Notes spawn to the right (positive X), move left (negative X)
    # When time_diff == 0, the note is AT the hit zone
    position.x = hit_zone_x + (time_diff * scroll_speed)

    # Fade out when approaching hit zone
    if time_diff < 0.1 and time_diff >= 0:
        modulate.a = 1.0 - (0.1 - time_diff) / 0.1 * 0.5

    # Hide if far behind
    if time_diff < -0.3:
        visible = false
```

### Hit and Miss

```gdscript
func hit() -> void:
    if is_hit:
        return
    is_hit = true
    # Visual feedback handled by the game manager
    pass

func miss() -> void:
    if is_hit:
        return
    is_hit = true
    judgment = "Miss"
    # Visual feedback for miss (note fades out past the zone)
    pass
```

### Visual Style (Placeholder)
- **LEFT note**: Red filled circle (radius: 20px).
- **RIGHT note**: Blue filled circle (radius: 20px).
- **Hit state**: Note scales up briefly then fades.
- **Miss state**: Note fades to transparent as it passes the zone.

---

## 05b — Left Note (`left_note.gd`)

### File Paths
- Script: `scripts/gameplay/left_note.gd`
- Scene: `scenes/left_note.tscn`

```gdscript
class_name LeftNote extends NoteBase

func _ready() -> void:
    note_type = NoteType.LEFT
    # Set visual color
    if has_node("NoteVisual"):
        var visual = get_node("NoteVisual")
        if visual is ColorRect:
            visual.color = Color("#FF3B3B")
```

---

## 05c — Right Note (`right_note.gd`)

### File Paths
- Script: `scripts/gameplay/right_note.gd`
- Scene: `scenes/right_note.tscn`

```gdscript
class_name RightNote extends NoteBase

func _ready() -> void:
    note_type = NoteType.RIGHT
    # Set visual color
    if has_node("NoteVisual"):
        var visual = get_node("NoteVisual")
        if visual is ColorRect:
            visual.color = Color("#3B8BFF")
```

---

## 05d — Note Management in Gameplay

### Spawning Notes
At the start of gameplay, the `Game` node creates note instances from the beatmap:

```gdscript
func spawn_notes(beatmap: Beatmap) -> void:
    for note_data in beatmap.notes:
        var note: NoteBase
        if note_data["type"] == "left":
            note = preload("res://scenes/left_note.tscn").instantiate()
        else:
            note = preload("res://scenes/right_note.tscn").instantiate()

        note.beat_time = note_data["time"]
        note.scroll_speed = beatmap.scroll_speed
        note.hit_zone_x = get_node("HitZone").position.x
        note_container.add_child(note)
        all_notes.append(note)
```

### Updating Notes Each Frame
In `gameplay.gd`:

```gdscript
func _process(delta: float) -> void:
    var current_time = audio_manager.get_time()

    for note in all_notes:
        if not note.is_hit:
            note.song_time = current_time
            note.update_position(current_time)
```

### Cleanup
After the song ends (or when the player quits), free all note instances:

```gdscript
func clear_notes() -> void:
    for note in all_notes:
        note.queue_free()
    all_notes.clear()
```

---

## 05e — Note Container Node

The `NoteContainer` in `gamemap.tscn` is a plain `Node2D` that holds all spawned notes. It has no script — its purpose is purely organizational.

```
Node2D (NoteContainer)
├── LeftNote (runtime)
├── LeftNote (runtime)
├── RightNote (runtime)
└── ...
```

---

## 05f — Hit Zone

The hit zone is a fixed X position on screen. Notes scroll toward it; when a note's `position.x` equals `hit_zone_x`, the player should press the corresponding key.

```gdscript
# In gameplay.gd
func _ready() -> void:
    hit_zone_x = get_node("HitZone").position.x

# All notes reference this:
# note.hit_zone_x = hit_zone_x
```

Hit zone X position is set to approximately 25% of the viewport width from the left, leaving room for notes to scroll in.
