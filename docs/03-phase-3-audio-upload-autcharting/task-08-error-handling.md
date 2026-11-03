# Task 8 — Error Handling & Edge Cases

## Summary
Implement error handling and edge case management for the entire upload and auto-charting pipeline.

## Description
Users will upload files in unexpected formats, with corrupted data, extremely short or long durations, silence, or unusual BPM ranges. This task ensures the system handles all such cases gracefully without crashing or leaving the UI in a broken state.

## Acceptance Criteria
- [ ] Corrupt/invalid audio file → error dialog with friendly message, returns to Step 1.
- [ ] Audio file < 5 seconds → warning that the song may be too short to chart.
- [ ] Audio file > 30 minutes → warning and option to skip auto-charting.
- [ ] File with no detectable beats → error dialog suggesting the user try a different song or use the editor.
- [ ] File already exists (duplicate upload) → prompt to overwrite or choose a different name.
- [ ] Disk full or permission error during save → system error dialog, no crash.
- [ ] Thread crash during detection → catches exception, shows error, returns to Step 1.
- [ ] All errors logged to Godot's output console with context.

## Implementation Notes
- Wrap all file I/O in `try/catch` (use `if not FileAccess.file_exists(...)` checks).
- Use `push_error()` and `push_warning()` for console logging.
- Error dialog: create a reusable `_show_error(title: String, message: String)` method.
- Validate file extension before attempting to open.
- Check `DirAccess.dir_exists_absolute("user://songs/")` and create if missing.
- For beat detection edge cases: if `beats.size() < 4`, show a specific "no beats detected" message.
- Consider adding a "log file" feature for debugging user-reported issues.

## Dependencies
- All Phase 3 tasks (8, 7, 6, 5, 4, 2, 1)
