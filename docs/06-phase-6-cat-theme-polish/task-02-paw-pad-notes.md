# Task 2 — Paw Pad Note Art

## Summary
Replace the plain colored note circles with paw pad print visuals for LEFT and RIGHT notes.

## Description
Notes are re-skinned from simple red/blue circles to cute paw pad prints. The main pad is colored (red for LEFT, blue for RIGHT) with smaller toe pads above it, creating a recognizable paw shape.

## Acceptance Criteria
- [ ] LEFT notes display a red paw pad print (main pad + 3 toe pads).
- [ ] RIGHT notes display a blue paw pad print (main pad + 3 toe pads).
- [ ] Paw prints are rotated to match the note's scrolling direction.
- [ ] Visual size is approximately the same as the Phase 1 circle for consistency.
- [ ] Paw prints are drawn using simple shapes (no external sprites required).
- [ ] Notes still scroll at the same speed and follow the same movement logic.

## Implementation Notes
- Draw paw pad using a combination of `ColorRect` circles:
  - 1 large circle (main pad) at the bottom.
  - 3 smaller circles (toe pads) arranged in an arc above.
- Use `CircleShape2D` + `CollisionShape2D` for hitbox, `ColorRect` children for visuals.
- Left paw: rotate -90° (facing left). Right paw: rotate 90° (facing right).
- Alternatively, draw via `_draw()` override with `draw_circle()` calls.
- Keep the color distinction clear: red paw vs blue paw.
- If sprite art is available later, swap to `Sprite2D` with the same layout.

## Dependencies
- Phase 2: Task 1 (Left/Right Note Types)
