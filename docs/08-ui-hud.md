# 08 — HUD & Judgment UI

## 08a — HUD (`hud.gd`)

### Purpose
Displays real-time gameplay information: score, combo, accuracy.

### File Paths
- Script: `scripts/ui/hud.gd`
- Scene: `scenes/hud.tscn`

### Layout
Placed in a `CanvasLayer` so it renders above gameplay. Positioned in the top-right corner.

```
CanvasLayer
└── VBoxContainer (anchored top-right, margin: 20px)
    ├── ScoreLabel        # "000000" — large, right-aligned
    ├── ComboLabel        # "10 COMBO" — slightly smaller
    └── AccuracyLabel     # "98.5%" — smallest, shown below combo
```

### Score Display
Score is right-aligned and padded with leading zeros for a clean look.

```gdscript
func update_score(new_score: int) -> void:
    score_label.text = "%06d" % new_score
    score_label.modulate = Color.WHITE
    # Brief flash on score increase
    var tween = create_tween()
    tween.tween_property(score_label, "modulate:a", 0.5, 0.03)
    tween.tween_property(score_label, "modulate:a", 1.0, 0.07)
```

### Combo Display
Combo label is updated by the `ScoringSystem` signals. See docs/06 for pulse/shake animation.

### Accuracy Display
Accuracy is updated at song end (rank screen). During gameplay, it shows the current running accuracy.

```gdscript
func update_accuracy() -> void:
    var acc = get_node("../../ScoringSystem").get_accuracy()
    accuracy_label.text = "%.1f%%" % acc
```

---

## 08b — Judgment Display (`judgment.gd`)

### Purpose
Shows large judgment text ("Perfect!", "Good!", etc.) centered on screen when the player hits a note.

### File Paths
- Script: `scripts/ui/judgment.gd`
- Scene: `scenes/judgment.tscn`

### Layout
```
CanvasLayer
└── CenterContainer
    └── VBoxContainer
        ├── JudgmentText (large, bold label)
        └── JudgmentSubtext (smaller, e.g. "+300")
```

### Judgment Text Colors (Placeholder)

| Judgment | Text Color |
|----------|-----------|
| Perfect | `#FFD700` (gold) |
| Good | `#90EE90` (light green) |
| Ok | `#87CEEB` (light blue) |
| Poor | `#FFA07A` (light salmon) |
| Miss | `#FF6B6B` (red) |

### Display Logic

```gdscript
func show_judgment(text: String) -> void:
    judgment_text.text = text
    judgment_text.modulate = get_judgment_color(text)
    judgment_subtext.visible = false  # Hide score subtext for now

    # Animate in
    judgment_text.scale = Vector2(0.5, 0.5)
    judgment_text.modulate.a = 0.0

    var tween = create_tween()
    tween.tween_property(judgment_text, "scale", Vector2(1.2, 1.2), 0.05)
    tween.tween_property(judgment_text, "modulate:a", 1.0, 0.05)
    tween.tween_property(judgment_text, "scale", Vector2(1, 1), 0.1)

    # Fade out after a delay
    var delay = 0.15 if text == "Miss" else 0.3
    await tween.finished
    await get_tree().create_timer(delay).timeout
    fade_out()

func fade_out() -> void:
    var tween = create_tween()
    tween.tween_property(judgment_text, "modulate:a", 0.0, 0.15)
    await tween.finished
    judgment_text.visible = false

func get_judgment_color(text: String) -> Color:
    match text:
        "Perfect": return Color("#FFD700")
        "Good": return Color("#90EE90")
        "Ok": return Color("#87CEEB")
        "Poor": return Color("#FFA07A")
        "Miss": return Color("#FF6B6B")
        _: return Color.WHITE
```

### Cooldown
Judgments should not overlap. If a new judgment is called while one is animating, queue it or skip it.

```gdscript
var is_animating: bool = false

func show_judgment(text: String) -> void:
    if is_animating:
        queued_judgment = text
        return
    is_animating = true
    # ... animation code
    await tween.finished
    await get_tree().create_timer(delay).timeout
    fade_out()
    await tween.finished
    is_animating = false
    if queued_judgment != "":
        var q = queued_judgment
        queued_judgment = ""
        show_judgment(q)
```

---

## 08c — Hit Effect (`hit_effect.gd`)

### Purpose
Visual flash/spark that appears when a note is hit, at the note's position.

### File Paths
- Script: `scripts/ui/hit_effect.gd`
- Scene: `scenes/hit_effect.tscn`

### Layout
```
Node2D
└── CircleShape (ColorRect or Sprite2D)
```

### Appearance (Placeholder)
- **LEFT hit**: Red circle burst expanding outward, then fading.
- **RIGHT hit**: Blue circle burst expanding outward, then fading.

```gdscript
func spawn(note_type: NoteBase.NoteType, position: Vector2) -> void:
    self.position = position
    visible = true
    scale = Vector2(0.3, 0.3)
    modulate = Color.RED if note_type == NoteBase.NoteType.LEFT else Color.BLUE
    modulate.a = 1.0

    var tween = create_tween()
    tween.tween_property(self, "scale", Vector2(1.5, 1.5), 0.15)
    tween.tween_property(self, "modulate:a", 0.0, 0.2)
    await tween.finished
    visible = false

    # Queue for reuse (object pool for performance)
    queue_free()
```

### Optimization Note
For performance with many hits (Expert difficulty), implement an **object pool**:
- Pre-create 20 hit effect instances.
- On hit, find a free instance, position it, animate it, then mark it free.
- Avoids GDScript's `instantiate()` overhead on rapid key presses.

---

## 08d — Rank Screen (`rank_screen.gd`)

### Purpose
Shown at the end of a song. Displays rank, score, stats, and options.

### File Paths
- Script: `scripts/ui/rank_screen.gd`
- Scene: `scenes/rank_screen.tscn`

### Layout

```
CanvasLayer
└── ColorRect (dark overlay, 80% opacity)
    └── CenterContainer
        └── VBoxContainer (width: 400, centered)
            ├── "Song Complete!" (TitleLabel)
            ├── S / A / B / C / D (large RankSprite)
            ├── Separator
            ├── ScoreLabel ("Score: 12,450")
            ├── StatsPanel (custom Control)
            │   ├── Perfects: 45
            │   ├── Goods: 12
            │   ├── Oks: 3
            │   ├── Poors: 0
            │   └── Misses: 2
            ├── MaxComboLabel ("Max Combo: 60")
            ├── AccuracyLabel ("Accuracy: 96.8%")
            ├── Separator
            ├── SaveScoreButton
            ├── RetryButton
            └── BackToMenuButton
```

### Rank Colors

| Rank | Color |
|------|-------|
| S | `#FFD700` (gold) |
| A | `#90EE90` (green) |
| B | `#87CEEB` (blue) |
| C | `#DDA0DD` (purple) |
| D | `#FF6B6B` (red) |

```gdscript
func show_results(beatmap: Beatmap, scoring: ScoringSystem) -> void:
    rank_label.text = scoring.get_rank()
    rank_label.modulate = get_rank_color(scoring.get_rank())
    score_label.text = "Score: %d" % scoring.score
    accuracy_label.text = "Accuracy: %.1f%%" % scoring.get_accuracy()
    max_combo_label.text = "Max Combo: %d" % scoring.max_combo
    # Update stats labels...

    # Show/hide buttons based on context
    if beatmap.song_file_path:
        save_score_button.visible = true
    else:
        save_score_button.visible = false

func get_rank_color(rank: String) -> Color:
    match rank:
        "S": return Color("#FFD700")
        "A": return Color("#90EE90")
        "B": return Color("#87CEEB")
        "C": return Color("#DDA0DD")
        _: return Color("#FF6B6B")
```

### Save Score

```gdscript
func _on_save_score_pressed() -> void:
    var save = get_node("../../SaveManager")
    save.save_high_score(beatmap, scoring_system)
    get_tree().call_deferred("reload_current_scene")  # Refresh browser
```

### Retry

```gdscript
func _on_retry_pressed() -> void:
    get_node("../..").reload_song()  # Restart from top
```

### Back to Menu

```gdscript
func _on_back_to_menu_pressed() -> void:
    get_tree().change_scene_to_file("res://scenes/song_browser.tscn")
```
