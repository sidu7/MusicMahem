# Task 8 — Real Audio Testing

> **Phase:** Phase 2 — Two-Zone Polish  
> **Status:** ⬜ TODO  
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
# Generated click track contract:
# - 120 BPM = one click every 500 ms
# - 60 seconds long
# - 44.1 kHz, 16-bit, mono WAV
# - first click at 1000 ms
# - chart times: 1000, 1500, 2000, ... up to 60000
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

- [ ] Generated WAV plays and lasts 60 seconds.
- [ ] Notes align with clicks at the start, middle, and end.
- [ ] No drift > 20 ms over 60 seconds.
- [ ] All Phase 2 feedback works during the test.
- [ ] No errors or orphan nodes after the run.

## Verification

~~~
godot --headless --path . -s res://tools/generate_test_audio.gd
godot --headless --path . --quit-after 3600
~~~

## Pitfalls

- Do not use `Time.get_ticks_msec()` for note positions while audio is playing.
- Do not use an external song without a license.
- Do not adjust note times to hide drift; fix the audio clock.

## Handoff

Phase 3 Task 1 reuses the generated click track as the beat-detector fixture.
