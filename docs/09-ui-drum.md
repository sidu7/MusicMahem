# 09 — Drum Visual & Hit Feedback

## 09a — Drum (`drum.gd`)

### Purpose
The central drum visual that the player hits. It has two halves — **LEFT** (left, red) and **RIGHT** (right, blue).

### File Paths
- Script: `scripts/gameplay/drum.gd`
- Scene: `scenes/drum.tscn`

### Layout

```
Node2D (drum.gd)
│
├── LeftHalf (Area2D / ColorRect — red, left half)
│   └── CollisionShape2D
│
├── RightHalf (Area2D / ColorRect — blue, right half)
│   └── CollisionShape2D
│
└── DrumBody (Node2D — center decoration)
    └── [Placeholder: circle with text "🥁" or simple face]
```

### Appearance (Placeholder)
- **Overall shape**: A large circle (radius ~60px) centered at the hit zone.
- **Left half (LEFT)**: Filled red (`#FF3B3B`).
- **Right half (RIGHT)**: Filled blue (`#3B8BFF`).
- **Center line**: Thin white line dividing the two halves.
- **Outline**: Dark stroke for contrast.

```gdscript
func _ready() -> void:
    # Initialize hit zone position
    hit_zone_x = position.x
```

### Hit Animation

```gdscript
func hit(note_type: NoteBase.NoteType) -> void:
    var is_left = (note_type == NoteBase.NoteType.LEFT)
    var target = get_node("LeftHalf") if is_left else get_node("RightHalf")

    # Squash animation — scale horizontally compressed, vertically expanded
    var tween = create_tween()
    tween.tween_property(target, "scale", Vector2(1.3, 0.7), 0.04)
    tween.tween_property(target, "modulate:a", 1.0, 0.04)
    tween.tween_property(target, "scale", Vector2(1.0, 1.0), 0.12)
    tween.tween_property(target, "modulate:a", 0.7, 0.12)

    # Flash the entire drum
    var flash_tween = create_tween()
    flash_tween.tween_property(self, "modulate:a", 1.0, 0.05)
    flash_tween.tween_property(self, "modulate:a", 0.0, 0.1)

    # Emit signal for audio SFX (future)
    emit_signal("note_hit", note_type)
```

### Idle Animation

```gdscript
func _process(delta: float) -> void:
    # Subtle breathing effect
    var breath = sin(get_tree().time * 2.0) * 0.02
    scale = Vector2(1.0 + breath, 1.0 + breath)
```

### Cat Theme (Phase 6)
Replace placeholder with:
- Cat face on the drum body (ears, eyes, whiskers, nose).
- Red and blue halves become the cat's cheeks or collar.
- Hit animation triggers a "meow" expression (mouth opens).
- Idle animation includes occasional ear twitch or tail wag.

---

## 09b — Hit Effect (Drum Context)

See **docs/08-ui-hud.md** for the generic hit effect system. The drum context adds:

### Drum-Specific Feedback
When a note hits the drum:
1. **Drum squash** (above).
2. **Hit effect** spawns at the note's position (which is at the drum).
3. **SFX plays** (future — left hit sound for LEFT, right hit sound for RIGHT).
4. **Combo label** pulses.
5. **Judgment** appears centered.

All these happen simultaneously within ~100ms of the actual hit. The tight coupling between visual, audio, and UI feedback is critical for the rhythm game feel.

---

## 09c — Drum Color Palette (Placeholder → Final)

| Element | Placeholder | Final (Cat Theme) |
|---------|------------|-------------------|
| LEFT half | `#FF3B3B` (red) | Warm orange-red with cat ear shape |
| RIGHT half | `#3B8BFF` (blue) | Soft blue with paw pad pattern |
| Center line | White, 3px | Gold outline |
| Drum body | Gray circle | Cat face with pink nose |
| Hit flash | White | Golden sparkle |
| Idle | Breathing scale | Ear twitch, blink |
