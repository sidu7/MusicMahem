# Task 9 — Android Touch Input

## Summary
Add touch input support for Android — tap the left and right zones of the drum to hit notes on mobile devices.

## Description
On Android, the D and K keyboard keys are replaced with touch zones: tapping the left half of the drum area registers a LEFT hit, and tapping the right half registers a RIGHT hit. The hit zones should be generous enough for comfortable mobile play.

## Acceptance Criteria
- [ ] Touching the left half of the screen triggers the LEFT hit action.
- [ ] Touching the right half of the screen triggers the RIGHT hit action.
- [ ] Touch detection works on multi-touch (simultaneous left + right = double note).
- [ ] Touch zones visually highlight on press (brief glow effect on drum halves).
- [ ] No accidental touches during normal gameplay (minimum touch duration: 50ms).
- [ ] Touch input is automatically enabled on Android builds, keyboard on desktop.
- [ ] Touch input can be toggled in settings (for testing on desktop).

## Implementation Notes
- Detect touch in `_input(event: InputEvent)`:
  ```gdscript
  if event is InputEventScreenTouch:
      var screen_width := get_viewport_rect().size.x
      if event.position.x < screen_width / 2:
          input_manager.emit_left_pressed()
      else:
          input_manager.emit_right_pressed()
  ```
- Use `OS.has_feature("editor")` to detect desktop vs Android.
- Visual touch feedback: modify drum half `modulate` on touch press, restore on release.
- Touch zone sensitivity: allow a small margin (10%) overlap near the center.
- Test on an actual Android device for responsiveness and accuracy.
- Consider adding on-screen virtual drum pads as an alternative input mode.

## Dependencies
- Phase 2: Task 2 (Side-Aware Input Manager)
- Phase 6: Task 1 (Cat Drum Art)
