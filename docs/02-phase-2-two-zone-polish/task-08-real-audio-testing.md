# Task 8 — Real Audio Testing

## Summary
Test the full two-zone gameplay pipeline with a real audio file and a manually charted beatmap synced to its beats.

## Description
Verify that the entire Phase 2 gameplay loop works end-to-end with real music. Load an actual audio file, manually chart notes that align with the song's beats, and play through to validate timing, scoring, visuals, and the rank screen.

## Acceptance Criteria
- [ ] A test audio file (OGG or WAV, 2–4 minutes) is placed in `assets/audio/`.
- [ ] A manual beatmap is created that aligns notes with the song's beats.
- [ ] Notes spawn and scroll in sync with the music (no drift over the song's duration).
- [ ] LEFT and RIGHT hits produce correct visual feedback (drum animation, hit effect, judgment).
- [ ] Combo tracking is accurate through the full song.
- [ ] Rank screen displays correct final stats.
- [ ] No crashes, null references, or memory leaks during extended play.
- [ ] Song playback completes normally and transitions to rank screen.

## Implementation Notes
- Use a simple drum-and-bass or techno track with clear, steady beats for initial testing.
- Manually mark beat times in the beatmap array by listening to the audio and noting timestamps.
- Common BPM: 120 BPM = 500ms per beat; 140 BPM = ~429ms per beat.
- Check for timing drift: if notes fall out of sync after 1+ minute, the time tracking in `audio_manager.gd` needs adjustment.
- Profile with Godot's built-in profiler to ensure no performance issues.
- Document any bugs found for the Phase 3 planning.

## Dependencies
- Phase 2: Task 1–7 (all prior tasks)
