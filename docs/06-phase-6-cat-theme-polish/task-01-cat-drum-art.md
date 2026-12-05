# Task 1 — Cat-Themed Drum Art

> **Phase:** Phase 6 — Cat Theme & Polish  
> **Status:** ⬜ TODO  
> **Issue:** #93  
> **Branch:** `feature/p6-task1-cat-drum-art`  
> **Depends on:** Phase 5 complete, Phase 2 Task 3  
> **Blocks:** Tasks 3, 5

## Goal

Turn the two-zone drum into a procedural cat face with ears, eyes, a mouth, whiskers, blinking, and hit reactions, while keeping left = red and right = blue.

## Non-goals

- No external sprite sheets.
- No animation rig; all drawing is `_draw()`-based.
- Do not change the hit zone from `(280, 360)`.

## Preconditions

- `drum_visual.gd` already draws two halves and implements `flash(side)`.
- `scenes/drum.tscn` exists and is instanced in gameplay.

## Files and Contracts

- `scripts/ui/drum_visual.gd` — extend the procedural drawing.
- `scenes/drum.tscn` — no structural change; rebuild only if needed.
- `scripts/gameplay/gameplay.gd` — set expressions on hit/miss.

Public API / data shape:

~~~
extends Node2D

enum Expression { IDLE, HAPPY, SAD }

@export var drum_radius: float = 90.0
@export var left_color: Color = Color(0.90, 0.20, 0.20)
@export var right_color: Color = Color(0.20, 0.40, 0.90)
@export var outline_color: Color = Color(0.23, 0.16, 0.13)
@export var fur_color: Color = Color(0.91, 0.63, 0.36)

var expression: Expression = Expression.IDLE

func set_expression(value: Expression, hold_seconds: float = 0.4) -> void
func flash(side: String) -> void
func _draw() -> void
~~~

## Implementation Steps

1. Keep the existing body circle and red/blue halves; they are the gameplay-readable zones.
2. Draw two triangular ears above the body using `draw_colored_polygon`; fill them with `fur_color` and outline with `outline_color`.
3. Draw the left eye on the red half and the right eye on the blue half using `draw_circle`; pupils are dark ellipses or smaller circles.
4. Draw a mouth at the center: a small `draw_arc` for IDLE, an upward arc for HAPPY, and a downward arc for SAD.
5. Draw three whiskers per side with `draw_line`, using `outline_color`.
6. Draw a rim ring with `draw_arc` and a center knot with `draw_circle`.
7. Blink: a timer picks a random interval in `3.0..8.0` seconds; while blinking, draw the eyes as horizontal lines for `0.12` s.
8. `set_expression(value, hold_seconds)` sets the expression and starts a one-shot timer that returns to IDLE; kill the previous timer first.
9. In gameplay, call `drum.set_expression(Expression.HAPPY)` on perfect, `Expression.HAPPY` on good, and `Expression.SAD` on miss; do not call it every frame.
10. Keep `flash(side)` and its color lerp; the cat face must not hide the flash.

## Acceptance Criteria

- [ ] The drum reads as a cat face at 1280×720.
- [ ] Left half is red, right half is blue.
- [ ] Eyes blink every 3–8 seconds.
- [ ] Perfect/Good show a happy mouth; miss shows a sad mouth and returns to idle.
- [ ] `flash(side)` still highlights only the correct half.
- [ ] No external texture is required.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/drum_visual.gd
godot --headless --path . --quit-after 300
~~~

## Pitfalls

- Do not draw the cat over the whole drum in one color; the red/blue halves must stay visible.
- Do not allocate new `PackedVector2Array` objects in `_process`; build polygons in `_draw()` or cache them.
- Do not use `queue_redraw()` every frame unless a blink/flash is active.

## Handoff

Tasks 3 and 5 reuse the expression and flash API.
