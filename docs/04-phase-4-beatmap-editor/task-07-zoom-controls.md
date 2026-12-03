# Task 7 — Zoom Controls

> **Phase:** Phase 4 — Beatmap Editor  
> **Status:** ⬜ TODO  
> **Issue:** #83  
> **Branch:** `feature/p4-task7-zoom-controls`  
> **Depends on:** Task 2  
> **Blocks:** Task 8

## Goal

Add zoom in/out buttons and mouse-wheel zoom with a visible percentage and stable cursor time.

## Non-goals

- No vertical zoom.
- No zoom presets.

## Preconditions

- Timeline has `set_zoom(new_px_per_ms, anchor_x)`.

## Files and Contracts

- `scripts/ui/beatmap_editor.gd` — zoom buttons and label.
- `scripts/ui/timeline_control.gd` — wheel handling.

Public API / data shape:

~~~
const ZOOM_MIN: float = 0.01
const ZOOM_MAX: float = 2.0
const ZOOM_STEP: float = 1.5

func zoom_by(factor: float, anchor_x: float = -1.0) -> void:
    if anchor_x < 0.0:
        anchor_x = timeline.size.x * 0.5
    timeline.set_zoom(clampf(timeline.px_per_ms * factor, ZOOM_MIN, ZOOM_MAX), anchor_x)
    _update_zoom_label()
~~~

## Implementation Steps

1. Wire `ZoomInButton` to `zoom_by(ZOOM_STEP)` and `ZoomOutButton` to `zoom_by(1.0 / ZOOM_STEP)`.
2. Handle `MOUSE_BUTTON_WHEEL_UP`/`DOWN` in the timeline and call `set_zoom` around the cursor.
3. Display `%d%%` in `ZoomLabel`, where 100% is the default `0.1 px/ms`.
4. Clamp `px_per_ms` to `0.01..2.0`.
5. After zooming, clamp `scroll_ms` and redraw.
6. Keep the playhead visible: if it is off-screen after zoom, scroll to center it.

## Acceptance Criteria

- [ ] Buttons and wheel change the zoom smoothly.
- [ ] Zoom is clamped to 10%–2000% of the default scale.
- [ ] The time under the cursor stays stable during wheel zoom.
- [ ] The label matches the current scale.
- [ ] No note position jumps when zooming.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/beatmap_editor.gd
godot --headless --path . --quit-after 180
~~~

## Pitfalls

- Do not multiply `scroll_ms` by the zoom factor; recompute it from the anchor time.
- Do not zoom around `0` when the mouse is over the timeline; use the event x.

## Handoff

Task 8 saves the chart; zoom is view-only and is not persisted.
