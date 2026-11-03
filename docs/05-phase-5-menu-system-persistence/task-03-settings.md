# Task 3 — Settings Screen

## Summary
Implement `settings.gd` — a configuration screen for keybinds, scroll speed, and volume sliders.

## Description
The settings screen allows players to customize their experience: remap control keys, adjust the note scroll speed, and control music/SFX volumes. Settings persist across sessions.

## Acceptance Criteria
- [ ] Keybind section: displays current D (LEFT) and K (RIGHT) keybinds.
- [ ] Clicking a keybind slot allows the user to press a new key to rebind.
- [ ] Scroll speed slider (range: 0.5x to 3.0x, default 1.0x).
- [ ] Music volume slider (range: -60dB to 0dB, default -10dB).
- [ ] SFX volume slider (range: -60dB to 0dB, default -6dB).
- [ ] "Apply" button saves settings immediately; "Reset" button restores defaults.
- [ ] Settings auto-save when the screen is closed.

## Implementation Notes
Scene hierarchy:
```
Settings (Control)
├── TitleLabel (Label — "Settings")
├── TabBar or VBoxContainer
│   ├── KeybindsPanel (VBoxContainer)
│   │   ├── LEFT Key: [D] (Button)
│   │   └── RIGHT Key: [K] (Button)
│   ├── SlidersPanel (VBoxContainer)
│   │   ├── Scroll Speed: HSlider
│   │   ├── Music Volume: HSlider
│   │   └── SFX Volume: HSlider
│   └── ButtonsPanel (HBoxContainer)
│       ├── Apply Button
│       ├── Reset Button
│       └── Back Button
```
- Keybind recording: set a flag `awaiting_key_input = true`, capture in `_unhandled_input()`.
- Save to a JSON config file via `SaveManager` (Task 4).
- Apply changes immediately by updating the relevant system's properties.

## Dependencies
- Phase 5: Task 4 (Save Manager)
