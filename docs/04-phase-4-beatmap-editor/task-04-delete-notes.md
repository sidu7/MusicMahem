# Task 4 — Delete Notes

> **Phase:** Phase 4 — Beatmap Editor  
> **Status:** ✅ DONE  
> **Issue:** #80  
> **Branch:** `feature/p4-task4-delete-notes`  
> **Depends on:** Tasks 1–2  
> **Blocks:** Task 8

## Goal

Select a note by clicking it and delete it with Delete/Backspace or the Delete button, with undo.

## Non-goals

- No multi-select.
- No drag-delete.

## Preconditions

- Timeline emits `note_clicked(index)`.
- Editor has `push_undo()`.

## Files and Contracts

- `scripts/ui/beatmap_editor.gd` — selection and delete.
- `scripts/ui/timeline_control.gd` — hit-testing and selected highlight.

Public API / data shape:

~~~
var selected_index: int = -1

func delete_note(index: int) -> bool:
    if beatmap == null or index < 0 or index >= beatmap.notes.size():
        return false
    push_undo()
    beatmap.notes.remove_at(index)
    selected_index = -1
    timeline.set_data(beatmap.notes, beats_ms, beatmap.duration_ms())
    beatmap_changed.emit()
    return true
~~~

## Implementation Steps

1. In `timeline_control.gd`, on a left click, compute the note `Rect2` for each visible note and emit `note_clicked(index)` for the first hit.
2. Keep a `selected_index` in the editor; pass it to the timeline with `timeline.selected_index = selected_index`.
3. Draw the selected note with a white outline.
4. Handle `Delete` and `Backspace` in `_unhandled_input` and call `delete_note(selected_index)`.
5. Wire `DeleteButton` to the same call.
6. Clicking empty space clears the selection.
7. After deletion, refresh the timeline and clear the selection.

## Acceptance Criteria

- [x] Clicking a note selects it and draws an outline.
- [x] Delete/Backspace and the button remove the selected note.
- [x] Deleting with no selection does nothing and does not crash.
- [x] Undo restores the deleted note at the same index and time.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/beatmap_editor.gd
godot --headless --path . --quit-after 180
~~~

Verified 2027-01-01: `tools/tests/test_delete_notes.tscn` 50/50 (click-to-select + empty-space deselect, Delete/Backspace/DeleteButton removal, focus + echo guards, no-selection no-op incl. out-of-range indices, deleting the only note leaves an empty editable chart, undo restores at the same index and time, selection cleared by add/move/undo/load, timeline `selected_index` mirror + white-outline state); Task 1 regression 72/72; Task 2 regression 30/30; Task 3 regression 33/33; `--quit-after 180` free of SCRIPT/Parse errors (only the pre-existing "1 resources still in use at exit" notice, present on clean main).

Note: `--check-only -s res://scripts/ui/beatmap_editor.gd` reports the pre-existing "Identifier not found: GameSession" — autoload identifiers do not resolve in `-s` mode (the file references GameSession since Task 1). Compilation is proven by the main-scene suite runs above, where the editor script loads and executes.

Deviation from the API sketch above: `delete_note()` routes its post-mutation refresh through the existing `_refresh_after_mutation()` choke point instead of calling `timeline.set_data()` + `beatmap_changed.emit()` directly. That choke point already pushes notes/beats/duration into the timeline, emits `beatmap_changed`, and clears the selection — reusing it keeps one mutation path for add/move/undo/delete and guarantees `selected_index` can never go stale after a re-sort. Behaviour matches the sketch (undo pushed before `remove_at()`, selection cleared, timeline refreshed, signal emitted).

## Pitfalls

- Do not use `mouse_entered` for hit-testing; compute a `Rect2` from the note time.
- Do not keep `selected_index` after a sort; re-resolve or clear it.

## Handoff

Task 8 saves the remaining notes.
