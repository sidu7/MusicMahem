# Task 2 — Note Base Class

## Summary
Implement `note_base.gd` — a reusable base class for rhythm notes that handles positioning, movement, and hit/miss evaluation.

## Description
Notes are the core gameplay element. Each note scrolls from right to left at a configurable speed and evaluates whether the player pressed the correct key when the note reaches the hit zone.

## Acceptance Criteria
- [ ] `note_base.gd` extends `Node2D` with a child `CollisionShape2D`.
- [ ] Notes start off-screen to the right and move leftward at a set speed.
- [ ] A `hit_zone_position` property defines where the drum is (in pixels).
- [ ] `hit(side: String)` method registers a hit; sets `is_hit` flag.
- [ ] `miss()` method registers a miss when the note passes the hit zone.
- [ ] Emits `hit_emitted()` and `miss_emitted()` signals.
- [ ] Notes `queue_free()` after being hit or missed.
- [ ] Note speed is configurable via `note_speed: float` (pixels/second).
- [ ] Hit window: note is evaluable when within `hit_window_range` of the hit zone.

## Implementation Notes
- Hit window range: e.g., 80.0 pixels, adjustable for tuning.
- Use `_process(delta)` for position updates.
- Evaluate in `_process`: if x < hit_zone_position - hit_window_range and not yet evaluated → `miss()`.
- Key mapping is handled by `input_manager.gd`; `note_base.gd` only provides `hit()`.
- Store `is_hit` and `is_missed` booleans to prevent double-evaluation.

## Dependencies
- Task 1 (Project Structure)
