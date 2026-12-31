# Task 8 — Error Handling and Edge Cases

> **Phase:** Phase 3 — Audio Upload & Auto-Charting  
> **Status:** ✅ DONE  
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

- [x] Every listed error shows a friendly dialog and leaves the wizard usable. *(Every failure funnels through `_fail()` → `_show_error()`; confirming the dialog returns to the File step (`_on_error_confirmed` → `_show_step(Step.FILE)`) and `_refresh_nav()` re-enables the nav buttons. Logic suite cases (b), (c), (f)–(i) drive unsupported format, corrupt WAV, short/long gates, duplicate prompt, and no-beats — each shows the dialog with its message; scene suite case (g) proves dismissal returns to the File step.)*
- [x] No crash on corrupt, empty, short, long, or silent files. *(Corrupt fixture (case c) is rejected by the service's RIFF/WAVE magic check before any loader sees it; the 3 s (case f), 4000 s (case g), and 10 s silent (case i) fixtures all end in dialogs, not crashes. Logic suite exits 0 with zero `SCRIPT ERROR`/`Parse Error`.)*
- [x] Cancellation never saves a partial beatmap. *(Case (d): cancelling detection writes no JSON, leaves `GameSession.pending_beatmap` null, and stays signal-silent. Case (i): the <4-beat floor asserts "no chart saved for an unchartable track". The gate dialogs never copy while open (case f: "nothing copied while the gate is open").)*
- [x] Duplicate upload does not overwrite without confirmation. *(Case (h): Cancel leaves the existing song byte-for-byte untouched, Keep Both writes `dup_src_2.wav` beside it, Replace overwrites only after the explicit choice. The duplicate gate runs before any copy, and self-copies (a file already at its final destination) skip the prompt via the globalized-path guard.)*
- [x] Errors are logged with context. *(`_fail()` calls `push_error` with the message and file path; the suite output shows `[UploadWizard] ... (file: user://songs/...)` with GDScript backtraces — the two `ERROR:` lines in a passing run are this logging, i.e. proof, not failures.)*

## Completion Notes (2026-12-31)

- **Implementation (wizard, `scripts/ui/upload_wizard.gd`):** gate order in `_on_file_picked()` is validate → duration gate → duplicate gate → `_commit_pick()`, so a gated pick is never copied until an explicit choice. The three gate dialogs (`ShortAudioDialog`, `LongTrackDialog`, `DuplicateDialog`) are built once in `_ready()` via `_build_runtime_dialogs()` with stable names and reused — never created per click (task-03 pitfall). `show_error(message)` keeps its 1-arg signature (the frozen scene suite asserts it) and wraps `_show_error("Upload Error", message)`. The `DuplicateDialog` uses `custom_action` (0 = Replace, 1 = Keep Both, 2 = Cancel) with the built-in OK hidden so it can never confirm without a deliberate action. `_fail(message, log_path)` logs with `push_error`, resets the progress bar to 0, stops the pipeline, emits `upload_failed`, and shows the dialog; the cancel path stays signal-silent (a cancellation is not a failure).
- **Duration gates:** thresholds live in the service as `MIN_DURATION_SECONDS := 5.0` / `MAX_DURATION_SECONDS := 1800.0`. `AudioFileService.duration_seconds()` reads WAV headers only (OGG/MP3 return -1 and skip both gates — the converted WAV is checked by the detector instead) and the RIFF/WAVE magic check runs before `AudioStreamWAV.load_from_file()`, so corrupt files never emit engine errors from the service. The gates run on the ORIGINAL path, before the copy into `user://songs/`.
- **No-beats handling:** the detector's terse `"No clear beats detected"` maps to the full Task 8 message `"No clear beats detected. Try a different song or use the editor."` in `_on_detection_failed()`; other detector strings pass through unchanged. The <4-beat floor sits at the top of `_on_detection_finished()` (before `set_progress(80.0)`) and shows the same exact message, so both paths are identical.
- **Service additions (`scripts/audio/audio_file_service.gd`):** `duration_seconds()`, `destination_path()`, `unique_destination_path()` (first free `<slug>_<n>.<ext>`, n = 2..999, "" when exhausted — the caller surfaces an error, never overwrites), and `copy_to_user_songs(path, slug, unique)` with the tmp-then-rename copy, self-copy guard, and per-write error capture (Task 8 step 5: disk-full/permission errors surface as friendly messages and the `.tmp` sibling is removed).
- **Two service bugs found by the suite during development:** (1) `FileAccess.store_buffer()` returns **bool**, not `Error` — the copy loop now captures `get_error()` on a false return (falling back to `ERR_FILE_CANT_WRITE`); (2) `PackedByteArray.slice(begin, end)` takes an exclusive end, not a length — `duration_seconds()` used `slice(8, 4)`, which made every WAV return -1 and silently disabled the duration gate; fixed to `slice(8, 12)`.
- **Test-suite fix (logic suite only):** case (e) leaves the wizard on the Processing step — the Task 6 "stay put after success" contract — and the Task 8 gate cases drive the FileDialog programmatically, a state the real UI cannot produce from Processing (FileStep is hidden). Cases (f)–(i) now start from a restored File step (`_wizard._show_step(_wizard.Step.FILE)` at the end of case (e)). This also disproved an earlier assumption that programmatic `button_pressed = true` does not emit `toggled` — Godot 4 emits it (proven by case (e)'s difficulty check and the frozen scene suite's difficulty-flow case).
- **Runtime verification (all exit 0, zero `SCRIPT ERROR`/`Parse Error` from game code):**
  - `godot --headless --path . --check-only -s` → clean for `scripts/audio/audio_file_service.gd`, `tools/tests/test_upload_wizard_logic.gd`, `tools/validate_project.gd`. (`scripts/ui/upload_wizard.gd` still reports `Identifier not found: GameSession` — the documented `-s` autoload limitation present on `origin/main`; the runtime suites instantiate the wizard with the real autoload tree.)
  - `godot --headless --path . res://tools/tests/test_upload_wizard_logic.tscn` → **75/75** (cases (a)–(i); the two `ERROR:` lines are the wizard's own `push_error` logging, i.e. step-7 proof).
  - `godot --headless --path . res://tools/tests/test_upload_wizard.tscn` → **54/54** (frozen scene suite, unchanged; `EXPECTED_CHECKS` untouched).
  - `godot --headless --path . -s res://tools/tests/test_audio_file_service.gd` → **28/28** with ffmpeg on PATH; **21/21** without (suite adapts; both branches proven across the two runs).
  - `godot --headless --path . -s res://tools/validate_project.gd` → **67 checks, 0 failures** (adds Task 8 service checks: `duration_seconds()`, `destination_path()`, `unique_destination_path()`, `MIN/MAX_DURATION_SECONDS`).
  - `godot --headless --path . --quit-after 180` → exit 0 with gameplay proof prints (`[Gameplay] Starting song...`, notes spawned); the `ObjectDB instances were leaked at exit` / `1 resources still in use` diagnostics are pre-existing on `origin/main` (see Task 6 completion notes).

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