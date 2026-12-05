# Task 9 — Regenerate Beatmap

> **Phase:** Phase 4 — Beatmap Editor  
> **Status:** ⬜ TODO  
> **Issue:** #85  
> **Branch:** `feature/p4-task9-regenerate-beatmap`  
> **Depends on:** Tasks 1, 8, Phase 3 Tasks 1 and 4  
> **Blocks:** Phase 5

## Goal

Regenerate the chart from cached beats at a new difficulty, replacing notes only on success and clearing undo.

## Non-goals

- No re-upload; the audio file is already in `user://songs/`.
- No partial regeneration of a time range.

## Preconditions

- `BeatDetector.analyze_wav()` and `BeatmapGenerator.generate()` exist.
- Editor caches `beats_ms`.

## Files and Contracts

- `scripts/ui/beatmap_editor.gd` — regenerate flow.
- `scenes/beatmap_editor.tscn` — difficulty option and confirm dialog.

Public API / data shape:

~~~
signal regeneration_finished(notes: Array)
signal regeneration_failed(message: String)

var _regenerating: bool = false

func regenerate(difficulty: String) -> void:
    if beatmap == null or _regenerating:
        return
    if difficulty not in BeatmapGenerator.DIFFICULTIES:
        regeneration_failed.emit("Unknown difficulty: %s" % difficulty)
        return
    _regenerating = true
    _set_editing_enabled(false)
    var result: Dictionary = BeatDetector.analyze_wav(beatmap.audio_path)
    if not result.get("ok", false):
        _regenerating = false
        _set_editing_enabled(true)
        regeneration_failed.emit(result.get("error", "Beat detection failed"))
        return
    var beats: Array = result["beats_ms"]
    var notes: Array = BeatmapGenerator.generate(beats, difficulty, result["bpm"])
    _apply_regenerated(notes, difficulty, beats, result["bpm"])
~~~

## Implementation Steps

1. Add a `DifficultyOption` (OptionButton) and a `RegenerateButton` to the editor top bar.
2. On click, show a confirmation dialog that says unsaved edits will be replaced.
3. If `beats_ms` is cached, reuse it; otherwise call `BeatDetector.analyze_wav(beatmap.audio_path)`.
4. Call `BeatmapGenerator.generate(beats, difficulty, bpm)`; do not run generation on a worker thread in the editor.
5. On success: `push_undo()`, replace `beatmap.notes`, set `beatmap.difficulty`, update `beats_ms`, clear the undo stack, refresh the timeline, and re-enable editing.
6. On failure: keep the old notes, show the error, and re-enable editing.
7. Disable Save/Add/Delete/Regenerate while regenerating to prevent concurrent edits.

## Acceptance Criteria

- [ ] Regenerating at a new difficulty replaces all notes with a sorted, valid chart.
- [ ] The old chart is preserved if detection or generation fails.
- [ ] Undo is cleared after a successful regeneration.
- [ ] Editing controls are disabled during regeneration and restored afterward.
- [ ] Cancelling the confirmation leaves the chart untouched.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/beatmap_editor.gd
godot --headless --path . --quit-after 300
~~~

## Pitfalls

- Do not clear the old notes before the new chart is ready.
- Do not keep the old undo stack; undoing into a different difficulty is confusing.
- Do not call `BeatDetector` signals from a worker without `call_deferred`; the editor uses the synchronous helper.

## Handoff

Phase 5 browser and gameplay consume the saved chart.
