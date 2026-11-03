# Task 6 — Upload Wizard Logic

## Summary
Implement `upload_wizard.gd` — the script that orchestrates the upload → detect → generate → editor flow.

## Description
The upload wizard script ties together the scene (Task 3), beat detection (Tasks 1–2), beatmap generation (Task 4), and beatmap data model (Task 5). It manages step transitions, calls the threading system, and passes the generated beatmap to the beatmap editor.

## Acceptance Criteria
- [ ] "Continue" on Step 1 validates the file exists and is a supported audio format.
- [ ] "Continue" on Step 2 triggers beat detection on a background thread.
- [ ] Progress bar updates during detection and generation (30% detection, 70% generation).
- [ ] On completion, generated beatmap is passed to the beatmap editor scene.
- [ ] Scene transition: upload wizard → beatmap editor (via `get_tree().change_scene_to_file`).
- [ ] Errors (corrupt file, detection failure) show an error dialog and return to Step 1.
- [ ] Auto-fills title from filename if no title metadata is available.

## Implementation Notes
- Step flow:
  1. User picks file → store `selected_file_path` and validate.
  2. User picks difficulty → store `selected_difficulty`, call `BeatDetector.detect_beats()` on thread.
  3. Thread completes → emit signal → main thread runs `BeatmapGenerator.generate_beatmap()`.
  4. Generate → save beatmap JSON → instantiate beatmap editor with the beatmap data.
- Use signals: `detection_started()`, `detection_progressed(pct)`, `generation_completed(beatmap)`, `error_occurred(message)`.
- For beatmap editor transition: use `SceneTree.change_scene_to_file()` or pass data via a shared singleton.
- Error dialog: use `AcceptDialog` or a custom error popup.

## Dependencies
- Phase 3: Task 3 (Upload Wizard Scene)
- Phase 3: Task 1–2 (Beat Detector + Threading)
- Phase 3: Task 4 (Beatmap Generator)
- Phase 3: Task 5 (Beatmap Data Model)
