# Task 4 — Hit Effect (Expanding Ring)

> **Phase:** Phase 2 — Two-Zone Polish  
> **Status:** ⬜ TODO  
> **Issue:** #65  
> **Branch:** `feature/p2-task4-hit-effect`  
> **Depends on:** Tasks 1–3  
> **Blocks:** Phase 6 Task 3

## Goal

Spawn a short expanding ring at the hit zone on every successful hit.

## Non-goals

- No particles; Phase 6.

## Preconditions

- `Effects` node exists in the gameplay scene.
- Drum/hit zone is at `(280, 360)`.

## Files and Contracts

- `scenes/hit_effect.tscn` — root `Node2D` with `hit_effect.gd`.
- `scripts/gameplay/hit_effect.gd`.

Public API / data shape:

~~~
extends Node2D

@export var start_radius: float = 8.0
@export var end_radius: float = 60.0
@export var duration: float = 0.4

func setup(side: String) -> void
func _draw() -> void
~~~

## Implementation Steps

1. Create `hit_effect.gd` with `_draw()` drawing a ring (`draw_arc`) at `start_radius`.
2. `setup(side)` sets the color: red for left, blue for right.
3. On `_ready()`, tween a `radius` property from start to end and `modulate.a` from 1 to 0 over `duration`.
4. On tween finish, `queue_free()`.
5. In gameplay, on `hit_emitted(note)`, instantiate the scene under `Effects` at `GameConstants.HIT_ZONE_POSITION`, call `setup(note.side)`.

## Acceptance Criteria

- [ ] A ring expands and fades on each hit.
- [ ] Left is red; right is blue.
- [ ] Effect frees itself; no node leak after 100 hits.
- [ ] Effect appears at the hit zone, not at the note's current position.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/gameplay/hit_effect.gd
godot --headless --path . --quit-after 300
~~~

## Pitfalls

- Do not forget `queue_free()`; effects accumulate.
- Do not use a `ColorRect` if you need a ring; `draw_arc` is simpler.

## Handoff

Phase 6 Task 3 replaces the ring with sparkles but keeps the spawn point/color contract.
