# Task 1 — Cat-Themed Drum Art

## Summary
Replace the placeholder drum with a cat-themed drum featuring ears, eyes, and mouth expressions.

## Description
The drum is re-skinned to look like a cat's face. The red and blue half zones are integrated into a cat's face design: the left half is the left ear/eye area, the right half is the right ear/eye area. The drum has idle, hit-left, hit-right, and miss expressions.

## Acceptance Criteria
- [ ] Drum has two cat ears (triangle shapes on top).
- [ ] Left eye in the red zone, right eye in the blue zone.
- [ ] A mouth that changes expression based on gameplay state:
  - Idle: neutral/smiling mouth.
  - Hit: happy/excited mouth (wider smile).
  - Miss: sad/disappointed mouth (frown).
- [ ] Ears wiggle on drum hit animation.
- [ ] Eyes blink periodically (random interval, 3–8 seconds).
- [ ] Art uses simple shapes (no complex sprites) — consistent with Phase 1 style.
- [ ] Colors: orange/ginger cat base, with red/blue zone highlights.

## Implementation Notes
- Replace the flat `ColorRect` drum with a node-based cat face:
  ```
  DrumCat (Node2D)
  ├── LeftEar (Polygon2D or ColorRect)
  ├── RightEar (Polygon2D or ColorRect)
  ├── LeftEye (ColorRect + pupil)
  ├── RightEye (ColorRect + pupil)
  ├── Mouth (ColorRect or AnimatedSprite2D)
  ├── Body (ColorRect — left red, right blue base)
  └── Whiskers (Line2D)
  ```
- Blink: use a timer that triggers eye-closing animation.
- Expression changes via `drum.gd` signals from hit/miss events.
- Mouth can be 3 different `ColorRect` configurations (neutral, happy, sad).

## Dependencies
- Phase 2: Task 3 (Drum Hit Animation)
- Phase 6: Art Guide (docs/15-art-guide.md)
