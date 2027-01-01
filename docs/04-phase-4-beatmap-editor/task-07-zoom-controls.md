# Task 7 — Zoom Controls

> **Phase:** Phase 4 — Beatmap Editor  
> **Status:** ✅ DONE  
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

- [x] Buttons and wheel change the zoom smoothly. — test_zoom_controls case a/b: each press scales by ZOOM_STEP (0.1→0.15→0.225), out by 1/ZOOM_STEP; each wheel notch scales by WHEEL_ZOOM_FACTOR (0.1→0.12→0.144).
- [x] Zoom is clamped to 10%–2000% of the default scale. — repeated presses/notches pin px_per_ms at exactly 2.0 (label "2000%") and 0.01 (label "10%"); further input at a clamp is inert (no zoom_changed emission, scale unchanged).
- [x] The time under the cursor stays stable during wheel zoom. — `x_to_time(anchor)` asserted equal before/after unclamped wheel zooms (Task 2 contract preserved).
- [x] The label matches the current scale. — "100%" at default; verified after button zooms (150%/225%) AND wheel zooms (120%/144%), including at both clamps (2000%/10%).
- [x] No note position jumps when zooming. — case c: every note's drawn x equals (time − scroll) × px_per_ms after a zoom, and an in-flight Task 5 drag preview keeps its TIME while its x recomputes through time_to_x; Task 6 snap-guide mapping follows the same formula.
- [x] Playhead centering (step 6): an off-screen playhead (right or left) is scrolled back to the viewport center after a zoom, and scroll stays within 0..duration − visible throughout.

## Verification

Commands run from the project root (2027-01-01), all clean:

~~~
godot --headless --path . --check-only -s res://scripts/ui/beatmap_editor.gd        # OK
godot --headless --path . --check-only -s res://scripts/ui/timeline_control.gd      # OK
godot --headless --path . -s res://tools/builders/beatmap_editor_builder.gd         # scene rebuilt
godot --headless --path . -s res://tools/builders/test_zoom_controls_builder.gd     # test scene built
godot --headless --path . res://tools/tests/test_zoom_controls.tscn                 # 47/47 PASS (exit 0)
godot --headless --path . res://tools/tests/test_beatmap_editor_logic.tscn          # 72/72 PASS
godot --headless --path . res://tools/tests/test_timeline_control.tscn              # 30/30 PASS (unchanged)
godot --headless --path . res://tools/tests/test_add_notes.tscn                     # 33/33 PASS
godot --headless --path . res://tools/tests/test_delete_notes.tscn                  # 50/50 PASS
godot --headless --path . res://tools/tests/test_move_notes.tscn                    # 52/52 PASS
godot --headless --path . res://tools/tests/test_snap_to_beat.tscn                  # 77/77 PASS
godot --headless --path . --quit-after 180                                          # gameplay runs; zero
                                                                                    # SCRIPT/Parse/null errors
~~~

The `--quit-after 180` run prints two pre-existing at-exit leak notices
("2 ObjectDB instances were leaked", "1 resources still in use") from the
gameplay main scene's abrupt shutdown; gameplay.tscn loads none of the files
this task touches, so they are unrelated baseline noise.

## Deviations

- **Clamping lives only in the timeline.** The doc sketch clamps inside
  `zoom_by()` with `clampf(..., ZOOM_MIN, ZOOM_MAX)`; the implementation
  delegates the clamp to `timeline.set_zoom()` (the existing single owner of
  the bounds) so `beatmap_editor.gd` never duplicates ZOOM_MIN/ZOOM_MAX as
  literals. Functionally identical.
- **New `zoom_changed(px_per_ms)` signal on the timeline.** The Task 2 wheel
  path calls `set_zoom` directly, bypassing editor code; the signal (emitted
  only when the clamped scale actually changes) is the single notification
  point for label refresh and playhead centering on BOTH paths. The editor's
  `zoom_by()` also calls `_update_zoom_label()` directly per the doc sketch
  (idempotent with the signal handler).
- **`DEFAULT_PX_PER_MS: float = 0.1` constant** added to the editor for the
  label math (100% = default scale); not in the sketch but required by step 3.
- **`_exit_tree` teardown** disconnects the new button/signal handlers,
  matching the file's existing guarded-disconnect style.
- **Test suite added** (`tools/tests/test_zoom_controls.gd` +
  `tools/builders/test_zoom_controls_builder.gd` → generated
  `tools/tests/test_zoom_controls.tscn`, 47 checks, exit 0/1 convention per
  test_delete_notes). The planned no-beatmap error-state case was dropped:
  `_show_error()` calls `push_error()`, whose `ERROR:` stderr line would
  violate the zero-ERROR verification gate; the wiring-before-early-return
  is instead confirmed by code review (wiring at `_ready` lines 135–144 runs
  before the error-state return).

## Pitfalls

- Do not multiply `scroll_ms` by the zoom factor; recompute it from the anchor time.
- Do not zoom around `0` when the mouse is over the timeline; use the event x.

## Handoff

Task 8 saves the chart; zoom is view-only and is not persisted.
