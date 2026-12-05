# Task 6 — Rank Screen

> **Phase:** Phase 2 — Two-Zone Polish  
> **Status:** ⬜ TODO  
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

- [ ] Rank matches the accuracy thresholds.
- [ ] Score, max combo, perfects, goods, and misses are correct.
- [ ] Accuracy is a percentage with one decimal.
- [ ] Screen fades in and the Back button works.
- [ ] No duplicate score computation in the rank screen.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/rank_screen.gd
godot --headless --path . --quit-after 300
~~~

## Pitfalls

- Do not recalculate accuracy from a different formula; use `ScoringSystem.get_results()`.
- Do not pause the tree permanently; unpause before showing the rank screen.

## Handoff

Phase 5 Task 6 adds high-score comparison and browser navigation.
