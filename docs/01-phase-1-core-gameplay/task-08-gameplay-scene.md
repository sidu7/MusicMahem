# Task 8 — Gameplay Scene

## Summary
Create `gameplay.tscn` — the main gameplay scene containing the note container, hit zone, drum visual, HUD, and judgment overlay.

## Description
This is the primary scene the player sees during a song. It composes all Phase 1 systems into a single playable scene.

## Acceptance Criteria
- [ ] Scene root is a `Node2D` with `gameplay.gd` attached.
- [ ] Contains a `NoteContainer` (`Node2D`) for spawned notes.
- [ ] Contains a `CanvasLayer` with `hud.gd`.
- [ ] Contains a `CanvasLayer` with `judgment.gd`.
- [ ] Contains a visible hit zone marker (vertical line/glowing bar).
- [ ] Contains `drum.tscn` instanced at the hit zone position.
- [ ] Notes spawn from the right and scroll left toward the drum.
- [ ] Scene loads and runs without errors.

## Implementation Notes
Scene hierarchy:
```
Gameplay (Node2D, gameplay.gd)
├── NoteContainer (Node2D)
├── HitZoneMarker (Marker2D)
├── Drum (from drum.tscn)
└── CanvasLayer
    ├── HUD (hud.gd)
    └── Judgment (judgment.gd)
```
- Use `Marker2D` at hit zone position as reference.
- Ensure hit zone x aligns with `note_base.gd`'s `hit_zone_position`.

## Dependencies
- Task 9 (Drum Visual — can be built in parallel)
- Tasks 2–7 (core scripts)
