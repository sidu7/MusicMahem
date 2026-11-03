# Task 4 — Delete Notes

## Summary
Implement note deletion — allow users to remove notes by clicking on them or selecting them and pressing a key.

## Description
Users should be able to remove notes they don't want in the chart. This can be done by clicking a note on the timeline (if the playhead is near) or by selecting a note and pressing Delete.

## Acceptance Criteria
- [ ] Clicking a note marker on the timeline selects it (highlighted state).
- [ ] Pressing 'Delete' or 'Backspace' key removes the selected note.
- [ ] Clicking on empty space deselects any selected note.
- [ ] Removed note is taken out of the beatmap's note array.
- [ ] Timeline updates to reflect the change.
- [ ] Undo support: Ctrl+Z restores the last deleted note.
- [ ] No crash when trying to delete the only note in the chart.

## Implementation Notes
- Find clicked note by checking mouse position against note rectangle bounds in `_gui_input()`.
- Selection state: `selected_note_index: int = -1` (-1 means no selection).
- Delete: `beatmap.notes.remove_at(selected_note_index)`, then `selected_note_index = -1`.
- Use `UndoRedo` resource for undo/redo:
  ```gdscript
  undo_redo.create_action("Delete Note")
  undo_redo.add_undo_method(self, "_restore_note", index, note_data)
  undo_redo.add_do_method(self, "_remove_note", index)
  undo_redo.commit_action()
  ```
- Draw selected note with a white border or brighter color.

## Dependencies
- Phase 4: Task 2 (Timeline Control)
