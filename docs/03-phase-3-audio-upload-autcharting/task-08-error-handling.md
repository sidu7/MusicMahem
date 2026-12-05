# Task 8 — Error Handling and Edge Cases

> **Phase:** Phase 3 — Audio Upload & Auto-Charting  
> **Status:** ⬜ TODO  
> **Issue:** #76  
> **Branch:** `feature/p3-task8-error-handling`  
> **Depends on:** Tasks 1–7  
> **Blocks:** Phase 4

## Goal

Handle bad uploads, short/long songs, silence, duplicates, disk errors, and cancellation without crashing or dead-ending the UI.

## Non-goals

- No retry queue.
- No crash reporting service.

## Preconditions

- Upload wizard and file service exist.

## Files and Contracts

- `scripts/ui/upload_wizard.gd` — error paths.
- `scripts/audio/audio_file_service.gd` — validation errors.

Public API / data shape:

~~~
func _show_error(title: String, message: String) -> void:
    error_dialog.title = title
    error_dialog.dialog_text = message
    error_dialog.popup_centered()

# Error cases to handle:
# - corrupt/invalid audio
# - duration < 5 s
# - duration > 30 min
# - no beats detected
# - duplicate file name
# - disk full / permission denied
# - cancelled detection
# - unsupported format
~~~

## Implementation Steps

1. Add `_show_error()` and route every failure through it.
2. Validate duration after loading: < 5 s → warning; > 30 min → warning with “continue anyway” or cancel.
3. If detection returns fewer than 4 beats, show “No clear beats detected. Try a different song or use the editor.”
4. On duplicate target filename, ask overwrite/rename; never silently overwrite.
5. Check every `FileAccess`/`DirAccess` return code and show a system error on failure.
6. On cancel, stop the detector, clear the progress bar, and return to the difficulty step.
7. Log every error with `push_warning`/`push_error` and the file path.
8. After any error, re-enable Continue/Back and keep the wizard on a valid step.

## Acceptance Criteria

- [ ] Every listed error shows a friendly dialog and leaves the wizard usable.
- [ ] No crash on corrupt, empty, short, long, or silent files.
- [ ] Cancellation never saves a partial beatmap.
- [ ] Duplicate upload does not overwrite without confirmation.
- [ ] Errors are logged with context.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/upload_wizard.gd
godot --headless --path . --quit-after 300
~~~

## Pitfalls

- GDScript has no `try/catch`; check `Error` returns and nulls.
- Do not leave the progress bar at 100% after a failure.
- Do not change scenes on error; return to the wizard step.

## Handoff

Phase 4 editor can assume a valid `Beatmap`; upload errors never reach it.
