# Task 4 — Input Manager

> **Phase:** Phase 1 — Core Gameplay  
> **Status:** 🟡 PARTIAL — action-based input required (R1, R3)  
> **Issue:** #56 (Scoring System issue; Input Manager has no dedicated issue)  
> **Branch:** `feature/p1-task4-input-manager`  
> **Depends on:** Tasks 1–3  
> **Blocks:** Tasks 8, Phase 2 Task 2

## Goal

Implement the `InputManager` autoload: translate `left_action`/`right_action` into hit requests and forward them to the gameplay node in group `"gameplay"`.

## Non-goals

- No hit evaluation logic; gameplay owns timing.
- No keybind UI; Phase 5 changes InputMap actions.

## Preconditions

- Task 1 input actions exist.
- Task 3 exposes `evaluate_hit(side)` and group `"gameplay"`.

## Files and Contracts

- `scripts/core/input_manager.gd` — autoload `InputManager`.

Public API / data shape:

~~~
extends Node

signal left_pressed()
signal right_pressed()
signal left_released()
signal right_released()
signal hit_requested(side: String)

func request_hit(side: String) -> void
~~~

## Implementation Steps

1. Remove the `preload` of `gameplay.gd` and the `GameplayScript` type; it creates a fragile dependency.
2. In `_unhandled_input(event)`, check `event.is_action_pressed("left_action")` and `event.is_action_pressed("right_action")`; ignore `event.echo`.
3. On press, call `request_hit("left")` or `request_hit("right")` and emit the matching pressed signal.
4. On release, emit the matching released signal.
5. `request_hit(side)` finds the first node in group `"gameplay"`; if valid and has method `evaluate_hit`, call it with `side`; always emit `hit_requested(side)`.
6. Do not use raw `KEY_D`/`KEY_K`; the actions are rebindable in Phase 5.

## Acceptance Criteria

- [ ] Pressing D emits `left_pressed`, `hit_requested("left")`, and calls `evaluate_hit("left")` exactly once.
- [ ] Pressing K emits the right-side equivalents.
- [ ] Key repeat (`echo`) does not trigger extra hits.
- [ ] No gameplay node present → no crash.
- [ ] Rebinding `left_action` in InputMap changes the key without code changes.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/core/input_manager.gd
godot --headless --path . --quit-after 180
~~~

## Pitfalls

- Do not preload the gameplay script as a type; use a group lookup and `has_method`.
- Do not emit a hit on key release.
- Do not handle input in both `_input` and `_unhandled_input`; use one.

## Handoff

Phase 5 settings only needs to edit `InputMap` actions; no InputManager changes required.
