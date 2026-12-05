# Task 3 — Hit Sparkles

> **Phase:** Phase 6 — Cat Theme & Polish  
> **Status:** ⬜ TODO  
> **Issue:** #95  
> **Branch:** `feature/p6-task3-hit-sparkles`  
> **Depends on:** Tasks 1–2, Phase 2 Task 4  
> **Blocks:** None

## Goal

Add a short cat-themed sparkle burst at the hit zone on successful hits, colored by side.

## Non-goals

- No GPU particle system; use `CPUParticles2D`.
- No particle textures; use the default point/star look.

## Preconditions

- Gameplay has an `Effects` node and spawns hit effects.
- Hit zone is `(280, 360)`.

## Files and Contracts

- `scenes/hit_sparkle.tscn` — `CPUParticles2D` root with `hit_sparkle.gd`.
- `scripts/gameplay/hit_sparkle.gd`.
- `scripts/gameplay/gameplay.gd` — spawn on hit.

Public API / data shape:

~~~
extends CPUParticles2D

func setup(side: String) -> void:
    one_shot = true
    emitting = false
    amount = 7
    lifetime = 0.35
    explosiveness = 1.0
    direction = Vector2(0, -1)
    spread = 180.0
    initial_velocity_min = 80.0
    initial_velocity_max = 160.0
    gravity = Vector2(0, 240)
    scale_amount_min = 1.0
    scale_amount_max = 2.0
    color = Color(0.90, 0.20, 0.20) if side == "left" else Color(0.20, 0.40, 0.90)
    emitting = true
~~~

## Implementation Steps

1. Create the scene with a `CPUParticles2D` root and attach `hit_sparkle.gd`.
2. In `_ready()`, connect `finished` to `queue_free`.
3. In `setup(side)`, configure the particle properties and start emission.
4. Spawn under `Effects` at `GameConstants.HIT_ZONE_POSITION`; set `z_index` above the drum but below the HUD.
5. Spawn only on successful hits, never on miss or ignored input.
6. Limit to one sparkle per note; do not spawn per frame.
7. If `finished` does not fire on a platform, add a `SceneTreeTimer` fallback that frees the node after `lifetime + 0.5` s.

## Acceptance Criteria

- [ ] A 5–8 particle burst appears on each successful hit.
- [ ] Left is red; right is blue.
- [ ] The burst disappears within 0.5 s.
- [ ] 100 consecutive hits leave no orphan sparkle nodes.
- [ ] No sparkle on miss.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/gameplay/hit_sparkle.gd
godot --headless --path . --quit-after 300
~~~

## Pitfalls

- Do not forget to free the node; particles do not free themselves.
- Do not set `emitting = true` before configuring the particle properties.
- Do not spawn at the note's current x; spawn at the hit zone.

## Handoff

Phase 6 Task 11 checks orphan counts after a long run.
