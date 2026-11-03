# Task 10 — AudioManager

## Summary
Implement `audio_manager.gd` — a singleton for song playback control, volume management, and timing synchronization.

## Description
The AudioManager handles playing the background music, providing accurate elapsed-time tracking for note spawning, and managing volume levels. It is registered as an AutoLoad singleton.

## Acceptance Criteria
- [ ] `audio_manager.gd` registered as an AutoLoad singleton.
- [ ] `play_song(path: String)` loads and plays an audio stream.
- [ ] `stop()` stops playback and resets elapsed time to 0.
- [ ] `get_elapsed_ms() -> float` returns accurate playback time in milliseconds.
- [ ] `set_music_volume(db: float)` and `set_sfx_volume(db: float)` for volume control.
- [ ] Supports loading OGG and WAV formats (Godot 4 default).
- [ ] Song playback starts on frame with no noticeable delay.

## Implementation Notes
- Use `AudioStreamPlayer` node internally.
- Track elapsed time by accumulating `stream_position` from the player.
- Volume: expose a `volume_db: float` property on the internal player.
- For Phase 1, load songs from a hardcoded path in `gameplay.gd` test chart.
- No UI sliders in Phase 1 — volume control comes in Phase 5.

## Dependencies
- Task 1 (Project Structure)
