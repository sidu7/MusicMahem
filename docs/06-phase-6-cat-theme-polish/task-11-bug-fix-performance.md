# Task 11 — Bug Fix & Performance Pass

## Summary
Conduct a comprehensive bug-fix pass and performance profiling to ensure the game is stable and runs smoothly before release.

## Description
After all visual and gameplay polish is complete, systematically test the game for bugs, performance issues, and edge cases. Fix crashes, optimize slow operations, and ensure consistent frame rates across different hardware.

## Acceptance Criteria
- [ ] Play through every complete game flow (menu → browser → gameplay → rank → browser) at least 3 times.
- [ ] Play through the full upload wizard → editor → save → play cycle at least 3 times.
- [ ] No crashes, freezes, or unhandled exceptions during normal gameplay.
- [ ] Frame rate consistently 60 FPS on the target hardware (no drops below 45 FPS).
- [ ] No memory leaks: memory usage stays stable over multiple song plays.
- [ ] Audio and visuals stay in sync for at least 5 minutes of continuous playback.
- [ ] All menu buttons and inputs respond within 1 frame (no input lag).
- [ ] Edge cases tested: rapid key mashing, quick menu navigation, switching songs back and forth.

## Implementation Notes
Performance profiling:
- Use Godot's built-in debugger profiler: `EditorDebugger` → `Profiler` tab.
- Profile `_process` and `_physics_process` calls — look for expensive operations.
- Check for unnecessary `preload`/`load` calls in loops.
- Verify no orphaned nodes (leaked scene instances not `queue_free()`ed).
- Use `Performance` class to monitor frame time: `Performance.get_monitor(Performance.TIME_FPS)`.

Bug checklist:
- [ ] Song doesn't start if audio file is missing.
- [ ] Notes don't spawn if beatmap is empty.
- [ ] High score doesn't save on game crash.
- [ ] Settings don't persist after game restart.
- [ ] Beatmap editor doesn't crash on empty song.
- [ ] Upload wizard doesn't crash on unsupported file.
- [ ] Pause menu doesn't freeze audio.

Documentation:
- Log all found bugs in a tracking document.
- Note any known issues that are deferred to future updates.

## Dependencies
- All phases (comprehensive testing requires the complete game)
