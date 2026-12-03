# Task 4 — Delete Notes

> **Phase:** Phase 4 — Beatmap Editor  
> **Status:** ⬜ TODO  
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

- [ ] Clicking a note selects it and draws an outline.
- [ ] Delete/Backspace and the button remove the selected note.
- [ ] Deleting with no selection does nothing and does not crash.
- [ ] Undo restores the deleted note at the same index and time.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/beatmap_editor.gd
godot --headless --path . --quit-after 180
~~~

## Pitfalls

- Do not use `mouse_entered` for hit-testing; compute a `Rect2` from the note time.
- Do not keep `selected_index` after a sort; re-resolve or clear it.

## Handoff

Task 8 saves the remaining notes.
