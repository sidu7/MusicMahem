# Task 3 — Drum Hit Animation

## Summary
Implement `drum.gd` — a script for the drum scene that animates visual feedback when a hit zone is struck.

## Description
When a LEFT or RIGHT note is hit, the corresponding half of the drum reacts visually (scale pulse, color brighten, or glow). This gives the player tactile confirmation that their hit was registered.

## Acceptance Criteria
- [ ] `drum.gd` attached to `drum.tscn` root node.
- [ ] LEFT hit triggers a scale pulse animation on the left half (red zone).
- [ ] RIGHT hit triggers a scale pulse animation on the right half (blue zone).
- [ ] Pulse animation: scale up to 1.1x and back to 1.0 over ~0.15s.
- [ ] Color brightens briefly on hit (e.g., red → lighter red for 0.2s).
- [ ] Animation is interruptible (new hits cancel previous animation mid-flight).
- [ ] Works with both left and right note types.

## Implementation Notes
- Use `Tween` for scale animation: `tween.interpolate_property(left_zone, "scale", ...)`
- Reference left/right children via `@onready var left_zone = $LeftHalf` and `@onready var right_zone = $RightHalf`.
- Emit a `drum_hit(side: String)` signal that other systems (hit effect) can listen to.
- Brighten color via modifying the `ColorRect.modulate` property.
- Reset to original color in a `_wait_and_reset()` coroutine after 0.2s.

## Dependencies
- Phase 1: Task 9 (Drum Visual)
