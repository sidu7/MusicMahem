# Task 8 — Save Beatmap

> **Phase:** Phase 4 — Beatmap Editor  
> **Status:** ✅ DONE  
> **Issue:** #84  
> **Branch:** `feature/p4-task8-save-beatmap`  
> **Depends on:** Tasks 1–7  
> **Blocks:** Phase 5

## Goal

Save the edited chart to `user://beatmaps/` with validation, overwrite confirmation, and user feedback.

## Non-goals

- No export to `res://`.
- No cloud sync.

## Preconditions

- `Beatmap.save_to_file()` works.
- Editor owns the current `Beatmap`.

## Files and Contracts

- `scripts/ui/beatmap_editor.gd` — `save()`.
- `scripts/core/beatmap.gd` — validation messages.

Public API / data shape:

~~~
func beatmap_path() -> String:
    return "user://beatmaps/%s_%s.json" % [beatmap.id, beatmap.difficulty.to_lower()]

func save() -> void:
    if beatmap == null:
        save_failed.emit("No beatmap loaded")
        return
    var errors: PackedStringArray = beatmap.validate()
    if not errors.is_empty():
        save_failed.emit("; ".join(errors))
        return
    beatmap.sort_notes()
    var err: Error = beatmap.save_to_file(beatmap_path())
    if err != OK:
        save_failed.emit("Could not save: %s" % error_string(err))
        return
    GameSession.selected_beatmap = beatmap
    save_completed.emit(beatmap_path())
~~~

## Implementation Steps

1. Create `user://beatmaps/` with `DirAccess.make_dir_recursive_absolute` before writing.
2. Call `beatmap.validate()`; on errors, show them in `ErrorDialog` and do not write.
3. If the target file exists, show a confirmation dialog before overwriting.
4. Write via `Beatmap.save_to_file()`; never write partial JSON by hand.
5. On success, show a `Saved!` label for 1.5 s and update `GameSession.selected_beatmap`.
6. On failure, show the error string from `error_string(err)`.
7. Wire the Save button and `Ctrl+S` to `save()`.

## Acceptance Criteria

- [x] Saving creates `user://beatmaps/<id>_<difficulty>.json`.
- [x] Reloading the file restores identical notes and metadata.
- [x] Invalid charts are rejected with a readable message.
- [x] Overwrite requires confirmation.
- [x] Success and failure both give visible feedback.

All five are proven by `tools/tests/test_save_beatmap.gd` (57/57 checks,
exit 0), which additionally pins: the difficulty-only lowercasing of the
path, `GameSession.selected_beatmap` adoption on success, the deferred write
behind the confirmation (no `save_completed` until confirmed), cancel being
silent and leaving the file byte-identical, window-close dropping the pending
target, the separated `_perform_save(path)` callable driving a direct write
with no modal, the `Saved!` label + one-shot 1.5 s Timer window, and the
Ctrl+S hotkey (saves; plain S, echo repeats, and text-field focus are all
inert).

## Verification

Executed 2027-01-01 from the project root; all commands exit 0.

~~~
# New suite (main-scene run; -s mode cannot resolve the GameSession autoload)
godot --headless --path . res://tools/tests/test_save_beatmap.tscn
  → [test_save_beatmap] === Results: 57/57 checks passed ===
  → [test_save_beatmap] ALL TESTS PASSED

# Regressions — unchanged pass counts, zero fixture changes
godot --headless --path . res://tools/tests/test_beatmap_editor_logic.tscn → 72/72
godot --headless --path . res://tools/tests/test_zoom_controls.tscn        → 47/47
godot --headless --path . res://tools/tests/test_add_notes.tscn            → 33/33
godot --headless --path . res://tools/tests/test_delete_notes.tscn         → 50/50
godot --headless --path . res://tools/tests/test_move_notes.tscn           → 52/52
godot --headless --path . res://tools/tests/test_snap_to_beat.tscn         → 77/77
godot --headless --path . res://tools/tests/test_timeline_control.tscn     → 30/30

# Non-editor suites (project.godot gained the save_action input; purely
# additive, but re-run everything to be sure)
godot --headless --path . res://tools/tests/test_upload_wizard.tscn        → 54/54
godot --headless --path . res://tools/tests/test_upload_wizard_logic.tscn  → 75/75
godot --headless --path . res://tools/tests/test_real_audio.tscn           → exit 0
godot --headless --path . res://tools/tests/test_rank_screen.tscn          → 47/47
godot --headless --path . res://tools/tests/test_mixed_chart.tscn          → 19/19
godot --headless --path . res://tools/tests/test_hit_evaluation.tscn       → 36/36
godot --headless --path . res://tools/tests/test_hit_effect.tscn           → 20/20
godot --headless --path . res://tools/tests/test_drum_flash.tscn           → 21/21
godot --headless --path . res://tools/tests/test_combo_animation.tscn      → 43/43

# Scene rebuilds (SavedLabel/SavedTimer/OverwriteConfirm added via the
# editor builder; the test scene via its own builder — never hand-edited)
godot --headless --path . -s res://tools/builders/beatmap_editor_builder.gd
godot --headless --path . -s res://tools/builders/test_save_beatmap_builder.gd

# Bounded runtime test — exit 0, zero SCRIPT ERROR / Parse Error /
# null-instance errors.
godot --headless --path . --quit-after 180
~~~

Note: the doc's original `--check-only -s res://scripts/ui/beatmap_editor.gd`
command fails with `Identifier not found: GameSession` — a KNOWN documented
limitation of `-s` mode (autoload globals do not resolve under `-s`; the
untouched `upload_wizard.gd` fails identically). Validation therefore ran
through main-scene runtime runs instead, which is strictly stronger.

## Deviations

1. **"No beatmap loaded." keeps its period** (sketch line has none). The
   exact string is asserted by `test_beatmap_editor_logic.gd` case (f);
   Task 1's negative behavior is contract-pinned and must not change.
2. **Validation failures keep the `"Chart validation failed: "` prefix**
   instead of the sketch's raw `"; ".join(errors)`. The logic suite asserts
   `.contains("validation failed")`, and a bare joined error list loses the
   readable context the criterion asks for. Write failures DO use the
   sketch's exact `"Could not save: %s" % error_string(err)` format.
3. **`Saved!` feedback uses a one-shot `Timer` node** (1.5 s) instead of a
   `SceneTreeTimer`: it is freed with the editor, so a fast scene change
   can never fire a callback into a freed instance.
4. **Confirmation cancel/close are silent** (no `save_failed`) — a cancel is
   a deliberate user choice, not a failure — but both clear the pending
   target so a stale path can never leak into a later save.
5. **Folder-creation test assertion is conditional:** the suite only asserts
   `save()` created `user://beatmaps` when the directory was genuinely
   absent at startup. The directory is shared with the other editor suites
   and may hold files this suite must not delete, so it can never be forced
   cold. On a warm cache the check prints `[SKIP]` instead.
6. **Test fixture copies `res://assets/audio/test_120bpm.wav` into
   `user://songs/`** because the editor's audio loader errors (and opens the
   error dialog) on a missing file, which would pollute the failure-path
   assertions. The copied WAV is left behind under `user://songs/` (logic
   suite convention); only the chart JSON this suite creates is deleted.

## Pitfalls

- Do not save to `res://beatmaps/`; exported builds are read-only.
- Do not use `to_lower()` on the whole path; only the difficulty segment is lowercased.
- Do not mark save as successful before checking the `Error` return.

## Handoff

Phase 5 song browser scans `user://beatmaps/`.
