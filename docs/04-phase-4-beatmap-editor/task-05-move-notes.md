# Task 5 — Move Notes

> **Phase:** Phase 4 — Beatmap Editor  
> **Status:** ⬜ TODO  
> **Issue:** #81  
> **Branch:** `feature/p4-task5-move-notes`  
> **Depends on:** Tasks 2, 4  
> **Blocks:** Task 8

## Goal

Drag a note horizontally to change its time, snap on release, and commit with undo.

## Non-goals

- No vertical dragging between sides.
- No multi-note drag.

## Preconditions

- Timeline emits `note_drag_started`, `note_dragged`, `note_drag_ended`.

## Files and Contracts

- `scripts/ui/beatmap_editor.gd` — drag state and commit.
- `scripts/ui/timeline_control.gd` — drag detection.

Public API / data shape:

~~~
var _drag_index: int = -1
var _drag_start_time: int = 0
var _drag_preview_ms: float = 0.0

func move_note(index: int, new_time_ms: float) -> bool:
    if beatmap == null or index < 0 or index >= beatmap.notes.size():
        return false
    var t: int = int(round(new_time_ms))
    if snap_enabled:
        t = _snap_time(t)
    t = clampi(t, 0, beatmap.duration_ms())
    var side: String = beatmap.notes[index]["side"]
    if _note_exists(t, side, index):
        _status("A %s note already exists at %d ms" % [side, t])
        return false
    push_undo()
    beatmap.notes[index]["time"] = t
    beatmap.sort_notes()
    timeline.set_data(beatmap.notes, beats_ms, beatmap.duration_ms())
    beatmap_changed.emit()
    return true
~~~

## Implementation Steps

1. On `note_drag_started(index)`, store `_drag_index`, `_drag_start_time`, and set `selected_index = index`.
2. On `note_dragged(index, time_ms)`, update a preview value and redraw the note at the preview x; do not mutate `beatmap.notes` yet.
3. On `note_drag_ended(index)`, call `move_note(index, _drag_preview_ms)` and clear the drag state.
4. In `timeline_control.gd`, start a drag when the mouse moves more than 3 px with the left button held after pressing a note.
5. Clamp the drag time to `0..duration_ms` and show a vertical snap guide when snapping is enabled.
6. After the move, re-resolve `selected_index` by searching for the same `(time, side)`.

## Acceptance Criteria

- [ ] Dragging a note changes its time and keeps it on the same lane.
- [ ] Snap applies on release, not during the drag.
- [ ] A move onto an existing `(time, side)` is rejected with a message.
- [ ] Undo restores the original time.
- [ ] Dragging outside the timeline clamps to a valid time.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/beatmap_editor.gd
godot --headless --path . --quit-after 180
~~~

## Pitfalls

- Do not mutate the note on every mouse-move event; commit once on release.
- Do not sort during the drag; sorting invalidates the dragged index.
- Do not convert pixels to time with a stale `px_per_ms`; read it from the timeline.

## Handoff

Task 8 saves the moved notes.
