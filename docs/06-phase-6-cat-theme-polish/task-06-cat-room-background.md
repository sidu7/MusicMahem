# Task 6 — Cat Room Background

## Summary
Add a cat-themed room background behind the gameplay — a room with cat posters, shelves, and cozy details.

## Description
The dark plain background is replaced with a cat room scene: a wall with cat posters, a shelf with a small drum, a window with moonlight, and a cat bed in the corner. The background sets the mood without distracting from gameplay.

## Acceptance Criteria
- [ ] Background fills the entire gameplay viewport.
- [ ] Contains at least 3 visual elements: cat poster(s), shelf, and window or cat bed.
- [ ] Background is static (no animation) to avoid distracting from notes.
- [ ] Color palette is warm and cozy (soft purples, oranges, warm grays).
- [ ] Background is dimmed enough that scrolling notes remain clearly visible.
- [ ] Background does not overlap or obscure the drum, HUD, or hit zone.
- [ ] Works at the target resolution (1920×1080) and scales for smaller windows.

## Implementation Notes
- Background as a `ColorRect` with a custom `_draw()` that paints the room elements.
- Or use a `TextureRect` with a placeholder background image (can be drawn in Phase 6 art pass).
- Layer order:
  ```
  Gameplay
  ├── Background (ColorRect or TextureRect)
  ├── NoteContainer
  ├── Drum
  ├── Effects
  ├── CanvasLayer (HUD, Judgment)
  ```
- If drawing procedurally:
  - Wall: dark purple rectangle.
  - Floor: darker brown rectangle at the bottom.
  - Window: bright rectangle in the upper-left with moonlight glow.
  - Shelf: horizontal line with small drum and cat figurine on it.
- Consider using a parallax effect (background moves slightly with camera) in future polish.

## Dependencies
- Phase 1: Task 8 (Gameplay Scene)
