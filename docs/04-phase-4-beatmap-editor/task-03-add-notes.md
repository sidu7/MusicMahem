# Task 3 — Add Notes

> **Phase:** Phase 4 — Beatmap Editor  
> **Status:** ✅ DONE  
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

- [x] Pressing A/L or the buttons inserts a note at the playhead.
- [x] The note appears on the correct lane and stays sorted.
- [x] A duplicate `(time, side)` is rejected with a visible message.
- [x] Undo removes the inserted note.
- [x] Notes are never inserted before 0 ms or after the song duration.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/beatmap_editor.gd
godot --headless --path . --quit-after 180
~~~

Verified 2027-01-01: `tools/tests/test_add_notes.tscn` 33/33 (buttons + A/L at the playhead, playhead stays put, focus guard, echoed-key ignore, sorted insert, duplicate rejected + visible status, cross-side allowed, undo, negative/NaN rejected, overflow clamped to duration, snap placeholder identity, off-screen scroll-into-view); Task 1 regression 72/72; Task 2 regression 30/30; `--quit-after 180` free of SCRIPT/Parse errors (only the pre-existing "1 resources still in use at exit" notice, present on clean main).

Note: `--check-only -s res://scripts/ui/beatmap_editor.gd` reports the pre-existing "Identifier not found: GameSession" — autoload identifiers do not resolve in `-s` mode (the file references GameSession since Task 1). Compilation is proven by the main-scene suite runs above, where the editor script loads and executes.

Deviations from the API sketch (all behavior-preserving):

- `_note_exists` is Task 1's existing `_has_note(time_ms, side, except_index)` — same contract, private, kept under its established name.
- `timeline.set_data(...)` + `beatmap_changed.emit()` route through `_refresh_after_mutation()` (does both, plus the info-label refresh — the shared mutation pattern delete/move already use).
- Negative times stay rejected (Task 1's merged tests assert this) rather than clamped to 0; the duration clamp covers the "never after the song" half. Both satisfy "never inserted before 0 ms or after the duration".
- Timeline click-to-add preview (optional) not implemented — left for Task 5 (move notes), which owns note drag/click behavior.

## Pitfalls

- Do not use `append` on a typed `Array[Dictionary]` with an untyped dictionary literal; it is accepted, but keep both keys present.
- Do not allow a double to be stored as one dictionary with two `side` keys.
- Do not forget to re-sort after insertion.

## Handoff

Task 8 saves the edited notes.
