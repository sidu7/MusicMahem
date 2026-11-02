# 06 — Hit Detection & Scoring

## 06a — Hit Detection (`input_manager.gd`)

### Purpose
Processes player input (key presses) and determines whether a note was hit, and with what accuracy.

### File Paths
- Script: `scripts/gameplay/input_manager.gd`

### Judgment Windows

| Judgment | Window (±ms) | Score | Combo Maintained? |
|----------|-------------|-------|-------------------|
| **Perfect** | 30 | 300 | Yes |
| **Good** | 80 | 100 | Yes |
| **Ok** | 150 | 50 | Yes |
| **Poor** | 200 | 0 | No (resets combo) |
| **Miss** | >200 or no press | 0 | Resets combo |

### Input Mapping
Uses Godot's InputActions defined in `project.godot`:

```ini
[input]
left_action={
 "deadzone":0.5,
 "events":[
  Object(InputEventKey, ... "keycode":45, "pressed":true),   # D key
  Object(InputEventKey, ... "keycode":41, "pressed":true)    # Left Arrow
 ]
}
right_action={
 "deadzone":0.5,
 "events":[
  Object(InputEventKey, ... "keycode":38, "pressed":true),   # K key
  Object(InputEventKey, ... "keycode":42, "pressed":true)    # Right Arrow
 ]
}
```

### Core Logic

```gdscript
class_name InputManager extends Node

var judgment_threshold: float = 0.200  # 200ms (Poor threshold)

func _unhandled_input(event: InputEvent) -> void:
    if event.is_pressed() and not event.is_echo():
        if event.is_action_pressed("left_action"):
            process_hit(NoteBase.NoteType.LEFT)
        elif event.is_action_pressed("right_action"):
            process_hit(NoteBase.NoteType.RIGHT)

func process_hit(note_type: NoteBase.NoteType) -> void:
    var audio = get_node("../../AudioManager")
    var current_time = audio.get_time()

    var closest_note: NoteBase = null
    var closest_diff: float = INF

    # Find the closest unhit note of the correct type
    for note in get_parent().all_notes:
        if note.note_type == note_type and not note.is_hit:
            var diff = abs(note.beat_time - current_time)
            if diff < closest_diff:
                closest_diff = diff
                closest_note = note

    if closest_note and closest_diff <= judgment_threshold:
        # Determine judgment
        if closest_diff <= 0.030:
            closest_note.judgment = "Perfect"
        elif closest_diff <= 0.080:
            closest_note.judgment = "Good"
        elif closest_diff <= 0.150:
            closest_note.judgment = "Ok"
        else:
            closest_note.judgment = "Poor"

        closest_note.is_hit = true
        closest_note.hit()

        # Notify scoring system
        get_node("../../ScoringSystem").on_note_hit(closest_note.judgment)

        # Visual feedback
        get_node("../../DrumVisual").hit(note_type)
        get_node("../../HitEffect").spawn(note_type, closest_note.position)
        get_node("../../HUD").show_judgment(closest_note.judgment)
    else:
        # Miss press — no note in range
        get_node("../../ScoringSystem").on_miss_press()
        get_node("../../HUD").show_judgment("Miss")
```

### Note: `_unhandled_input` vs `_input`
- Use `_unhandled_input` for gameplay keys so UI shortcuts (e.g., Escape for pause) are not consumed by the game layer.
- UI scenes use `_input` to capture Escape, Tab, etc.

---

## 06b — Scoring System (`scoring_system.gd`)

### Purpose
Tracks score, combo, accuracy, and rank throughout gameplay.

### File Paths
- Script: `scripts/gameplay/scoring_system.gd`

### State

```gdscript
class_name ScoringSystem extends Node

var score: int = 0
var combo: int = 0
var max_combo: int = 0
var perfects: int = 0
var goods: int = 0
var oks: int = 0
var poors: int = 0
var misses: int = 0
var total_notes: int = 0
var total_hit_notes: int = 0

signal score_changed(new_score: int)
signal combo_changed(new_combo: int)
signal max_combo_changed(new_max: int)
```

### Scoring Table

```gdscript
const SCORE_TABLE: Dictionary = {
    "Perfect": 300,
    "Good": 100,
    "Ok": 50,
    "Poor": 0,
    "Miss": 0,
}

const COMBO_TABLE: Dictionary = {
    "Perfect": true,
    "Good": true,
    "Ok": true,
    "Poor": false,
    "Miss": false,
}
```

### Core Methods

```gdscript
func on_note_hit(judgment: String) -> void:
    var points = SCORE_TABLE[judgment]
    score += points
    total_hit_notes += 1

    if COMBO_TABLE[judgment]:
        combo += 1
        if combo > max_combo:
            max_combo = combo
            emit_signal("max_combo_changed", max_combo)
    else:
        combo = 0

    match judgment:
        "Perfect": perfects += 1
        "Good": goods += 1
        "Ok": oks += 1
        "Poor": poors += 1

    emit_signal("score_changed", score)
    emit_signal("combo_changed", combo)

func on_miss_press() -> void:
    combo = 0
    emit_signal("combo_changed", 0)

func on_note_missed() -> void:
    misses += 1
    combo = 0
    emit_signal("combo_changed", 0)

func get_accuracy() -> float:
    var total = perfects + goods + oks + poors + misses
    if total == 0:
        return 100.0
    var weighted = (perfects * 1.0) + (goods * 0.7) + (oks * 0.4) + (poors * 0.1)
    return (weighted / total) * 100.0

func get_rank() -> String:
    var acc = get_accuracy()
    if total_hit_notes + misses == 0:
        return "?"
    if acc >= 95.0:
        return "S"
    if acc >= 90.0:
        return "A"
    if acc >= 80.0:
        return "B"
    if acc >= 60.0:
        return "C"
    return "D"
```

### Reset for New Song

```gdscript
func reset() -> void:
    score = 0
    combo = 0
    max_combo = 0
    perfects = 0
    goods = 0
    oks = 0
    poors = 0
    misses = 0
    total_hit_notes = 0
    total_notes = 0
```

---

## 06c — Auto-Miss Detection

Notes that pass the hit zone without being hit must be marked as Misses.

```gdscript
# In gameplay.gd, within the _process loop
for note in all_notes:
    if not note.is_hit:
        note.update_position(current_time)
        # Check if note has passed the hit zone by more than the miss threshold
        if note.position.x < hit_zone_x - 50:  # 50px past zone = miss
            note.miss()
            scoring_system.on_note_missed()
            hud.show_judgment("Miss")
```

---

## 06d — Combo Display

Combo is shown in the HUD. When combo changes:
- Scale the combo label briefly (pulse animation).
- On a miss that resets combo, shake the label or flash red.

```gdscript
# In hud.gd
func update_combo(new_combo: int) -> void:
    combo_label.text = "%d COMBO" % new_combo
    combo_label.modulate = Color.WHITE

    if new_combo > 0:
        var tween = create_tween()
        tween.tween_property(combo_label, "scale", Vector2(1.2, 1.2), 0.05)
        tween.tween_property(combo_label, "scale", Vector2(1, 1), 0.1)
    else:
        combo_label.modulate = Color.RED
        var tween = create_tween()
        tween.tween_property(combo_label, "rotation", 0.3, 0.05)
        tween.tween_property(combo_label, "rotation", 0.0, 0.1)
```
