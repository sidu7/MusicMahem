# Task 7 — Pause Menu

## Summary
Implement a pause menu that appears during gameplay with options to resume, go to settings, or quit.

## Description
While playing a song, the player can press Escape to pause the game. The pause menu overlays the gameplay with options to continue, adjust settings, or abandon the song.

## Acceptance Criteria
- [ ] Pressing Escape during gameplay toggles pause on/off.
- [ ] Pause overlay appears with a semi-transparent dark background.
- [ ] "Resume" button continues gameplay from the exact current position.
- [ ] "Settings" button opens settings overlay (without exiting gameplay scene).
- [ ] "Quit to Menu" button abandons the song and returns to the main menu.
- [ ] Audio continues playing while paused (or pauses with the game — user's choice).
- [ ] Input is disabled for gameplay while paused (notes don't scroll, can't hit).

## Implementation Notes
- Pause is a `CanvasLayer` overlay on top of the gameplay scene (not a scene change).
- When paused:
  - Stop `gameplay.gd` from processing (`process_mode = PROCESS_MODE_PAUSED`).
  - Or check `is_paused` flag in `_process()` and skip updates.
- Resume: restore `process_mode` and reset delta to avoid a large jump.
- Quit to menu: call `SaveManager.save_score()` if the song was partially completed (optional).
- Settings from pause: open settings as a sub-overlay (use `popup()` or a separate panel).
- Audio: pause `audio_player` on pause, resume with `audio_player.play(audio_player.get_playback_position())`.

## Dependencies
- Phase 1: Task 3 (Gameplay Loop)
- Phase 5: Task 3 (Settings)
