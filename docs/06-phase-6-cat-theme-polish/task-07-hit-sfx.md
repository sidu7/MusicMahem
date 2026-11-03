# Task 7 — Hit SFX (Left/Right Hits & Chimes)

## Summary
Add sound effects for left hits, right hits, and judgment outcomes to enhance the auditory feedback during gameplay.

## Description
In addition to the music, the game plays short sound effects when notes are hit: a distinct "dong" for LEFT, a distinct "don" for RIGHT, a chime for Perfect, and a dull thud for Miss. These SFX layer over the music for satisfying feedback.

## Acceptance Criteria
- [ ] LEFT hit plays a "dong" SFX (bell-like, lower pitch).
- [ ] RIGHT hit plays a "don" SFX (bell-like, higher pitch).
- [ ] Perfect judgment plays a bright chime overlay.
- [ ] Good judgment plays a softer chime overlay.
- [ ] Miss plays a dull thud or "whoosh" sound.
- [ ] SFX volume is independent of music volume (controlled by SFX slider).
- [ ] SFX are short (<0.3s each) and don't overlap awkwardly.
- [ ] All SFX files are OGG or WAV format, stored in `assets/sfx/`.

## Implementation Notes
- Use `AudioStreamPlayer` nodes (one for each SFX type) for overlapping playback:
  ```gdscript
  var sfx_left := AudioStreamPlayer.new()
  sfx_left.stream = preload("res://assets/sfx/hit_left.ogg")
  add_child(sfx_left)
  sfx_left.play()
  ```
- Pitch variation: slightly randomize playback pitch (+/- 5%) for natural feel.
- SFX hierarchy in gameplay scene:
  ```
  Gameplay
  └── SFXPlayer
      ├── SFXLeft (AudioStreamPlayer)
      ├── SFXRight (AudioStreamPlayer)
      ├── SFXPerfect (AudioStreamPlayer)
      ├── SFXGood (AudioStreamPlayer)
      └── SFXMiss (AudioStreamPlayer)
  ```
- Volume control: connect to `SaveManager` settings for SFX volume.
- Source SFX: free sounds from OpenGameArt.org or similar, or generate with Godot's audio tools.

## Dependencies
- Phase 5: Task 4 (Save Manager)
