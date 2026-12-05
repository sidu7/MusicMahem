# Task 3 — Add Notes

> **Phase:** Phase 4 — Beatmap Editor  
> **Status:** ⬜ TODO  
> **Issue:** #79  
> **Branch:** `feature/p4-task3-add-notes`  
> **Depends on:** Tasks 1–2  
> **Blocks:** Task 8

## Goal

Insert a LEFT or RIGHT note at the current playhead, with snapping and duplicate protection.

## Non-goals

- No drag placement; Task 5.
- No batch paste.

## Preconditions

- Editor `add_note(side, time_ms)` exists.
- Timeline exposes `playhead_ms`.

## Files and Contracts

- `scripts/ui/beatmap_editor.gd` — `add_note()` and button wiring.
- `scripts/ui/timeline_control.gd` — optional click-to-add preview.

Public API / data shape:

~~~
func add_note(side: String, time_ms: float) -> bool:
    if beatmap == null:
        return false
    if side != "left" and side != "right":
        return false
    var t: int = int(round(time_ms))
    if snap_enabled:
        t = _snap_time(t)
    t = clampi(t, 0, beatmap.duration_ms())
    if _note_exists(t, side):
        _status("A %s note already exists at %d ms" % [side, t])
        return false
    push_undo()
    beatmap.notes.append({"time": t, "side": side})
    beatmap.sort_notes()
    timeline.set_data(beatmap.notes, beats_ms, beatmap.duration_ms())
    beatmap_changed.emit()
    return true
~~~

## Implementation Steps

1. Wire `AddLeftButton` to `add_note("left", playhead_ms)` and `AddRightButton` to `add_note("right", playhead_ms)`.
2. Bind `A` to add left and `L` to add right in `_unhandled_input`, but ignore the keys while a text field has focus.
3. Apply `_snap_time()` when snap is enabled (Task 6 provides it; until then it returns the input unchanged).
4. Implement `_note_exists(time_ms: int, side: String, ignore_index: int = -1) -> bool` that scans `beatmap.notes` and returns true when another entry has the same `time` and `side`. Reject a duplicate `(time, side)` pair and show a status message; do not silently overwrite.
5. After insertion, keep the playhead where it is and scroll the timeline only if the new note is off-screen.
6. Call `push_undo()` before appending.

## Acceptance Criteria

- [ ] Pressing A/L or the buttons inserts a note at the playhead.
- [ ] The note appears on the correct lane and stays sorted.
- [ ] A duplicate `(time, side)` is rejected with a visible message.
- [ ] Undo removes the inserted note.
- [ ] Notes are never inserted before 0 ms or after the song duration.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/beatmap_editor.gd
godot --headless --path . --quit-after 180
~~~

## Pitfalls

- Do not use `append` on a typed `Array[Dictionary]` with an untyped dictionary literal; it is accepted, but keep both keys present.
- Do not allow a double to be stored as one dictionary with two `side` keys.
- Do not forget to re-sort after insertion.

## Handoff

Task 8 saves the edited notes.
