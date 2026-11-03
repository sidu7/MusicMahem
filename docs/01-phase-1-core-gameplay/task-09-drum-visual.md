# Task 9 — Placeholder Drum Visual

## Summary
Create `drum.tscn` — a placeholder drum made of red and blue half circles with a glowing effect.

## Description
A simple visual representation of the Taiko drum with two hit zones: red (LEFT) on the left half and blue (RIGHT) on the right half. Uses basic shapes with glow for Phase 1.

## Acceptance Criteria
- [ ] `drum.tscn` is a `Node2D` scene with two `ColorRect` or `TextureRect` children.
- [ ] Left half is red (representing LEFT / D key zone).
- [ ] Right half is blue (representing RIGHT / K key zone).
- [ ] Drum is visually centered at the hit zone position.
- [ ] Optional: simple glow effect using a `CanvasItem` shader or outline.
- [ ] Drum can be resized and placed at any position in the gameplay scene.

## Implementation Notes
- Two half-circle `ColorRect` children: red on left, blue on right.
- Size suggestion: 120×120 pixels (60×120 each half).
- Position at hit zone x, vertically centered on screen.
- Can be enhanced with a subtle pulse animation in Phase 2.
- Placeholder: solid colors only (no cat art yet — that's Phase 6).

## Dependencies
- Task 1 (Project Structure)
