# Task 7 — Judgment Display

## Summary
Implement `judgment.gd` — a visual feedback system showing "Perfect!", "Good!", and "Miss!" text on hit/miss.

## Description
When a note is evaluated, a judgment text appears near the hit zone and fades out after ~0.5 seconds. Provides immediate visual feedback on timing quality.

## Acceptance Criteria
- [ ] Shows "Perfect!" in green for perfect hits.
- [ ] Shows "Good!" in yellow for good hits.
- [ ] Shows "Miss!" in red for misses.
- [ ] Text appears centered above the hit zone.
- [ ] Fades out (opacity animation) over ~0.5s.
- [ ] Only one judgment visible at a time.
- [ ] Triggered by signals from scoring system.

## Implementation Notes
- Use a `Label` with a `Tween` to animate opacity 1.0 → 0.0 over 0.5s.
- Colors: Perfect = green `(0.2, 0.9, 0.2)`, Good = yellow `(1.0, 1.0, 0.2)`, Miss = red `(0.9, 0.2, 0.2)`.
- Font size: ~36px for readability.
- Connect to `perfect_hit()`, `good_hit()`, `miss()` signals from `scoring_system.gd`.

## Dependencies
- Task 1 (Project Structure)
- Task 5 (Scoring System)
