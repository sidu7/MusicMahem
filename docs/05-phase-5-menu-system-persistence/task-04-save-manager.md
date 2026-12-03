# Task 4 — Save Manager

> **Phase:** Phase 5 — Menu System & Persistence  
> **Status:** ⬜ TODO  
> **Issue:** #88  
> **Branch:** `feature/p5-task4-save-manager`  
> **Depends on:** None  
> **Blocks:** Tasks 2, 3, 6

## Goal

Provide one autoload that loads, validates, and atomically writes settings and high scores in `user://`.

## Non-goals

- No beatmap storage; `Beatmap` handles charts.
- No cloud sync.
- No encryption.

## Preconditions

- Read the save schemas in `docs/00-project-contracts.md`.

## Files and Contracts

- `scripts/core/save_manager.gd` — autoload `SaveManager`.
- `project.godot` — register the autoload.
- `tools/tests/test_save_manager.gd` — round-trip test.

Public API / data shape:

~~~
extends Node

signal settings_changed(settings: Dictionary)
signal scores_changed()

const SETTINGS_PATH: String = "user://settings.json"
const SCORES_PATH: String = "user://scores.json"

const DEFAULT_SETTINGS: Dictionary = {
    "version": 1,
    "left_keycode": 68,
    "right_keycode": 75,
    "scroll_speed": 1.0,
    "music_volume_db": -10.0,
    "sfx_volume_db": -6.0,
    "cat_sfx_enabled": true,
}

var settings: Dictionary = {}
var scores: Dictionary = {}

func _ready() -> void
func load_all() -> void
func save_settings() -> Error
func save_scores() -> Error
func get_setting(key: String, fallback: Variant) -> Variant
func set_setting(key: String, value: Variant) -> void
func get_best_score(beatmap_key: String) -> Dictionary
func submit_score(beatmap_key: String, results: Dictionary) -> bool
func reset_settings() -> void
func apply_keybinds() -> void
func apply_audio_settings() -> void
func beatmap_key(beatmap: Beatmap) -> String
~~~

## Implementation Steps

1. In `_ready()`, set `process_mode = Node.PROCESS_MODE_ALWAYS` and call `load_all()`.
2. `load_all()` reads both files; on missing/corrupt files, log a warning and use defaults without crashing.
3. Merge loaded settings over `DEFAULT_SETTINGS` so missing keys get defaults.
4. Validate types: keycodes are ints, volumes are floats in `-40..0`, `scroll_speed` in `0.5..2.0`.
5. `save_settings()` and `save_scores()` use `_atomic_write(path, dict)`.
6. `_atomic_write`: write `path + ".tmp"`, close, then `DirAccess.rename_absolute(globalize(tmp), globalize(path))`; if it returns `ERR_ALREADY_EXISTS`, remove the destination and retry once.
7. `beatmap_key()` returns `"%s_%s" % [beatmap.id, beatmap.difficulty.to_lower()]`.
8. `submit_score()` returns true only when `results["score"] > previous["score"]` (or no previous score); store score, max_combo, accuracy, perfects, goods, misses, and `Time.get_unix_time_from_system()`.
9. `apply_keybinds()` replaces the events on `left_action`/`right_action` with the saved physical keycodes.
10. `apply_audio_settings()` calls `AudioManager.set_music_volume_db()` and `set_sfx_volume_db()`.
11. Register the autoload in `project.godot` after `GameSession`.

## Acceptance Criteria

- [ ] First launch creates defaults without errors.
- [ ] Settings and scores survive a restart.
- [ ] Corrupt JSON falls back to defaults and logs a warning.
- [ ] `submit_score` returns false for a lower score and true for a higher one.
- [ ] No `.tmp` file remains after a successful write.
- [ ] `beatmap_key()` matches the schema key format.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/core/save_manager.gd
godot --headless --path . -s res://tools/tests/test_save_manager.gd
~~~

## Pitfalls

- Do not use `res://` for saves; exported builds are read-only.
- Do not use `FileAccess.open()` without checking for null.
- Do not overwrite a higher score with a lower one.
- Do not call `JSON.parse()` without checking the error code.
- `DirAccess.rename_absolute` needs absolute paths; use `ProjectSettings.globalize_path()`.

## Handoff

Tasks 2, 3, and 6 read and write through this autoload.
