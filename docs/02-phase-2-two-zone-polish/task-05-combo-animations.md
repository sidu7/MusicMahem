# Task 5 — Combo Pulse and Milestones

> **Phase:** Phase 2 — Two-Zone Polish  
> **Status:** ✅ DONE  
> **Issue:** #66  
> **Branch:** `feature/p2-task5-combo-animations`  
> **Depends on:** Phase 1 Task 6, Task 2  
> **Blocks:** Phase 6 Task 5

## Goal

Pulse the combo label on every increase and flash a milestone color at 10/25/50/100.

## Non-goals

- No cat character; Phase 6.
- No combo sound; Phase 6.

## Preconditions

- HUD connects to `ScoringSystem.combo_changed`.
- Combo starts at 1 on first hit.

## Files and Contracts

- `scripts/ui/hud.gd` — extend `_on_combo_changed`.

Public API / data shape:

~~~
const MILESTONES: Array[int] = [10, 25, 50, 100]
var _last_milestone: int = 0
var _combo_tween: Tween

func _on_combo_changed(new_combo: int) -> void:
    combo_label.text = "%dx" % new_combo
    combo_label.visible = new_combo > 0
    if new_combo <= 0:
        return
    _pulse_combo()
    if new_combo in MILESTONES and new_combo != _last_milestone:
        _last_milestone = new_combo
        _flash_milestone()
~~~

## Implementation Steps

1. Kill the previous combo tween before starting a new one.
2. Pulse scale 1.0 → 1.15 → 1.0 over 0.2 s.
3. At 10/25/50/100, flash the label color to gold for 0.2 s, then restore white.
4. Do not pulse on miss (`new_combo == 0`).
5. Do not re-trigger the same milestone.

## Acceptance Criteria

- [x] Every hit pulses the combo label.
- [x] Milestones flash once each.
- [x] Miss hides the combo and does not pulse.
- [x] Rapid hits do not stack tweens.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/hud.gd
godot --headless --path . --quit-after 300
~~~

### Results (2026-12-05)

- `test_combo_animation.tscn` (new, `tools/tests/`): **43/43 checks passed** — pulse on every
  increase, no tween stacking on rapid hits, milestone 10/25 flashes once each with gold
  restore, no re-flash after miss, shake at first 10, miss cancels in-flight animations,
  song start (`reset()` → `score_changed(0)`) re-arms the milestone dedupe.
- Regressions: `test_hit_evaluation` 36/36, `test_drum_flash` 21/21, `test_hit_effect` 20/20.
- `godot --headless --path . --quit-after 300`: gameplay runs (song starts, notes spawn),
  zero `SCRIPT ERROR` / `Parse Error` / null-instance errors. Only the pre-existing
  exit-time leak warnings remain (present on a clean tree too).
- Note: `--check-only -s` on `hud.gd` reports `Identifier not found: ScoringSystem` —
  pre-existing baseline, because `-s` mode does not register autoloads. The script is
  proven to compile by the runtime runs above.
- Issue #66's horizontal shake at the first combo of 10 is implemented
  (`_shake_combo()`, 5-leg position oscillation ending exactly at the captured base
  position), on top of the task doc's pulse + flash scope.

## Pitfalls

- Do not create a Tween in `_process`.
- Do not reset `_last_milestone` on every hit; reset only on song start.

## Handoff

Phase 6 Task 5 adds the cat jump on the same milestones.
