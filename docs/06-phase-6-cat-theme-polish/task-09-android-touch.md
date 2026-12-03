# Task 9 — Android Touch Input

> **Phase:** Phase 6 — Cat Theme & Polish  
> **Status:** ⬜ TODO  
> **Issue:** #101  
> **Branch:** `feature/p6-task9-android-touch`  
> **Depends on:** Phase 1 Task 4, Task 1  
> **Blocks:** Task 10

## Goal

Route screen touches to left/right hits with multi-touch support and no artificial delay.

## Non-goals

- No gesture recognition.
- No on-screen button widgets; the drum halves are the hit zones.

## Preconditions

- `InputManager.request_hit(side)` works.
- Viewport is 1280×720 with `canvas_items` stretch.

## Files and Contracts

- `scripts/core/input_manager.gd` — touch handling.
- `project.godot` — `input_devices/pointing/emulate_touch_from_mouse=true` for desktop testing.

Public API / data shape:

~~~
var touch_enabled: bool = true
var _touch_side_by_index: Dictionary = {}

func _handle_touch(event: InputEventScreenTouch) -> void:
    if not touch_enabled:
        return
    if event.pressed:
        var side: String = "left" if event.position.x < 640.0 else "right"
        if _touch_side_by_index.has(event.index):
            return
        _touch_side_by_index[event.index] = side
        request_hit(side)
    else:
        if not _touch_side_by_index.has(event.index):
            return
        var side: String = _touch_side_by_index[event.index]
        _touch_side_by_index.erase(event.index)
        if side == "left":
            left_released.emit()
        else:
            right_released.emit()
~~~

## Implementation Steps

1. In `_unhandled_input`, handle `InputEventScreenTouch` before keyboard checks.
2. Use the viewport width, not a hardcoded 640, in production: `get_viewport().get_visible_rect().size.x * 0.5`.
3. Track each finger by `event.index`; do not use a single `_touch_active` flag.
4. On press, call `request_hit(side)` immediately; do not wait for a release or a timer.
5. On release, emit the matching released signal and clear the index.
6. Ignore `InputEventScreenDrag`.
7. Enable `emulate_touch_from_mouse` for desktop testing; document how to disable it for release.
8. Ensure two simultaneous touches (one per side) each produce one hit.

## Acceptance Criteria

- [ ] Tapping the left half hits left; the right half hits right.
- [ ] Two-finger doubles hit both sides.
- [ ] No 50 ms delay or press-and-hold requirement.
- [ ] Releasing one finger does not affect the other.
- [ ] Desktop mouse emulation works when enabled.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/core/input_manager.gd
godot --headless --path . --quit-after 180
~~~

## Pitfalls

- Do not use `event.position` without accounting for stretch; use the viewport rect.
- Do not debounce by time; debounce by touch index.
- Do not handle touch in both `_input` and `_unhandled_input`.

## Handoff

Task 10 verifies touch in the Android build.
