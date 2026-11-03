# Task 3 — Add Notes

## Summary
Implement note addition — allow users to add LEFT or RIGHT notes at the current playhead position.

## Description
When the user presses a key (or clicks a button) while the playhead is at a certain position, a new note is inserted into the beatmap at that timestamp. The user chooses the side (LEFT or RIGHT).

## Acceptance Criteria
- [ ] Pressing 'L' key adds a LEFT note at the playhead position.
- [ ] Pressing 'R' key adds a RIGHT note at the playhead position.
- [ ] Alternatively, clicking a "Add Left" / "Add Right" button in the transport bar.
- [ ] New note is inserted into the beatmap's note array, sorted by time.
- [ ] Timeline updates to show the newly added note.
- [ ] Duplicate notes at the same time and side are allowed (for doubles).
- [ ] Undo support: Ctrl+Z removes the last added note.

## Implementation Notes
- Get current playhead time: `audio_player.get_playground_position() * 1000.0`.
- Add to `beatmap.notes` array:
  ```gdscript
  var new_note := {"time": round(current_time), "side": side}
  beatmap.notes.push_back(new_note)
  beatmap.notes.sort_custom(func(a, b): return a.time < b.time)
  ```
- Timeline `_queue_redraw()` after modification.
- For undo: keep a `UndoRedo` resource or a simple stack of actions.
- Visual feedback: briefly highlight the note when added (flash animation).

## Dependencies
- Phase 4: Task 1 (Beatmap Editor Core)
- Phase 4: Task 2 (Timeline Control)
