# Task 6 — Snap to Beat

> **Phase:** Phase 4 — Beatmap Editor  
> **Status:** ⬜ TODO  
> **Issue:** #82  
> **Branch:** `feature/p4-task6-snap-to-beat`  
> **Depends on:** Task 2  
> **Blocks:** Tasks 3, 5, 8

## Goal

Add a snap toggle that magnetizes note times to the nearest detected beat within a millisecond threshold.

## Non-goals

- No sub-beat subdivisions; snap to detected beats only.
- No tempo map editing.

## Preconditions

- Editor has `beats_ms`.
- Timeline can draw a snap guide.

## Files and Contracts

- `scripts/ui/beatmap_editor.gd` — `snap_enabled`, `_snap_time()`.
- `scripts/ui/timeline_control.gd` — snap guide drawing.

Public API / data shape:

~~~
const SNAP_THRESHOLD_MS: float = 80.0

var snap_enabled: bool = true

func _snap_time(time_ms: int) -> int:
    if not snap_enabled or beats_ms.is_empty():
        return time_ms
    var best: int = time_ms
    var best_delta: float = INF
    for beat in beats_ms:
        var d: float = absf(float(beat) - float(time_ms))
        if d < best_delta:
            best_delta = d
            best = int(beat)
    if best_delta <= SNAP_THRESHOLD_MS:
        return best
    return time_ms
~~~

## Implementation Steps

1. Add a `SnapCheck` CheckBox to the editor's playback bar; bind `toggled` to `snap_enabled`.
2. Default `snap_enabled = true`.
3. Implement `_snap_time()` exactly as above; it is the only snap function.
4. Call `_snap_time()` from `add_note()` and `move_note()`.
5. While dragging with snap on, draw a vertical guide at the nearest beat if within the threshold.
6. Persist the toggle for the session in `GameSession.editor_snap_enabled` (add the field in Task 1).
7. If `beats_ms` is empty, snapping is a no-op and the checkbox is disabled with a tooltip.

## Acceptance Criteria

- [ ] Snap on: a note at 1040 ms with a beat at 1000 ms is stored at 1000 ms.
- [ ] Snap on: a note at 1120 ms with a beat at 1000 ms stays at 1120 ms (outside 80 ms).
- [ ] Snap off: times are unchanged.
- [ ] The toggle survives a scene reload within the session.
- [ ] No beats → no crash and no snapping.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/beatmap_editor.gd
godot --headless --path . --quit-after 180
~~~

## Pitfalls

- Do not compare pixels to a millisecond threshold.
- Do not snap to the playhead; snap to `beats_ms`.
- Do not snap after the note is already committed; snap before storing.

## Handoff

Task 8 saves snapped times; Task 9 regenerates using the same beats.
