# Task 4 — Input Manager

## Summary
Implement `input_manager.gd` — an AutoLoad singleton that detects LEFT/RIGHT key presses, routes them to hit zones, and evaluates hits against active notes.

## Description
The input manager bridges player input and gameplay. It listens for D (LEFT) and K (RIGHT), determines which notes are in range, and delegates hit evaluation.

## Acceptance Criteria
- [ ] `input_manager.gd` registered as an AutoLoad singleton.
- [ ] Detects LEFT key (default: **D**) and RIGHT key (default: **K**).
- [ ] Emits `left_pressed()` and `right_pressed()` on key down.
- [ ] Emits `left_released()` and `right_released()` on key up.
- [ ] On key press, finds closest unhit note within hit window and calls `hit()`.
- [ ] Input ignored if no note is in range (no penalty).
- [ ] Hardcoded keybinds for Phase 1 (refined in Phase 5).

## Implementation Notes
- Use `_unhandled_input(event: InputEvent)` for detection.
- Query `gameplay.gd` for active notes via `get_active_notes()`.
- Phase 1: side determined by note's `side` property.
- Hardcode D/K for Phase 1; make configurable in Phase 5.

## Dependencies
- Task 2 (Note Base Class)
- Task 3 (Gameplay Loop)
