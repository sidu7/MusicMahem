# Task 4 — Save Manager

## Summary
Implement `save_manager.gd` — a singleton for persisting scores, beatmaps, and settings to disk.

## Description
The save manager is the central data persistence layer. It handles reading and writing high scores, user settings (keybinds, volumes), and manages beatmap metadata. It uses JSON files stored in `user://`.

## Acceptance Criteria
- [ ] `save_manager.gd` registered as an AutoLoad singleton.
- [ ] `save_score(beatmap_slug: String, score: int, combo: int, accuracy: float) -> void`.
- [ ] `get_best_score(beatmap_slug: String) -> Dictionary` returns {score, combo, accuracy}.
- [ ] `save_settings(settings: Dictionary) -> void` — stores keybinds, volumes, scroll speed.
- [ ] `load_settings() -> Dictionary` — returns current settings with defaults for missing keys.
- [ ] Settings file: `user://settings.json`.
- [ ] Scores file: `user://scores.json` (keyed by beatmap slug).
- [ ] Auto-load settings on game start.
- [ ] All file I/O wrapped in error handling (no crashes on read/write failure).

## Implementation Notes
- Settings JSON format:
  ```json
  {
      "keybinds": {"left": "d", "right": "k"},
      "scroll_speed": 1.0,
      "music_volume_db": -10.0,
      "sfx_volume_db": -6.0
  }
  ```
- Scores JSON format:
  ```json
  {
      "beatmap_title_normal": {
          "score": 12340,
          "combo": 42,
          "accuracy": 0.923,
          "date": "2026-11-03"
      }
  }
  ```
- Use `FileAccess` for reading/writing.
- Default settings if file doesn't exist: D/K keys, scroll 1.0x, music -10dB, SFX -6dB.
- Thread-safe: only read/write on the main thread (Godot's file I/O is not thread-safe).

## Dependencies
- None (standalone singleton)
