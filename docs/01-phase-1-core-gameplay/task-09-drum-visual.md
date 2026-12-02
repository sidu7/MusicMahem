# Task 9 — Placeholder Drum Visual

> **Phase:** Phase 1 — Core Gameplay  
> **Status:** 🟡 PARTIAL — colors reversed (R4)  
> **Issue:** #60  
> **Branch:** `feature/p1-task9-drum-visual`  
> **Depends on:** Task 1  
> **Blocks:** Task 8, Phase 2 Task 3, Phase 6 Task 1

## Goal

Draw a simple two-zone drum: red left half for LEFT, blue right half for RIGHT, with a rim and center knot.

## Non-goals

- No cat face; Phase 6.
- No hit animation; Phase 2 Task 3.

## Preconditions

- Task 1 complete.
- Read the drum section of `docs/00-project-contracts.md`.

## Files and Contracts

- `scripts/ui/drum_visual.gd` — `extends Node2D`.
- `scenes/drum.tscn` — root with the script.

Public API / data shape:

~~~
extends Node2D

@export var drum_radius: float = 90.0
@export var left_color: Color = Color(0.90, 0.20, 0.20)
@export var right_color: Color = Color(0.20, 0.40, 0.90)
@export var rim_color: Color = Color(0.85, 0.75, 0.50)
~~~

## Implementation Steps

1. Keep the procedural `_draw()` approach; no external textures.
2. Draw the full body circle, then the left half red and the right half blue.
3. Draw a rim ring and a small center knot.
4. Set the default radius to 90 px.
5. Create `drum.tscn` with the root script attached.
6. Place the drum at `(280, 360)` in the gameplay builder.

## Acceptance Criteria

- [ ] Left half is red; right half is blue.
- [ ] Drum is centered at `(280, 360)` in gameplay.
- [ ] Drum renders without errors at 1280×720.
- [ ] Drum can be resized via `drum_radius`.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/drum_visual.gd
godot --headless --path . -s res://tools/builders/drum_builder.gd
~~~

## Pitfalls

- Do not swap left/right colors; left = red, right = blue.
- Do not draw a full red circle and then a blue half; draw each half explicitly.

## Handoff

Phase 2 Task 3 adds `flash(side)`; Phase 6 Task 1 adds the cat face.
