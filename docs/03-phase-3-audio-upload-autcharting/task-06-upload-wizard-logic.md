# Task 6 — Upload Wizard Logic

> **Phase:** Phase 3 — Audio Upload & Auto-Charting  
> **Status:** ⬜ TODO  
> **Issue:** none (tracked under #75)  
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

- [ ] A valid WAV reaches the editor with a saved JSON chart.
- [ ] Progress bar advances and the UI stays responsive.
- [ ] Cancel during detection returns to the difficulty step without saving.
- [ ] A detection error returns to the file step with a friendly message.
- [ ] Title defaults to the filename slug when no metadata exists.
- [ ] `GameSession.pending_beatmap` is set exactly once.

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
