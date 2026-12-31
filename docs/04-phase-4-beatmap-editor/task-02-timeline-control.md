# Task 2 — Timeline Control

> **Phase:** Phase 4 — Beatmap Editor  
> **Status:** ✅ DONE  
> **Issue:** #78  
> **Branch:** `feature/p4-task2-timeline-control`  
> **Depends on:** Task 1  
> **Blocks:** Tasks 3–7

## Goal

Draw beats, notes, the playhead, and time labels on a zoomable, scrollable timeline, and translate mouse positions to chart time.

## Non-goals

- No note mutation; emit signals and let the editor decide.
- No audio playback; the editor owns the player.

## Preconditions

- Task 1 scene exists with a `TimelinePanel/TimelineControl` node.
- Read the timeline math in the Phase 4 README.

## Files and Contracts

- `scripts/ui/timeline_control.gd` — `extends Control`.

Public API / data shape:

~~~
extends Control

signal seek_requested(time_ms: float)
signal note_clicked(index: int)
signal note_drag_started(index: int)
signal note_dragged(index: int, time_ms: float)
signal note_drag_ended(index: int)

var px_per_ms: float = 0.1
var scroll_ms: float = 0.0
var playhead_ms: float = 0.0

const LANE_LEFT_Y: float = 40.0
const LANE_RIGHT_Y: float = 100.0
const NOTE_HALF_W: float = 7.0
const NOTE_HALF_H: float = 12.0

func set_data(notes: Array, beats_ms: Array, duration_ms: float) -> void
func set_playhead(time_ms: float) -> void
func set_scroll_ms(value: float) -> void
func set_zoom(new_px_per_ms: float, anchor_x: float) -> void
func time_to_x(time_ms: float) -> float
func x_to_time(x: float) -> float
func visible_duration_ms() -> float
~~~

## Implementation Steps

1. Implement `time_to_x`, `x_to_time`, and `visible_duration_ms` exactly as in the README.
2. In `_draw()`, fill the background, draw vertical beat lines, draw a horizontal lane line for each side, draw notes as small rectangles, and draw the playhead.
3. Left notes draw on `LANE_LEFT_Y` in red; right notes on `LANE_RIGHT_Y` in blue.
4. Draw time labels every 1 second at the top, formatted `mm:ss`.
5. `_gui_input(event)`: on left click, emit `seek_requested(x_to_time(event.position.x))`; on wheel, zoom around the cursor using `set_zoom`.
6. `set_zoom(new_px_per_ms, anchor_x)` keeps the time under `anchor_x` stable: `var t := x_to_time(anchor_x); px_per_ms = clampf(new_px_per_ms, 0.01, 2.0); scroll_ms = t - anchor_x / px_per_ms`.
7. `set_scroll_ms(value)` assigns `scroll_ms`, clamps it to `0..max(0, duration_ms - visible_duration_ms())`, and redraws. The editor's `HScrollBar.value_changed` calls this method.
8. Clamp `scroll_ms` after every zoom and data change.
9. Call `queue_redraw()` only when data, playhead, zoom, or scroll changes; do not redraw every frame.

## Acceptance Criteria

- [x] Beats and notes draw at the correct x for the current zoom and scroll.
- [x] Left and right notes are on separate lanes and colored correctly.
- [x] Clicking seeks to the clicked time.
- [x] Wheel zoom keeps the cursor time stable.
- [x] Scroll and zoom never produce negative or out-of-range times.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/timeline_control.gd
godot --headless --path . --quit-after 180
~~~

Verified 2026-12-31: check-only clean; `tools/tests/test_timeline_control.tscn` 30/30 (math, clamps, zoom anchoring, click-to-seek, wheel zoom, playhead, editor integration incl. end-to-end click→seek); Task 1 regression 72/72; `--quit-after 180` free of SCRIPT/Parse errors (only the pre-existing "1 resources still in use at exit" notice, present on clean main).

## Pitfalls

- Do not mix pixel offsets and millisecond offsets; all scroll state is milliseconds.
- Do not use `_process` to poll the playhead; the editor calls `set_playhead()`.
- `Control._gui_input` only fires when `mouse_filter` is `STOP`; set it in `_ready()`.

## Handoff

Tasks 3–7 connect these signals to editor mutations.
