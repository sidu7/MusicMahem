# Task 6 — HUD (Score and Combo Display)

> **Phase:** Phase 1 — Core Gameplay  
> **Status:** 🟡 PARTIAL — scene wiring and anchors required (R4)  
> **Issue:** #57  
> **Branch:** `feature/p1-task6-hud`  
> **Depends on:** Tasks 1, 5  
> **Blocks:** Task 8, Phase 2 Task 5

## Goal

Display score, combo, and accuracy during gameplay, driven only by `ScoringSystem` signals.

## Non-goals

- No judgment text; that is Task 7.
- No animations; Phase 2 adds pulses.

## Preconditions

- ScoringSystem emits `score_changed` and `combo_changed`.
- Read the HUD section of `docs/00-project-contracts.md`.

## Files and Contracts

- `scripts/ui/hud.gd` — `extends CanvasLayer`.
- `scenes/hud.tscn` — `ScoreLabel`, `ComboLabel`, `AccuracyLabel`.

Public API / data shape:

~~~
extends CanvasLayer

@onready var score_label: Label = $ScoreLabel
@onready var combo_label: Label = $ComboLabel
@onready var accuracy_label: Label = $AccuracyLabel

func set_visible_for_state(state: int) -> void
~~~

## Implementation Steps

1. In `_ready()`, connect `ScoringSystem.score_changed`, `combo_changed`, and `max_combo_reached`.
2. Set `ScoreLabel` top-right (anchor preset 10, right offset -10, font size 24).
3. Set `ComboLabel` center (anchor preset 8, font size 48, hidden when combo is 0).
4. Set `AccuracyLabel` top-left (font size 20).
5. `_on_score_changed` sets score text; `_on_combo_changed` shows `"%dx"` and visibility; `_on_accuracy` formats `"%.1f%%"`.
6. `set_visible_for_state(state)`: visible for PLAYING and PAUSED, hidden for FINISHED.
7. Add the HUD instance under `UILayer` in the gameplay builder.

## Acceptance Criteria

- [ ] Score updates live.
- [ ] Combo appears at 1x and hides at 0.
- [ ] Accuracy displays as a percentage with one decimal.
- [ ] HUD hides on FINISHED.
- [ ] HUD is visible in the saved gameplay scene.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/hud.gd
godot --headless --path . -s res://tools/builders/gameplay_builder.gd
~~~

## Pitfalls

- Do not update labels from `_process`; use signals.
- Do not leave ComboLabel at the default top-left anchor.
- Do not connect signals twice on scene reload.

## Handoff

Phase 2 Task 5 adds pulse/milestone behavior inside `_on_combo_changed`.
