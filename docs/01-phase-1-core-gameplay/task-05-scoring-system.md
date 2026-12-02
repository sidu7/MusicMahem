# Task 5 — Scoring System

> **Phase:** Phase 1 — Core Gameplay  
> **Status:** 🟡 PARTIAL — combo and judgment signal fix required (R2)  
> **Issue:** #56  
> **Branch:** `feature/p1-task5-scoring-system`  
> **Depends on:** Task 1  
> **Blocks:** Tasks 6, 7, Phase 2 Task 6

## Goal

Track score, combo, max combo, accuracy, judgment counts, and rank for one song.

## Non-goals

- No rendering.
- No file persistence; Phase 5 SaveManager handles scores.

## Preconditions

- Task 1 autoload registered.
- Read the scoring section of `docs/00-project-contracts.md`.

## Files and Contracts

- `scripts/core/scoring_system.gd` — autoload `ScoringSystem`.

Public API / data shape:

~~~
extends Node

signal score_changed(new_score: int)
signal combo_changed(new_combo: int)
signal max_combo_reached(max_combo: int)
signal judgment_emitted(kind: String)  # "perfect" | "good" | "miss"

var score: int = 0
var combo: int = 0
var max_combo: int = 0

func reset() -> void
func perfect_hit() -> void
func good_hit() -> void
func miss() -> void
func get_accuracy() -> float
func get_results() -> Dictionary
func get_rank() -> String
~~~

## Implementation Steps

1. Implement counters `_perfects`, `_goods`, `_misses`.
2. `perfect_hit()`: increment `_perfects`, add 300, increment combo unconditionally, update max, emit `judgment_emitted("perfect")`, `combo_changed`, `score_changed`.
3. `good_hit()`: same with 100 and `"good"`.
4. `miss()`: increment `_misses`, set combo 0, emit `judgment_emitted("miss")` and `combo_changed(0)`. Do not change score.
5. `get_accuracy()`: `(perfects*300 + goods*100) / ((perfects+goods+misses)*300)`, return 1.0 if no notes.
6. `get_rank()`: S ≥ 0.95, A ≥ 0.80, B ≥ 0.65, C ≥ 0.50, else D.
7. `get_results()` returns score, combo, max_combo, perfects, goods, misses, accuracy, rank.
8. `reset()` clears all values and emits score/combo 0.

## Acceptance Criteria

- [ ] Three perfect hits → score 900, combo 3, max_combo 3, accuracy 1.0.
- [ ] First hit sets combo to 1 (not 0).
- [ ] A miss resets combo to 0 and does not change score.
- [ ] `judgment_emitted` fires for perfect, good, and miss.
- [ ] `get_results()` contains all keys in the contract.
- [ ] Rank thresholds match the contract.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/core/scoring_system.gd
~~~

## Pitfalls

- The original bug `if combo > 0: combo += 1` must not return.
- Do not emit `score_changed` on miss unless the score actually changes.
- Do not connect to methods as signals; `judgment_emitted` is the signal.

## Handoff

HUD and Judgment consume signals. Rank screen calls `get_results()` once.
