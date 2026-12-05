# Task 7 — Pause Menu

> **Phase:** Phase 5 — Menu System & Persistence  
> **Status:** ⬜ TODO  
> **Issue:** #91  
> **Branch:** `feature/p5-task7-pause-menu`  
> **Depends on:** Tasks 3, 5  
> **Blocks:** Phase 6

## Goal

Pause gameplay on Escape, show Resume/Settings/Quit, pause audio, and resume without desync.

## Non-goals

- No save-and-quit.
- No mid-song difficulty change.

## Preconditions

- `AudioManager.pause()` / `resume()` exist.
- Gameplay has `pause_game()` / `resume_game()`.

## Files and Contracts

- `scenes/pause_menu.tscn` — built by `tools/builders/pause_menu_builder.gd`.
- `scripts/ui/pause_menu.gd` — `extends CanvasLayer`.
- `scripts/gameplay/gameplay.gd` — Escape handling and pause state.

Public API / data shape:

~~~
extends CanvasLayer

signal resume_requested()
signal settings_requested()
signal quit_requested()

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_WHEN_PAUSED

# In Gameplay:
func pause_game() -> void:
    if _state != GameState.PLAYING:
        return
    _state = GameState.PAUSED
    _pause_started_ms = Time.get_ticks_msec()
    AudioManager.pause()
    get_tree().paused = true

func resume_game() -> void:
    if _state != GameState.PAUSED:
        return
    get_tree().paused = false
    _fallback_start_ms += Time.get_ticks_msec() - _pause_started_ms
    AudioManager.resume()
    _state = GameState.PLAYING
~~~

## Implementation Steps

1. Build the pause menu with a dimmer, a centered panel, and Resume/Settings/Quit buttons.
2. Set the root `process_mode = PROCESS_MODE_WHEN_PAUSED` so its buttons work while the tree is paused.
3. In gameplay `_unhandled_input`, handle `pause_action`: pause when playing, resume when paused.
4. Instantiate `pause_menu.tscn` under `UILayer` at runtime; connect its signals.
5. Resume: unpause the tree, adjust the fallback clock, resume audio, set state PLAYING.
6. Settings: remember the pause state, unpause temporarily, open settings, and return to the pause menu.
7. Quit: unpause, stop audio, change to `res://scenes/song_browser.tscn` without submitting a score.
8. Do not process hit input while paused.

## Acceptance Criteria

- [ ] Escape pauses gameplay and shows the menu.
- [ ] Escape or Resume unpauses and continues at the same song position.
- [ ] Audio is paused and resumes in sync.
- [ ] Settings opens and returns without losing the run.
- [ ] Quit returns to the browser and does not save a score.

## Verification

~~~
godot --headless --path . -s res://tools/builders/pause_menu_builder.gd
godot --headless --path . --check-only -s res://scripts/ui/pause_menu.gd
godot --headless --path . --quit-after 300
~~~

## Pitfalls

- `get_tree().paused = true` does not pause an `AudioStreamPlayer`; call `AudioManager.pause()` explicitly.
- Do not leave `paused = true` when changing scenes.
- Do not update the fallback clock while paused.
- Do not let gameplay `_process` spawn or judge notes while paused.

## Handoff

Phase 6 cat SFX can hook the pause/resume events.
