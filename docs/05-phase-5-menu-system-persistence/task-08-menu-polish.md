# Task 8 — Menu Polish

> **Phase:** Phase 5 — Menu System & Persistence  
> **Status:** ⬜ TODO  
> **Issue:** #92  
> **Branch:** `feature/p5-task8-menu-polish`  
> **Depends on:** Tasks 1–7  
> **Blocks:** Phase 6

## Goal

Give every menu button a consistent hover/press animation without duplicating code.

## Non-goals

- No particle effects.
- No sound effects; Phase 6.

## Preconditions

- All menu scenes exist.

## Files and Contracts

- `scripts/ui/ui_button_anim.gd` — `class_name UIButtonAnim extends Button`.
- All menu scenes — attach the script to buttons or set it in the builders.

Public API / data shape:

~~~
class_name UIButtonAnim
extends Button

@export var hover_scale: float = 1.05
@export var press_scale: float = 0.97
@export var duration: float = 0.08

var _tween: Tween

func _ready() -> void
func _animate_to(target_scale: float, target_modulate: Color) -> void
~~~

## Implementation Steps

1. In `_ready()`, set `pivot_offset = size * 0.5` and connect `mouse_entered`, `mouse_exited`, `button_down`, `button_up`, and `focus_entered`/`focus_exited`.
2. Hover/focus: scale to `hover_scale` and lighten `modulate` slightly.
3. Press: scale to `press_scale`.
4. Release/exit: scale back to 1.0 and restore `modulate`.
5. Kill the previous tween before starting a new one.
6. Recompute `pivot_offset` on `resized`.
7. Apply the script to every menu button through the builders; do not hand-edit each `.tscn`.

## Acceptance Criteria

- [ ] Every menu button animates on hover and press.
- [ ] Keyboard focus produces the same highlight as hover.
- [ ] Animations do not stack or leave a button scaled.
- [ ] No layout shift or clipping when scaled.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/ui_button_anim.gd
godot --headless --path . --quit-after 180
~~~

## Pitfalls

- Do not animate `scale` on a Control inside a container without setting `pivot_offset`; it scales from the top-left.
- Do not create a tween every frame.
- Do not attach the script to non-Button nodes.

## Handoff

Phase 6 reuses this script for the new cat-themed menus.
