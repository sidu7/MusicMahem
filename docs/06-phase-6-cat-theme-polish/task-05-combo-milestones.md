# Task 5 — Combo Milestone Animations

## Summary
Animate special effects at combo milestones (10, 25, 50, 100) — a cat character jumps or strikes a pose.

## Description
When the player reaches certain combo milestones, a small cat character appears and performs an animation (jump, spin, or pose). This rewards sustained rhythm play and adds personality to the HUD.

## Acceptance Criteria
- [ ] A small cat character appears near the combo label at milestones: 10, 25, 50, 100, 200.
- [ ] Cat animation: jumps up, waves, or strikes a pose (3-second duration).
- [ ] Each milestone has a unique animation (or at least a variation).
- [ ] Cat disappears after the animation completes.
- [ ] Milestone text appears briefly: "10 COMBO!", "25 COMBO!", etc.
- [ ] Milestone text uses the stylized font from Task 4.
- [ ] Milestones only trigger once per song (reaching 50 doesn't re-trigger at 100).

## Implementation Notes
- Cat character: a simple `Node2D` with shape-based cat art (ears, body, tail).
- Use an `AnimatedSprite2D` if sprite sheets are available, otherwise shape-based animation.
- Position: above or beside the combo label in the HUD `CanvasLayer`.
- Animation via `Tween`:
  ```gdscript
  var tween := tween.create_tween()
  tween.tween_property(cat, "position", Vector2(target_x, y - 50), 0.3)
  tween.tween_property(cat, "position", Vector2(target_x, y), 0.3)
  tween.tween_property(cat, "modulate:a", 0.0, 0.5)  # fade out
  ```
- Track milestone threshold: `last_milestone = 0`, check on combo change.
- Milestone text: spawn a temporary `Label` that fades out after 1.5s.

## Dependencies
- Phase 2: Task 5 (Combo Animations)
- Phase 6: Task 4 (Stylized Judgment)
