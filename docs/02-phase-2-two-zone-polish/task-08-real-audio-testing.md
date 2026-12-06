# Task 8 — Real Audio Testing

> **Phase:** Phase 2 — Two-Zone Polish  
> **Status:** ✅ DONE  
> **Issue:** #69  
> **Branch:** `feature/p2-task8-real-audio-testing`  
> **Depends on:** Tasks 1–7  
> **Blocks:** Phase 3

## Goal

Verify the full two-zone pipeline against real audio with no drift.

## Non-goals

- No auto-charting; Phase 3.
- No external copyrighted music; use a generated click track or a licensed file.

## Preconditions

- Tasks 1–7 complete.
- `AudioManager` uses the audio clock.

## Files and Contracts

- `tools/generate_test_audio.gd` — synthesize a 120 BPM WAV.
- `assets/audio/test_120bpm.wav` — generated output.
- `scripts/gameplay/test_chart_real.gd` — manual chart aligned to the track.

Public API / data shape:

~~~
# Generated click track contract (as implemented):
# - 120 BPM = one click every 500 ms
# - 60.0 seconds long (44-byte header + 5,292,000 PCM bytes)
# - 44.1 kHz, 16-bit, mono WAV
# - first click at 1000 ms; 118 clicks at 1000, 1500, 2000, ... 59500 ms
# - chart times match the clicks exactly: 1000 → 59500, alternating L/R
#   (a note at exactly 60000 ms could never be judged before song end, so
#   the last click/note is at 59500 ms; the file itself is a full 60.0 s)
~~~

## Implementation Steps

1. Write `generate_test_audio.gd` using `AudioStreamWAV` and a short sine burst every 500 ms.
2. Save to `res://assets/audio/test_120bpm.wav`.
3. Create a chart with one note per click for the first 60 seconds, alternating sides.
4. Set gameplay `audio_path` to the generated WAV and `chart` to the manual chart.
5. Play the full 60 seconds; confirm each note reaches the hit line on a click.
6. Check for drift at 0, 30, and 60 seconds; if drift > 20 ms, fix the clock, not the chart.
7. Confirm drum flash, hit ring, judgment, combo, and rank screen.

## Acceptance Criteria

- [x] Generated WAV plays and lasts 60 seconds.
- [x] Notes align with clicks at the start, middle, and end.
- [x] No drift > 20 ms over 60 seconds.
- [x] All Phase 2 feedback works during the test.
- [x] No errors or orphan nodes after the run.

## Verification

~~~
# 1. Regenerate the click track (writes 118 clicks at 1000–59500 ms, 60.0 s):
godot --headless --path . -s res://tools/generate_test_audio.gd

# 2. Full 60 s headless playthrough (dedicated end-to-end test scene; run as
#    MAIN scene because autoloads are required — `-s` does not run _process):
godot --headless --path . res://tools/tests/test_real_audio.tscn --quit-after 15000
~~~

Note on `--quit-after`: it counts engine **iterations**, not milliseconds.
Headless runs at ~175 fps (~5.7 ms of song per iteration), so the originally
planned `--quit-after 3600` only covers ~20.5 s of song. A full 60 s
playthrough plus the 0.45 s orphan sweep needs ~10600 iterations; 15000 is
the budget used here. The test scene itself owns the exit code (0 = all
checks pass) and kills gameplay's headless auto-quit Timer so the report is
not truncated.

### Results (2026-12-06, headless, exit code 0)

- WAV read-back: 44.1 kHz mono 16-bit, duration exactly 60000.0 ms.
- Drift at checkpoints (note position error at hit-line crossing, converted
  to ms via the contract formula): **1000 ms → −0.701 ms, 30000 ms → 0.000
  ms, 59500 ms → 0.000 ms** (limit: 20 ms). No clock fix needed.
- All 118 notes judged **perfect** (0 good, 0 miss); score 35400, accuracy
  1.0, rank **S**, max_combo 118.
- Drum flash fired 118× (`drum_hit`), hit rings spawned under `Effects`,
  rank screen present at `UILayer/RankScreen` at finish.
- Orphan sweep 0.45 s after finish: `NoteContainer` 0 children, `Effects`
  0 children. No `SCRIPT ERROR` / `ERROR:` in the run output.
- `test_real_audio`: **17/17 checks passed**. Regressions: `test_mixed_chart`
  19/19 (default chart is now the real chart), `test_rank_screen` 47/47,
  `test_drum_flash` 21/21, `test_hit_evaluation` 36/36, `test_hit_effect`
  20/20, `test_combo_animation` 43/43.

## Pitfalls

- Do not use `Time.get_ticks_msec()` for note positions while audio is playing.
- Do not use an external song without a license.
- Do not adjust note times to hide drift; fix the audio clock.

## Handoff

Phase 3 Task 1 reuses the generated click track as the beat-detector fixture.