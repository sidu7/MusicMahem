# Task 8 — Cat SFX (Meows & Reactions)

## Summary
Add cat-themed sound effects — meows, purrs, and reactions that play during gameplay for extra personality.

## Description
Occasional cat sounds layer into the gameplay for charm: a happy meow on a perfect streak, a sleepy meow during pauses, or a surprised "nyan!" on a miss during a high combo. These are subtle easter eggs, not constant noise.

## Acceptance Criteria
- [ ] A happy "nyan!" plays after a 20+ combo streak (once per song).
- [ ] A purring sound plays during the pause menu.
- [ ] A surprised meow plays on a miss when combo is 50+.
- [ ] Cat sounds are short (0.2–0.5s) and don't interfere with music or hit SFX.
- [ ] Cat SFX volume is independent and controllable via SFX slider.
- [ ] At least 3 distinct cat sound variations available.
- [ ] Cat sounds are optional — disabled if player finds them distracting (toggle in settings).

## Implementation Notes
- Reuse the `SFXPlayer` system from Task 7, add cat-specific players:
  ```
  ├── SFXCatHappy (AudioStreamPlayer)
  ├── SFXCatPurr (AudioStreamPlayer)
  └── SFXCatSurprised (AudioStreamPlayer)
  ```
- Trigger happy meow: in `scoring_system.gd`, when combo hits 20 (first time), emit a signal that triggers the cat SFX.
- Trigger surprised meow: in the miss handler, if `combo >= 50`, play the surprised cat SFX.
- Purr sound: play when pause menu opens, fade out when resume.
- Cat SFX toggle in settings: `cat_sfx_enabled: bool` stored in `settings.json`.
- Source SFX: free cat sounds or record your own!

## Dependencies
- Phase 6: Task 7 (Hit SFX)
- Phase 6: Task 3 (Combo Milestones)
