# Task 5 — Combo Pulse and Milestones

> **Phase:** Phase 2 — Two-Zone Polish  
> **Status:** ⬜ TODO  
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

- [ ] Every hit pulses the combo label.
- [ ] Milestones flash once each.
- [ ] Miss hides the combo and does not pulse.
- [ ] Rapid hits do not stack tweens.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/hud.gd
godot --headless --path . --quit-after 300
~~~

## Pitfalls

- Do not create a Tween in `_process`.
- Do not reset `_last_milestone` on every hit; reset only on song start.

## Handoff

Phase 6 Task 5 adds the cat jump on the same milestones.
