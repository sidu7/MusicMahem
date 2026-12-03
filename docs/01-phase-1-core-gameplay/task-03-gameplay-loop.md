# Task 3 — Gameplay Loop and Note Spawning

> **Phase:** Phase 1 — Core Gameplay  
> **Status:** ✅ DONE  
> **Issue:** #55  
> **Branch:** `feature/p1-phase1-stabilization` (merged via PR #115)  
> **Depends on:** Tasks 1–2  
> **Blocks:** Tasks 4, 8, 10

## Goal

Implement the gameplay controller: load a chart, spawn notes from song time, judge hits/misses, track game state, and finish the song.

## Non-goals

- No menu or rank screen.
- No beat detection.

## Preconditions

- Tasks 1–2 complete.
- `GameConstants` and `NoteBase` exist.
- `AudioManager` exists (it may be a stub until Task 10; use the contract API).

## Files and Contracts

- `scripts/gameplay/gameplay.gd` — `class_name Gameplay extends Node2D`.
- `scripts/gameplay/test_chart.gd` — a small hardcoded chart for Phase 1.

Public API / data shape:

~~~
class_name Gameplay
extends Node2D

signal game_finished(results: Dictionary)
signal state_changed(state: int)
signal note_judged(kind: String)

enum GameState { PLAYING, PAUSED, FINISHED }

@export var chart: Array[Dictionary] = []
@export var audio_path: String = ""

func start_game(p_chart: Array = []) -> void
func pause_game() -> void
func resume_game() -> void
func finish_game() -> void
func evaluate_hit(side: String) -> void
func get_active_notes() -> Array[NoteBase]
func get_song_time_ms() -> float
~~~

## Implementation Steps

1. In `_ready()`, add the node to group `"gameplay"`, preload `scenes/note.tscn`, and call `start_game()`.
2. `start_game()` resets `ScoringSystem`, clears active/processed/spawned arrays, sets state `PLAYING`, and starts audio if `audio_path` is non-empty.
3. Implement `get_song_time_ms()`: return `AudioManager.get_elapsed_ms()` when `AudioManager.is_playing()`; otherwise return `Time.get_ticks_msec() - _fallback_start_ms`.
4. In `_process(delta)`, if state is `PLAYING`: update song time, spawn notes whose `position.x <= GameConstants.NOTE_SPAWN_X`, update all active note positions, auto-miss notes past `MISS_WINDOW_MS`, prune freed notes, and check finish.
5. Spawn notes with `note.setup(side, time_ms, note_speed)`, set `chart_index`, set `Body.color` (red for left, blue for right), connect `hit_emitted` and `miss_emitted`, add to `NoteContainer`, and append to `_active_notes`.
6. `evaluate_hit(side)`: filter active notes by side and not hit/missed; choose the smallest `timing_delta_ms(song_time)`; if `<= GOOD_WINDOW_MS`, call `mark_hit()`, then `ScoringSystem.perfect_hit()` or `good_hit()`; otherwise ignore.
7. `_on_note_hit(note)` and `_on_note_miss(note)` mark the chart index processed, update scoring, emit `note_judged`, and remove the note from `_active_notes`.
8. `finish_game()` sets state `FINISHED`, stops audio, builds `ScoringSystem.get_results()`, and emits `game_finished(results)`.
9. `pause_game()` / `resume_game()` toggle `PAUSED` and pause/resume audio.
10. Add Escape handling via `pause_action` (or leave it to the pause menu in Phase 5).

## Acceptance Criteria

- [x] Notes spawn at the right edge and reach the hit line exactly at `chart_time_ms`.
- [x] A hit at +0 ms is Perfect; at +90 ms is Good; at +200 ms is Miss.
- [x] A wrong-side press does not consume a correct-side note.
- [x] Combo starts at 1 on the first hit.
- [x] The game transitions to `FINISHED` after all notes are processed and audio ends.
- [x] `_active_notes` does not retain freed instances.
- [x] Headless run prints spawn lines and no errors.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/gameplay/gameplay.gd
godot --headless --path . --scene res://scenes/gameplay.tscn
# Output: chart_size=30, 30 notes auto-miss, misses=30, EXIT CODE: 0
~~~

## Pitfalls

- Do not use array index as chart index; store `chart_index` on the note.
- Do not break out of `evaluate_hit()` on a wrong-side note; filter first.
- Do not use `Time.get_ticks_msec()` when audio is playing; audio is the clock.
- Do not forget to prune `_active_notes`; freed nodes remain in arrays.

## Handoff

InputManager calls `evaluate_hit(side)`. HUD and Judgment listen to `ScoringSystem` signals; Phase 2 rank screen listens to `game_finished`.
