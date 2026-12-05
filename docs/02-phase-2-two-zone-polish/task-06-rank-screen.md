# Task 6 — Rank Screen

> **Phase:** Phase 2 — Two-Zone Polish  
> **Status:** ✅ DONE (2026-12-05)  
> **Issue:** #67  
> **Branch:** `feature/p2-task6-rank-screen`  
> **Depends on:** Phase 1 Tasks 3, 5  
> **Blocks:** Phase 5 Task 6

## Goal

Show the final score, max combo, accuracy, counts, and S/A/B/C/D rank after a song.

## Non-goals

- No persistence; Phase 5.
- No song browser; Phase 5.

## Preconditions

- Gameplay emits `game_finished(results)`.
- ScoringSystem returns the contract result dictionary.

## Files and Contracts

- `scenes/rank_screen.tscn` — `Control` root.
- `scripts/ui/rank_screen.gd` — `extends Control`.

Public API / data shape:

~~~
extends Control

signal back_requested()

@onready var rank_label: Label = $Panel/RankLabel
@onready var score_label: Label = $Panel/ScoreLabel
@onready var stats_label: Label = $Panel/StatsLabel
@onready var accuracy_label: Label = $Panel/AccuracyLabel
@onready var back_button: Button = $Panel/BackButton

func show_results(results: Dictionary, is_new_high_score: bool = false) -> void
~~~

## Implementation Steps

1. Build the scene with a dim overlay, a centered panel, a large rank label, score, accuracy, stats, and a Back button.
2. `show_results()` reads `score`, `max_combo`, `perfects`, `goods`, `misses`, `accuracy`, `rank`.
3. Set rank color: S gold, A green, B blue, C orange, D gray.
4. Format accuracy as `"%.1f%%"`.
5. Fade in the whole panel over 0.5 s.
6. Back button emits `back_requested`; in Phase 2 it can print a message.
7. Gameplay instantiates the rank screen on `game_finished` and passes the results.

## Acceptance Criteria

- [x] Rank matches the accuracy thresholds.
- [x] Score, max combo, perfects, goods, and misses are correct.
- [x] Accuracy is a percentage with one decimal.
- [x] Screen fades in and the Back button works.
- [x] No duplicate score computation in the rank screen.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/rank_screen.gd
godot --headless --path . --quit-after 300
~~~

### Result (2026-12-05, branch `feature/p2-task6-rank-screen`)

- `godot --headless --path . res://tools/tests/test_rank_screen.tscn` → **47/47 checks passed**, `ALL TESTS PASSED`, exit 0, zero `SCRIPT ERROR` lines. Covers: dim overlay + centered panel structure, `show_results()` field mapping (score/max combo/perfects/goods/misses), `"%.1f%%"` accuracy format, rank colors S gold / A green / B blue / C orange / D gray (+ unknown-rank fallback), 0.5 s fade-in tween, `back_requested` signal + placeholder print, and gameplay wiring (`finish_game()` emits `game_finished` and attaches the rank screen under `UILayer`).
- `godot --headless --path . --quit-after 300` → gameplay boots, song starts, notes spawn; zero `SCRIPT ERROR` (exit-time resource-leak warnings are pre-existing baseline noise).
- Regressions: `test_hit_evaluation` 36/36, `test_drum_flash` 21/21, `test_hit_effect` 20/20, `test_combo_animation` 43/43 (one transient headless-timing flake on first run; 3 consecutive clean re-runs).
- `godot --headless --path . --check-only -s res://scripts/ui/rank_screen.gd` → exit 0, no parse errors.

## Pitfalls

- Do not recalculate accuracy from a different formula; use `ScoringSystem.get_results()`.
- Do not pause the tree permanently; unpause before showing the rank screen.

## Handoff

Phase 5 Task 6 adds high-score comparison and browser navigation.
