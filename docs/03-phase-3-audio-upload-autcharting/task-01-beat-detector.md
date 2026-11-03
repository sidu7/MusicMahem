# Task 1 — Beat Detector

## Summary
Implement `beat_detector.gd` — an audio analysis module that detects beats using spectral flux onset detection.

## Description
The beat detector analyzes an uploaded audio file's waveform to identify beat onsets. It uses spectral flux (a measure of spectral energy change over time) to find points where the music's timbre changes significantly — typically corresponding to drum hits, snare claps, or other percussive events.

## Acceptance Criteria
- [ ] `beat_detector.gd` has a `detect_beats(audio_stream: AudioStream) -> Array[int]` method.
- [ ] Returns an array of beat timestamps in milliseconds, sorted ascending.
- [ ] Uses spectral flux onset detection algorithm.
- [ ] Configurable sensitivity parameter (affects false positive/negative rate).
- [ ] Detects at least 90% of clear percussive beats in test tracks.
- [ ] Returns empty array with warning for silence or very short files (<1 second).
- [ ] Max detection time capped at 10 minutes to prevent hangs.

## Implementation Notes
- Read audio buffer using `AudioStreamGenerator` or decode via `AudioServer`.
- Compute short-time Fourier transform (STFT) with 1024-sample window, 50% overlap.
- Spectral flux = sum of positive spectral differences between consecutive frames.
- Apply adaptive threshold: threshold = mean + (0.5 × standard deviation) of flux values.
- Group nearby onsets (within 50ms) into single beats.
- Consider using Godot's `AudioEffectSpectrumAnalyzerInstance` as an alternative approach.
- BPM estimation: calculate average interval between beats and convert to BPM.

## Dependencies
- Phase 1: Task 1 (Project Structure)
