# Task 2 — Side-Aware Input Manager

## Summary
Update `input_manager.gd` to route LEFT key presses to left notes and RIGHT key presses to right notes, enforcing side-specific hit matching.

## Description
In Phase 1, any key hit any note regardless of side. Phase 2 introduces side awareness: D key only hits LEFT notes and K key only hits RIGHT notes. Pressing the wrong side key against a note is ignored.

## Acceptance Criteria
- [ ] D key (LEFT) only hits unhit notes with `side == "left"`.
- [ ] K key (RIGHT) only hits unhit notes with `side == "right"`.
- [ ] Pressing wrong side key against a note is ignored (no penalty).
- [ ] `left_pressed()` signal routes to closest left note in hit window.
- [ ] `right_pressed()` signal routes to closest right note in hit window.
- [ ] Still finds the closest note within the hit window for each side.
- [ ] If multiple notes of the correct side are in the window, hit the earliest one.

## Implementation Notes
- Query `gameplay.gd` for active notes, filter by `side` property.
- Find closest note to hit zone among filtered notes.
- Call `hit(side)` with the correct side string.
- Phase 1 had no side check; this adds a simple `if note.side == side_to_check` guard.
- No changes to signal emission — still emits `left_pressed()` / `right_pressed()`.

## Dependencies
- Phase 1: Task 4 (Input Manager)
- Phase 2: Task 1 (Left/Right Note Types)
