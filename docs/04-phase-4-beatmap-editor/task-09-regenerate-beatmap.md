# Task 9 — Regenerate Beatmap

## Summary
Implement a regenerate button that re-runs beat detection and auto-charting, allowing the user to try different difficulty settings.

## Description
Sometimes the auto-generated chart doesn't sound right. The regenerate button re-runs the entire beat detection and generation pipeline, optionally with a different difficulty setting, giving the user a fresh chart to work with.

## Acceptance Criteria
- [ ] "Regenerate" button in the transport bar or a context menu.
- [ ] Clicking regenerate prompts to confirm (current edits will be lost).
- [ ] Re-runs beat detection on the same audio file (can use cached results if available).
- [ ] Allows changing difficulty before generating.
- [ ] New beatmap replaces the current one in the editor.
- [ ] Playhead resets to 0, timeline refreshes, note list updates.
- [ ] If beat detection fails, show error and do not replace current beatmap.

## Implementation Notes
- Reuse `beat_detector.gd` — if beats are already cached, skip re-detection.
- Show a confirmation dialog: "Regenerate will discard unsaved changes. Continue?"
- After regeneration, clear undo history (new chart, new context).
- Optionally add a "Regenerate with different difficulty" submenu.
- Keep the original auto-generated chart as a backup (undo one step).
- Consider adding a "shuffle" option for Expert difficulty note patterns.

## Dependencies
- Phase 3: Task 1 (Beat Detector)
- Phase 3: Task 4 (Beatmap Generator)
- Phase 4: Task 1 (Beatmap Editor Core)
