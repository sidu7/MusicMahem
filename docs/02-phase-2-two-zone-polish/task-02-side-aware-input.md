# Task 2 — Side-Aware Input Verification

> **Phase:** Phase 2 — Two-Zone Polish  
> **Status:** ⬜ TODO  
> **Issue:** #63  
> **Branch:** `feature/p2-task2-side-aware-input`  
> **Depends on:** Task 1, Phase 1 R3  
> **Blocks:** Tasks 3–8

## Goal

Prove and harden side-aware hit evaluation: D only hits left notes, K only hits right notes, and wrong-side presses never consume a note.

## Non-goals

- No input rebinding; Phase 5.
- No touch input; Phase 6.

## Preconditions

- `Gameplay.evaluate_hit(side)` exists.
- `NoteBase.side` is set correctly.

## Files and Contracts

- `scripts/gameplay/gameplay.gd` — `evaluate_hit(side)`.
- `tools/tests/test_hit_evaluation.gd` — headless test script (create it).

Public API / data shape:

~~~
func evaluate_hit(side: String) -> void:
    var song_time: float = get_song_time_ms()
    var best: NoteBase = null
    var best_delta: float = INF

    for note in _active_notes:
        if not is_instance_valid(note):
            continue
        if note.side != side or note.is_hit or note.is_missed:
            continue
        var delta: float = note.timing_delta_ms(song_time)
        if delta < best_delta:
            best_delta = delta
            best = note

    if best == null or best_delta > GameConstants.GOOD_WINDOW_MS:
        return

    var quality: String = "perfect" if best_delta <= GameConstants.PERFECT_WINDOW_MS else "good"
    best.mark_hit()
    if quality == "perfect":
        ScoringSystem.perfect_hit()
    else:
        ScoringSystem.good_hit()
    note_judged.emit(quality)
~~~

## Implementation Steps

1. Replace `evaluate_hit` with the exact algorithm above if it differs.
2. Add a headless test that creates two notes (left at 1000 ms, right at 1000 ms) and calls `evaluate_hit("left")` at 1000 ms; assert only the left note is hit.
3. Add a test where the left note is at 1000 ms and the player presses right at 1000 ms; assert no note is hit and no combo change.
4. Add a test with two left notes at 1000 and 1100 ms; assert the closest one is hit.
5. Add a double-note test: left and right at the same time; two presses hit both.
6. Add a test at +90 ms (Good) and +200 ms (ignored/Miss).

## Acceptance Criteria

- [ ] Wrong-side press never hits or consumes a note.
- [ ] Closest correct-side note is chosen.
- [ ] Double notes require two presses.
- [ ] Timing thresholds match the contract.
- [ ] Headless tests pass.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/gameplay/gameplay.gd
godot --headless --path . -s res://tools/tests/test_hit_evaluation.gd
~~~

## Pitfalls

- Do not `break` after calling `note.hit()` on a wrong side; filter before the loop body.
- Do not use array index as note identity.
- Do not reset combo on ignored input.

## Handoff

The test script becomes a regression suite for Phase 2 and later.
