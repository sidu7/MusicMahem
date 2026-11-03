# Task 4 — Hit Effect (Expanding Circle)

## Summary
Implement `hit_effect.gd` — a visual expanding circle effect that appears at the hit zone on a successful note hit.

## Description
When a note is hit, a ring/circle expands outward from the hit point and fades away. This provides a satisfying visual "ripple" effect that reinforces the timing of the hit.

## Acceptance Criteria
- [ ] `hit_effect.gd` is a `Node2D` scene that can be instantiated at the hit zone position.
- [ ] On instantiation, a circle appears and expands outward (scale 0 → 2.0).
- [ ] Circle fades out (opacity 1.0 → 0.0) over ~0.4s as it expands.
- [ ] LEFT hits produce a red expanding circle; RIGHT hits produce blue.
- [ ] Effect auto-destroys (`queue_free()`) after animation completes.
- [ ] Triggered when `note.hit()` is called (connect via signal or direct call).

## Implementation Notes
- Use a `ColorRect` or `Sprite2D` as the expanding circle body.
- Use `Tween` for simultaneous scale + opacity animation.
- Create as a `PackedScene` for efficient instantiation.
- Position at the hit zone center (drum position).
- Circle radius at full expansion: ~60 pixels.
- Can be a child of the `NoteContainer` or a dedicated `Effects` node.

## Dependencies
- Task 1 (Project Structure — from Phase 1)
- Task 1 (Left/Right Note Types — Phase 2)
