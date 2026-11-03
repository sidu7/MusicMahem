# Task 1 — Main Menu

## Summary
Implement `main_menu.gd` — the title screen with play, upload, settings, and quit buttons.

## Description
The main menu is the first screen the player sees when launching the game. It provides navigation to the song browser, upload wizard, settings, and game exit.

## Acceptance Criteria
- [ ] Main menu displays the game title "MusicMahem" prominently.
- [ ] "Play" button navigates to the song browser.
- [ ] "Upload" button opens the upload wizard.
- [ ] "Settings" button opens the settings screen.
- [ ] "Quit" button closes the game window.
- [ ] Buttons respond to mouse hover (highlight) and press (press-down visual).
- [ ] Menu is accessible via keyboard (Tab navigation, Enter to select).
- [ ] Background has a subtle animated element (e.g., slowly moving gradient).

## Implementation Notes
Scene hierarchy:
```
MainMenu (Control)
├── TitleLabel (Label — "MusicMahem", large font)
├── MenuButtons (VBoxContainer)
│   ├── PlayButton (Button)
│   ├── UploadButton (Button)
│   ├── SettingsButton (Button)
│   └── QuitButton (Button)
└── Background (ColorRect with animated shader or simple tween)
```
- Use `get_tree().change_scene_to_file()` for navigation.
- Play → `scenes/song_browser.tscn`, Upload → `scenes/upload_wizard.tscn`, Settings → `scenes/settings.tscn`.
- Hover effect: increase button font size or change `modulate` color.
- Quit: `get_tree().quit()`.
- Center all elements using `AnchorPreset.CENTER_FULL`.

## Dependencies
- Phase 1: Task 1 (Project Structure)
