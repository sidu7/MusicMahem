# Task 6 — Cat Room Background

> **Phase:** Phase 6 — Cat Theme & Polish  
> **Status:** ⬜ TODO  
> **Issue:** #98  
> **Branch:** `feature/p6-task6-cat-room-background`  
> **Depends on:** Phase 5  
> **Blocks:** Task 11

## Goal

Draw a dim, cozy cat room behind the lane: wall, floor, window with moonlight, shelf, poster, and cat bed, without reducing note readability.

## Non-goals

- No parallax or animated background.
- No external art assets.

## Preconditions

- Gameplay has a `Background` node behind the lane.

## Files and Contracts

- `scenes/cat_room_background.tscn` — `Node2D` root with script.
- `scripts/ui/cat_room_background.gd` — procedural drawing.
- `tools/builders/gameplay_builder.gd` — instance it as the first child.

Public API / data shape:

~~~
extends Node2D

@export var wall_color: Color = Color(0.17, 0.13, 0.25)
@export var floor_color: Color = Color(0.23, 0.16, 0.13)
@export var accent_color: Color = Color(1.00, 0.95, 0.84)

func _draw() -> void
~~~

## Implementation Steps

1. Draw the wall as a full-viewport rectangle in `wall_color`.
2. Draw the floor as the bottom 25% in `floor_color`.
3. Draw a window on the left with a moon circle and two window panes; use low-contrast colors.
4. Draw a shelf with 3–4 simple book rectangles on the right.
5. Draw a framed cat poster above the shelf.
6. Draw a cat bed in the bottom-right corner as two overlapping ellipses.
7. Keep all background colors below 35% brightness; do not use the note red/blue.
8. Instance the scene as the first child of `Gameplay` so it renders behind `LaneContainer`, `Drum`, and notes.
9. Handle viewport resize by reading `get_viewport_rect().size` in `_draw()` and calling `queue_redraw()` on `resized`.

## Acceptance Criteria

- [ ] The background reads as a cat room at 1280×720.
- [ ] Notes, drum, and HUD remain clearly readable.
- [ ] No background element overlaps the hit zone with high contrast.
- [ ] Resizing the window does not leave unpainted areas.
- [ ] No textures required.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/cat_room_background.gd
godot --headless --path . -s res://tools/builders/gameplay_builder.gd
godot --headless --path . --quit-after 180
~~~

## Pitfalls

- Do not put the background above the lane in the scene tree; sibling order and `z_index` matter.
- Do not use saturated red/blue; it competes with notes.
- Do not redraw every frame; the background is static.

## Handoff

Task 11 checks readability and frame time.
