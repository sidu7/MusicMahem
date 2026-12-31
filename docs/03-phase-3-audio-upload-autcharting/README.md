# Phase 3 — Audio Upload & Auto-Charting

> **Status:** ✅ All tasks DONE. Tasks 1–8 (Beat detector, Threading, Upload wizard scene, Beatmap generator, Beatmap data model, Upload wizard logic, File handling, Error handling) complete — unblocks Phase 4. Phase 3 exit criteria: run the Integration Test above.

Read `docs/00-project-contracts.md` first.

**Goal:** A user can add a WAV song, detect beats on a worker thread, generate a chart at one of four difficulties, save it as JSON, and open it in the editor.

---

## Scope Decision (read before planning)

Godot 4.7 does **not** expose PCM samples for `AudioStreamOggVorbis` or `AudioStreamMP3`. The only stream with raw sample data is `AudioStreamWAV`.

Therefore:

| Input | Playback | Beat analysis |
|-------|----------|---------------|
| WAV | Yes | **Yes — required baseline** |
| OGG | Yes | Only after conversion to WAV |
| MP3 | Yes | Only after conversion to WAV |

- Do not write a pure-GDScript OGG/MP3 decoder.
- Do not claim runtime spectral analysis of OGG/MP3.
- If `ffmpeg` is available, convert OGG/MP3 to WAV before analysis.
- If `ffmpeg` is not available, show: “Beat detection requires a WAV file. Please upload a WAV or install ffmpeg.”

---

## Pipeline

~~~
FileDialog
  → validate extension + size
  → copy to user://songs/<slug>.<ext>
  → (optional) ffmpeg convert to user://songs/<slug>.wav
  → BeatDetector.detect_beats_async(wav_path)
  → { beats_ms, bpm }
  → BeatmapGenerator.generate(beats_ms, difficulty, bpm)
  → Beatmap (v1)
  → Beatmap.save_to_file(user://beatmaps/<id>_<difficulty>.json)
  → GameSession.pending_beatmap = beatmap
  → change_scene_to_file("res://scenes/beatmap_editor.tscn")
~~~

---

## Task Order

| # | Task | Primary files | Depends on |
|---|------|---------------|------------|
| 1 | Beat detector | `scripts/audio/beat_detector.gd` | Phase 2 |
| 2 | Threading | `scripts/audio/beat_detector.gd` | 1 |
| 3 | Upload wizard scene | `scenes/upload_wizard.tscn` | 1 |
| 4 | Beatmap generator | `scripts/audio/beatmap_generator.gd` | 1 |
| 5 | Beatmap data model | `scripts/core/beatmap.gd` | — |
| 6 | Upload wizard logic | `scripts/ui/upload_wizard.gd` | 2–5 |
| 7 | File handling | `scripts/audio/audio_file_service.gd` | 3, 6 |
| 8 | Error handling | upload wizard + detector | 1–7 |

Canonical issues: **#70–#76**. The canonical set has 7 issues for 8 tasks; Upload Wizard Logic (Task 6) has no dedicated issue — track it under #75 (file handling) or #72 (wizard scene).

---

## Shared Contracts

- `Beatmap` is the only chart data model. Do not pass raw dictionaries between scenes after Phase 3.
- `GameSession` is the only cross-scene handoff for the selected/pending beatmap.
- `BeatDetector` emits signals on the main thread only; use `call_deferred` from the worker.
- Detection returns sorted integer milliseconds; BPM is a float in `60..200`.
- Generator output is deterministic for the same `(beats, difficulty, seed)`.

---

## Integration Test (Phase 3 exit)

1. Generate a 120 BPM click WAV with `tools/generate_test_audio.gd`.
2. Upload it; choose Normal; confirm progress updates and the UI stays responsive.
3. Confirm detected BPM is 120 ± 2 and at least 90% of clicks are detected.
4. Confirm a beatmap JSON is saved under `user://beatmaps/`.
5. Repeat for Easy/Normal/Hard/Expert; confirm density increases.
6. Open the generated chart in the editor.
7. Try a corrupt file, a 2-second file, and a file with silence; confirm friendly errors and no crash.

**Exit:** all Phase 3 exit criteria in `docs/implementation-phases.md` pass.

---

## Common Pitfalls

- `AudioStreamWAV.data` is raw PCM; `AudioStreamOggVorbis` has no `data`. Do not mix them up.
- `AudioStreamWAV` may be 8-bit, 16-bit, stereo, or QOA. Reject unsupported formats with a clear error.
- Worker threads must not touch the scene tree, `Input`, or `AudioServer` state.
- `WorkerThreadPool.add_task` returns a task ID; always wait for completion or check `is_task_completed`.
- GDScript has no `try/catch`; check `Error` return values and `null`.
- Do not use `visibility_mode` to hide wizard steps; set `visible` on each step panel.
