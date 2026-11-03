# Task 5 — Scoring System

## Summary
Implement `scoring_system.gd` — tracks score, combo count, max combo, and accuracy during a play session.

## Description
The scoring system maintains score, combo, and accuracy. It updates on every hit or miss and provides data for the HUD and rank screen.

## Acceptance Criteria
- [ ] Tracks `score: int`, `combo: int`, `max_combo: int`, `accuracy: float` (0.0–1.0).
- [ ] `perfect_hit()` — +300 score, no combo reset, tracks max combo.
- [ ] `good_hit()` — +100 score, no combo reset, tracks max combo.
- [ ] `miss()` — resets combo to 0, no score change.
- [ ] Accuracy = `(sum of hit values) / (300 × total notes)`.
- [ ] Signals: `score_changed(new_score: int)`, `combo_changed(new_combo: int)`, `max_combo_reached(max: int)`.
- [ ] `reset()` method to clear all stats.
- [ ] `get_results()` returns dict with score, combo, max_combo, perfects, goods, misses.

## Implementation Notes
- Score values: Perfect = 300, Good = 100, Miss = 0.
- Connect to `note_base.hit_emitted` and `note_base.miss_emitted` for auto-updates.
- HUD reads data from this system — no rendering in this class.

## Dependencies
- Task 2 (Note Base Class)
