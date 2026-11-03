# Task 5 — Move Notes (Drag & Drop Repositioning)

## Summary
Implement note repositioning — allow users to click and drag notes horizontally to change their timing.

## Description
Users should be able to fine-tune note timing by dragging them left or right along the timeline. This is essential for correcting auto-charted notes that are slightly off-beat.

## Acceptance Criteria
- [ ] Clicking and holding a note allows horizontal dragging.
- [ ] Note moves with mouse cursor horizontally as it's dragged.
- [ ] Note snaps to grid when snap-to-beat is enabled.
- [ ] On release, note's `time` value is updated to the new position.
- [ ] Dragging does not affect other notes (no shifting of adjacent notes).
- [ | Visual feedback during drag: note highlighted, ghost outline follows cursor.
- [ ] Undo support: Ctrl+Z restores the note to its original position.

## Implementation Notes
- In `_gui_input(event)`: detect mouse down on a note, track mouse motion, and apply on mouse up.
- Snap to beat: nearest beat time from `beat_detector`'s detected beats.
- Pixel-to-time conversion: `time_ms = ((x - scroll_offset) / visible_width) * total_duration_ms`.
- Store original time for undo: `undo_redo.add_undo_method(self, "_restore_note_time", index, original_time)`.
- Prevent vertical dragging: only track `event.position.x` changes.
- Consider adding a minimum drag distance threshold (5px) to avoid accidental moves.

## Dependencies
- Phase 4: Task 2 (Timeline Control)
- Phase 3: Task 1 (Beat Detector)
