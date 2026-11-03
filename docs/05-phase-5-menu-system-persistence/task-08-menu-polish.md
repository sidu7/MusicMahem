# Task 8 — Menu Polish (Hover/Press Animations)

## Summary
Add hover and press animations to all menu buttons for a polished, responsive feel.

## Description
Every button across all menu screens should respond to mouse interactions with smooth animations: a subtle scale or color change on hover, and a press-down effect on click. This makes the UI feel alive and professional.

## Acceptance Criteria
- [ ] All buttons scale to 1.05x on hover (over 0.1s).
- [ ] All buttons scale to 0.95x on press (over 0.05s).
- [ ] All buttons return to 1.0x when the mouse leaves.
- [ ] Hover color shift: buttons become 10% brighter (`modulate` increase).
- [ ] Press color shift: buttons become 15% darker briefly.
- [ ] Animations use `Tween` for smooth interpolation (no jarring jumps).
- [ ] Animations are interruptible (rapid hover in/out doesn't cause visual glitches).
- [ ] Consistent across all menus: main menu, song browser, settings, upload wizard, pause menu.

## Implementation Notes
Create a reusable `_make_interactive(button: Button)` function:
```gdscript
func _make_interactive(btn: Button) -> void:
    btn.hovered.connect(func():
        var tween := tween.create_tween()
        tween.tween_property(btn, "scale", Vector2(1.05, 1.05), 0.1)
        tween.tween_property(btn, "modulate", Color(1.1, 1.1, 1.1), 0.1)
    )
    btn.mouse_exited.connect(func():
        if not btn.is_pressed():
            var tween := tween.create_tween()
            tween.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.1)
            tween.tween_property(btn, "modulate", Color(1.0, 1.0, 1.0), 0.1)
    )
    btn.pressed.connect(func():
        var tween := tween.create_tween()
        tween.tween_property(btn, "scale", Vector2(0.95, 0.95), 0.05)
    )
```
- Apply to all buttons during scene initialization (e.g., in `_ready()`).
- For non-button controls, use `Control.mouse_entered` / `mouse_exited` signals.
- Consider a custom `AnimatedButton` script that all menu buttons can extend.

## Dependencies
- All Phase 5 menu scenes (Tasks 1–7)
