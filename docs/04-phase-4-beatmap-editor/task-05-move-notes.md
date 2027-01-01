# Task 5 — Move Notes

> **Phase:** Phase 4 — Beatmap Editor  
> **Status:** ✅ DONE  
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

- [x] Dragging a note changes its time and keeps it on the same lane.
- [x] Snap applies on release, not during the drag. *(The `_snap_time()` hook runs on release in `move_note()`; the magnet logic is Task 6's — see Deviations.)*
- [x] A move onto an existing `(time, side)` is rejected with a message.
- [x] Undo restores the original time.
- [x] Dragging outside the timeline clamps to a valid time.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/beatmap_editor.gd
godot --headless --path . --quit-after 180
~~~

Verified 2027-01-01: `tools/tests/test_move_notes.tscn` 52/52 (press tracks the note and still fires the Task 2/4 seek+select contracts; 3 px threshold gates drag start; preview mutates nothing and emits nothing; release commits once through `move_note()` keeping the same lane and re-sorting; a move onto an existing `(time, side)` is rejected with a status message, pushes no undo, and keeps the drag-start selection; undo restores the original time; drags clamp to 0 and `duration_ms` on both ends; `selected_index` re-resolves on forward and backward index shifts; sub-threshold presses select without moving and empty-space gestures never start a drag). Task 1 regression 72/72; Task 2 regression 30/30; Task 3 regression 33/33; Task 4 regression 50/50; `--quit-after 180` free of SCRIPT/Parse errors (only the pre-existing "1 resources still in use at exit" notice, reproduced on a stash of the Task 5 changes).

Note: `--check-only -s res://scripts/ui/beatmap_editor.gd` reports the pre-existing "Identifier not found: GameSession" — autoload identifiers do not resolve in `-s` mode (the file references GameSession since Task 1). Compilation is proven by the main-scene suite runs above, where the editor script loads and executes.

Deviations from the API sketch above:

- `_has_note(note_time, side, except_index)` is used instead of the sketch's `_note_exists()` — it is the existing duplicate-check helper (`add_note()` uses it too) with identical semantics.
- Refresh is routed through the existing `_refresh_after_mutation()` choke point instead of calling `timeline.set_data()` + `beatmap_changed.emit()` directly (same deviation as Task 4): one mutation path for add/move/undo/delete, selection cleared, timeline refreshed, `beatmap_changed` emitted.
- Negative/NaN times are rejected **before** the clamp (the timeline clamps drag positions itself, so drags still land at 0 on the left edge); a direct `move_note()` call with a negative time stays rejected, as pinned by `test_beatmap_editor_logic`.
- Selection re-resolve (step 6) lives inside `move_note()` and only runs for drag commits (`index == _drag_index`): direct `move_note()` calls keep Task 4's cleared-selection behaviour.
- The snap hook (`if snap_enabled: _snap_time(...)`) runs on release as specified, but `_snap_time()` is still the identity placeholder — the magnet logic is Task 6's.

## Pitfalls

- Do not mutate the note on every mouse-move event; commit once on release.
- Do not sort during the drag; sorting invalidates the dragged index.
- Do not convert pixels to time with a stale `px_per_ms`; read it from the timeline.

## Handoff

Task 8 saves the moved notes.
