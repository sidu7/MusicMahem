# Task 5 — Combo Pulse & Shake Animations

## Summary
Add combo pulse/shake animations to `hud.gd` — visual feedback when the combo counter increases.

## Description
When the player maintains a combo (hits consecutive notes without missing), the HUD combo label pulses or shakes to celebrate the streak. This encourages rhythm play and provides positive reinforcement.

## Acceptance Criteria
- [ ] Combo label pulses (scale up to 1.15x then back) when combo increments.
- [ ] Pulse duration: ~0.2s per increment.
- [ ] At combo milestones (10, 25, 50, 100), combo label briefly changes color or size.
- [ ] Shake effect: small horizontal oscillation when combo reaches 10 for the first time.
- [ ] Pulse is interruptible (new increments restart the animation).
- [ ] No pulse on combo reset (miss).

## Implementation Notes
- Connect to `scoring_system.combo_changed` signal.
- Use `Tween` for scale pulse: animate `scale` from (1,1) → (1.15,1.15) → (1,1).
- Milestone color: flash to white or gold briefly.
- Track last combo milestone reached to avoid re-triggering.
- Keep pulse subtle — shouldn't distract from gameplay readability.
- Consider using `add_theme_color_override` for milestone color changes.

## Dependencies
- Phase 1: Task 6 (HUD)
- Phase 1: Task 5 (Scoring System)
