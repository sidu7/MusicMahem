# Task 1 — Beat Detector (WAV Baseline)

> **Phase:** Phase 3 — Audio Upload & Auto-Charting  
> **Status:** ⬜ TODO  
> **Issue:** #70  
> **Branch:** `feature/p3-task1-beat-detector`  
> **Depends on:** Phase 2 Task 8  
> **Blocks:** Tasks 2, 3, 4, 9

## Goal

Detect beat onsets and BPM from a WAV file using a mono energy envelope and an adaptive threshold. This is the required, testable baseline.

## Non-goals

- No OGG/MP3 sample decoding; Godot 4.7 does not expose PCM for those streams.
- No real-time microphone analysis.
- No machine-learning beat tracker.

## Preconditions

- Phase 2 complete.
- `tools/generate_test_audio.gd` produces `assets/audio/test_120bpm.wav`.
- Read the Phase 3 scope decision in the phase README.

## Files and Contracts

- `scripts/audio/beat_detector.gd` — `extends Node`.
- `tools/tests/test_beat_detector.gd` — headless fixture test.

Public API / data shape:

~~~
extends Node

signal progress_changed(percent: float)
signal detection_finished(beats_ms: Array, bpm: float)
signal detection_failed(message: String)

func detect_beats_async(path: String) -> void
func cancel() -> void

# Pure helper, safe to call from a worker thread:
static func analyze_wav(path: String, progress_cb: Callable = Callable()) -> Dictionary
# Returns: {"ok": bool, "beats_ms": Array[int], "bpm": float, "error": String}
~~~

## Implementation Steps

1. Load the file with `AudioStreamWAV.load_from_file(path)`. If null, return `{ok=false, error="Unsupported or corrupt WAV"}`.
2. Reject formats other than `AudioStreamWAV.FORMAT_16_BITS` for the baseline; return a clear error for 8-bit/QOA/ADPCM.
3. Convert `data` (PackedByteArray) to mono float samples in `[-1, 1]`: read little-endian int16, average stereo channels.
4. Downsample to 11025 Hz by averaging blocks; keep the original `mix_rate` for time conversion.
5. Frame size 1024, hop 512. Compute RMS energy per frame.
6. Compute positive flux: `flux[i] = max(0, rms[i] - rms[i-1])`.
7. Adaptive threshold over a 2-second window: `mean + 1.0 * std_dev`; an onset is a local maximum above the threshold.
8. Enforce a minimum inter-onset interval of 80 ms; keep the stronger onset when two are close.
9. Convert frame index to ms: `((frame_index * hop) + frame_size / 2) / sample_rate * 1000`; round to int.
10. Estimate BPM from the median inter-onset interval: `60000.0 / median_ms`, clamp to `60..200`. If fewer than 4 beats, return `ok=false` with `error="No clear beats detected"`.
11. Emit `progress_changed` at most every 5% via `call_deferred`; emit `detection_finished` with sorted beats and BPM.

## Acceptance Criteria

- [ ] 120 BPM click track returns BPM 120 ± 2.
- [ ] At least 90% of clicks are detected within ±30 ms.
- [ ] Returned beats are sorted integers in ms.
- [ ] A silent WAV returns `ok=false` with a clear error.
- [ ] A file shorter than 1 second returns `ok=false`.
- [ ] A 30-minute file is rejected or capped at 10 minutes with a warning.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/audio/beat_detector.gd
godot --headless --path . -s res://tools/tests/test_beat_detector.gd
~~~

## Pitfalls

- `AudioStreamOggVorbis` has no `data` property; only `AudioStreamWAV` exposes PCM.
- Do not assume 16-bit stereo; check `format`, `stereo`, and `mix_rate`.
- Do not emit signals from the worker thread; use `call_deferred`.
- Do not use `AudioEffectSpectrumAnalyzer` for offline files; it is a real-time bus effect.

## Handoff

Task 2 wraps this in a worker; Task 4 consumes `beats_ms` and `bpm`.
