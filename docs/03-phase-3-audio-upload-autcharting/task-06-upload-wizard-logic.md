# Task 6 — Upload Wizard Logic

> **Phase:** Phase 3 — Audio Upload & Auto-Charting  
> **Status:** ✅ DONE  
> **Issue:** #75 (tracked; see completion note on criteria vs. task-07 overlap)  
> **Branch:** `feature/p3-task6-upload-wizard-logic`  
> **Depends on:** Tasks 2–5  
> **Blocks:** Tasks 7–8, Phase 4

## Goal

Orchestrate file selection → copy/convert → detect → generate → save → editor.

## Non-goals

- No editor UI; Phase 4.
- No network upload.

## Preconditions

- Wizard scene, detector, generator, and Beatmap exist.
- `GameSession` autoload is registered, or will be created in step 1 with `pending_beatmap`.

## Files and Contracts

- `scripts/ui/upload_wizard.gd` — full logic.
- `scripts/core/game_session.gd` — autoload.

Public API / data shape:

~~~
extends Control

signal upload_completed(beatmap: Beatmap)
signal upload_failed(message: String)

var selected_file_path: String = ""
var selected_difficulty: String = "Normal"
var _detector: BeatDetector
var _generated_beatmap: Beatmap

func _on_continue_pressed() -> void
func _start_processing() -> void
func _on_detection_finished(beats: Array, bpm: float) -> void
func _on_detection_failed(message: String) -> void
~~~

## Implementation Steps

1. Create `scripts/core/game_session.gd` as an autoload named `GameSession` if it does not exist yet; include `var pending_beatmap: Beatmap = null`, `var selected_beatmap: Beatmap = null`, and `var last_results: Dictionary = {}`. Register it in `project.godot` after `ScoringSystem`.
2. On file pick, validate extension and size; store `selected_file_path`; show the filename and duration.
3. On difficulty pick, store `selected_difficulty` and enable Continue.
4. On Continue from difficulty, switch to Processing, create a `BeatDetector`, connect its three signals, and call `detect_beats_async(wav_path)`.
5. Progress: map detection 0–70% and generation 70–100% on the progress bar.
6. On detection success, call `BeatmapGenerator.generate(beats, difficulty, bpm)`, build a `Beatmap`, set metadata, and save to `user://beatmaps/<id>_<difficulty_lowercase>.json`.
7. Set `GameSession.pending_beatmap = beatmap`; change scene to `res://scenes/beatmap_editor.tscn`.
8. On failure, show `ErrorDialog`, return to the file step, and re-enable Continue.
9. Disable Back/Continue while processing; re-enable on failure.

## Acceptance Criteria

- [x] A valid WAV reaches the editor with a saved JSON chart. *(Chart JSON is saved to `user://beatmaps/<id>_<difficulty>.json` and `GameSession.pending_beatmap` is set; the scene change to `res://scenes/beatmap_editor.tscn` is guarded by `ResourceLoader.exists()` because the editor scene lands in Phase 4. Verified end-to-end up to the save + handoff in `tools/tests/test_upload_wizard_logic.gd` case (e) and `tools/tests/test_upload_wizard.gd` case (e).)*
- [x] Progress bar advances and the UI stays responsive. *(Detection mapped 0–70%, generation 70–100%; detection runs on a worker thread via `BeatDetector.detect_beats_async`. Logic suite asserts progress reaches 100 and the wizard stays in the tree.)*
- [x] Cancel during detection returns to the difficulty step without saving. *(Logic suite case (d): cancel in the same frame as start; progress resets to 0, status to "Ready", `pending_beatmap` stays null, no chart JSON written.)*
- [x] A detection error returns to the file step with a friendly message. *(Logic suite cases (b)/(c): corrupt WAV → friendly `ErrorDialog` message, `upload_failed` fires once, OK returns to the file step, Continue re-enabled, nothing saved.)*
- [x] Title defaults to the filename slug when no metadata exists. *(Beatmap id/title come from `Beatmap.slugify(filename basename)` with an "untitled" fallback; logic suite asserts the slug-derived id.)*
- [x] `GameSession.pending_beatmap` is set exactly once. *(Logic suite counts `upload_completed` emissions and asserts `pending_beatmap` is unchanged after completion.)*

## Completion Notes (2026-12-31)

- **`--check-only -s res://scripts/ui/upload_wizard.gd` cannot pass by design:** under `-s` (SceneTree script mode) autoload identifiers are never registered, so the bare `GameSession` reference at line 296 fails to compile (`Identifier not found: GameSession`). This is a tooling limitation, not a script defect — the committed Task 3 wizard had the same class of issue. Authoritative verification is the main-scene runtime suites, which instantiate the wizard with the real autoload tree and pass with zero `SCRIPT ERROR`/`Parse Error`.
- **Runtime suites (main scene, exit 0):**
  - `godot --headless --path . res://tools/tests/test_upload_wizard_logic.tscn` → 47/47 checks (full pipeline, corrupt-WAV error path, cancel, unsupported extension, BPM 120±2, sorted notes, JSON reload, progress 100%).
  - `godot --headless --path . res://tools/tests/test_upload_wizard.tscn` → 54/54 checks (Task 3 scene-regression suite, reconciled with the Task 6 async pipeline; case (e) drives the real detection→generation→save→`pending_beatmap` flow).
  - `godot --headless --path . -s res://tools/validate_project.gd` → all structural checks OK, including the new `GameSession` autoload.
  - `godot --headless --path . --quit-after 300` → exit 0, gameplay proof prints (notes spawned from the 118-note chart), zero `SCRIPT ERROR`/`Parse Error`.
- **Pre-existing exit diagnostics (not introduced here):** `--quit-after` force-quits mid-playback, so the baseline `origin/main` run reproduces the identical `WARNING: 2 ObjectDB instances were leaked at exit` + `ERROR: 1 resources still in use at exit` (verified in a clean worktree of a655783 after `--import`). Tracked as a separate gameplay-teardown concern, out of scope for Task 6.
- **Scope boundary:** copy-to-`user://songs/` + ffmpeg conversion for OGG/MP3 belongs to Task 7 (`audio_file_service.gd`). The wizard currently shows a friendly error for non-WAV input pending that service.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/upload_wizard.gd
godot --headless --path . --check-only -s res://scripts/core/game_session.gd
godot --headless --path . --quit-after 300
~~~

## Pitfalls

- Do not change scenes before the beatmap is saved.
- Do not run detection on the main thread.
- Do not leave the detector connected after the scene changes; free it or disconnect.

## Handoff

Phase 4 editor reads `GameSession.pending_beatmap`.
