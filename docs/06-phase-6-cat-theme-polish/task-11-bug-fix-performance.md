# Task 11 — Bug Fix & Performance Pass

> **Phase:** Phase 6 — Cat Theme & Polish  
> **Status:** ⬜ TODO  
> **Issue:** #103  
> **Branch:** `feature/p6-task11-bug-fix-performance`  
> **Depends on:** Tasks 1–10  
> **Blocks:** Release

## Goal

Run a full-flow stability and performance pass, fix defects, and produce a release checklist with measured evidence.

## Non-goals

- No new features.
- No refactors unrelated to a reproduced defect.

## Preconditions

- All prior phases pass their exit criteria.
- Windows and Android builds exist.

## Files and Contracts

- `tools/tests/test_full_flow.gd` — headless smoke test.
- `docs/06-phase-6-cat-theme-polish/release-checklist.md` — results.

Public API / data shape:

~~~
# Metrics to record
# - average FPS over 60 s of gameplay
# - orphan node count before/after a song
# - max audio drift over 5 minutes
# - memory usage before/after 10 songs
# - crash count across the full flow
~~~

## Implementation Steps

1. Write `test_full_flow.gd` to: load the main menu, simulate Browser → Gameplay with a generated chart, run 600 frames, finish, open the rank screen, and return to the browser.
2. Record `Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)` before and after a song; it must not grow by more than 5.
3. Measure FPS with `Performance.get_monitor(Performance.TIME_FPS)` over 60 s; target ≥ 60 on desktop and ≥ 30 on Android.
4. Verify audio drift by comparing note position to click timing at 0/60/300 s; drift must stay ≤ 20 ms.
5. Run the full flow 10 times; memory must not grow monotonically.
6. Test edge cases: pause/resume, seek, empty chart, missing audio, missing SFX, touch doubles, app background/foreground on Android.
7. Fix every crash and every error line in the output; re-run the full suite.
8. Write the results and commands into `release-checklist.md`.

## Acceptance Criteria

- [ ] Full flow completes with no `SCRIPT ERROR` or `ERROR:` lines.
- [ ] Orphan node count grows by ≤ 5 after a song.
- [ ] Desktop FPS ≥ 60; Android FPS ≥ 30 on the test device.
- [ ] Audio drift ≤ 20 ms over 5 minutes.
- [ ] All listed edge cases behave without crashing.
- [ ] `release-checklist.md` contains commands and measured results.

## Verification

~~~
godot --headless --path . -s res://tools/tests/test_full_flow.gd
godot --headless --path . --quit-after 1800
Get-Content docs/06-phase-6-cat-theme-polish/release-checklist.md
~~~

## Pitfalls

- Do not report a pass without the measured numbers.
- Do not hide warnings by lowering the log level.
- Do not fix performance by removing required gameplay feedback.
- Do not mark the phase complete with a known crash.

## Handoff

Project is release-ready when the checklist is fully green.
