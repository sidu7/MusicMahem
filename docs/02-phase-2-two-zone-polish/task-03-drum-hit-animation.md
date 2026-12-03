# Task 3 — Drum Hit Animation

> **Phase:** Phase 2 — Two-Zone Polish  
> **Status:** ⬜ TODO  
> **Issue:** #64  
> **Branch:** `feature/p2-task3-drum-hit-animation`  
> **Depends on:** Phase 1 Task 9, Task 2  
> **Blocks:** Task 4

## Goal

Make the correct drum half flash and pulse when a note is hit.

## Non-goals

- No cat face; Phase 6.
- No hit ring; Task 4.

## Preconditions

- `drum_visual.gd` draws left red / right blue.
- Gameplay emits `note_judged(kind)` or notes emit `hit_emitted(note)`.

## Files and Contracts

- `scripts/ui/drum_visual.gd` — add `flash(side)` and a pulse.
- `scripts/gameplay/gameplay.gd` — call `drum.flash(side)` on hit.

Public API / data shape:

~~~
extends Node2D

signal drum_hit(side: String)

var _left_flash: float = 0.0
var _right_flash: float = 0.0

func flash(side: String) -> void:
    if side == "left":
        _left_flash = 1.0
    else:
        _right_flash = 1.0
    drum_hit.emit(side)
    queue_redraw()

func _process(delta: float) -> void:
    _left_flash = maxf(0.0, _left_flash - delta / 0.15)
    _right_flash = maxf(0.0, _right_flash - delta / 0.15)
    queue_redraw()
~~~

## Implementation Steps

1. Add flash values for each side and decay them in `_process`.
2. In `_draw()`, lerp each half's color toward white by its flash value.
3. Add a short scale pulse on the drum node: 1.0 → 1.06 → 1.0 over 0.15 s using a Tween; kill the previous tween on a new hit.
4. In `gameplay.gd`, connect each note's `hit_emitted` to a handler that calls `drum.flash(note.side)`.
5. Do not flash on miss.

## Acceptance Criteria

- [ ] Left hit flashes the red half; right hit flashes the blue half.
- [ ] The flash decays within 0.15 s.
- [ ] Rapid hits restart the animation without stacking tweens.
- [ ] Miss does not flash.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/drum_visual.gd
godot --headless --path . --quit-after 300
~~~

## Pitfalls

- Do not use `modulate` on the whole drum; that flashes both halves.
- Do not create a new Tween every frame; only on hit.

## Handoff

Phase 6 Task 1 reuses `flash(side)` for the cat ears/face.
