# Task 5 — Combo Milestones

> **Phase:** Phase 6 — Cat Theme & Polish  
> **Status:** ⬜ TODO  
> **Issue:** #97  
> **Branch:** `feature/p6-task5-combo-milestones`  
> **Depends on:** Tasks 1, 4, Phase 2 Task 5  
> **Blocks:** Task 11

## Goal

Celebrate combo milestones 10/25/50/100/200 with a one-shot cat jump and milestone text, once per song.

## Non-goals

- No new gameplay scoring.
- No persistent unlocks.

## Preconditions

- HUD receives `ScoringSystem.combo_changed`.
- A `combo_cat.tscn` can be instanced under `UILayer`.

## Files and Contracts

- `scenes/combo_cat.tscn` — procedural cat, hidden by default.
- `scripts/ui/combo_cat.gd` — jump animation.
- `scripts/ui/hud.gd` — milestone detection and reset.
- `scripts/gameplay/gameplay.gd` — call `hud.reset_for_new_song()` on start.

Public API / data shape:

~~~
extends Node2D

func play_jump() -> void:
    visible = true
    modulate.a = 1.0
    position.y = _base_y
    var tween: Tween = create_tween()
    tween.set_parallel(true)
    tween.tween_property(self, "position:y", _base_y - 60.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    tween.tween_property(self, "rotation", 0.2, 0.18)
    tween.chain().tween_property(self, "position:y", _base_y, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
    tween.parallel().tween_property(self, "rotation", 0.0, 0.22)
    tween.chain().tween_property(self, "modulate:a", 0.0, 0.2)
    tween.chain().tween_callback(func() -> void: visible = false)
~~~

## Implementation Steps

1. Build `combo_cat.tscn` with a `Node2D` root and `combo_cat.gd`; draw a simple cat head with `_draw()` (ears, eyes, mouth).
2. Instance it under `UILayer` in the gameplay builder, anchored near the combo label.
3. In `hud.gd`, define `const MILESTONES: Array[int] = [10, 25, 50, 100, 200]` and a `_reached_milestones: Dictionary`.
4. On `combo_changed`, if the new combo is in `MILESTONES` and not yet recorded, record it, call `combo_cat.play_jump()`, and flash the combo label gold.
5. Do not trigger twice for the same milestone in one song.
6. `reset_for_new_song()` clears `_reached_milestones`, hides the cat, and resets the label color.
7. Gameplay calls `hud.reset_for_new_song()` in `start_game()` after `ScoringSystem.reset()`.

## Acceptance Criteria

- [ ] Milestones trigger exactly once each per song.
- [ ] The cat jumps and fades without leaving the HUD shifted.
- [ ] No jump on a miss or on a non-milestone combo.
- [ ] A new song re-enables all milestones.
- [ ] Rapid hits do not stack jump tweens.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/combo_cat.gd
godot --headless --path . --check-only -s res://scripts/ui/hud.gd
godot --headless --path . --quit-after 300
~~~

## Pitfalls

- Do not reset milestones on every combo change; only on song start.
- Do not use `position.y` on a Control; the cat is a `Node2D` under `UILayer`.
- Kill the previous tween before starting a new jump.

## Handoff

Task 11 verifies milestones during a 5-minute run.
