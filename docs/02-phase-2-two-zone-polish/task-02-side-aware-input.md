# Task 2 — Side-Aware Input Verification

> **Phase:** Phase 2 — Two-Zone Polish  
> **Status:** ✅ DONE (2026-12-05)  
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

- [x] Wrong-side press never hits or consumes a note. *(Case b: right press on a left note leaves it untouched, score 0, combo 0, no judgment; the following correct press still hits.)*
- [x] Closest correct-side note is chosen. *(Case c: notes at 1000/1100 ms, press at 1000 ms hits the 1000 ms note; the farther note is listed first so a "first match wins" implementation would fail.)*
- [x] Double notes require two presses. *(Case d: simultaneous left+right, first press hits only left (combo 1), second press hits right (combo 2, score 600).)*
- [x] Timing thresholds match the contract. *(Case e: +90 ms → Good, 100 pts; case f: +200 ms → fully ignored outside the 120 ms window. Case a: delta 0 → Perfect, 300 pts.)*
- [x] Headless tests pass. *(36/36 checks across 6 cases; see Verification.)*

## Verification

Original plan (kept for reference):

~~~
godot --headless --path . --check-only -s res://scripts/gameplay/gameplay.gd
godot --headless --path . -s res://tools/tests/test_hit_evaluation.gd
~~~

**Deviation (documented per AGENTS.md §6 — neither command works as written in this codebase):**

- Command 1 fails with `SCRIPT ERROR: Compile Error: Identifier not found: ScoringSystem (gameplay.gd:113)` — autoload singletons are not registered when a script is run/checked with `-s`. This is pre-existing (gameplay.gd is untouched by this task; `note_base.gd` passes the same command, proving the mechanism works and only autoload-referencing scripts are affected).
- Command 2 cannot work because the test *requires* the autoloads; a `-s` script has no scene tree and no autoload globals.

Actual verification performed (2026-12-05):

~~~
# 1. Test-suite script compiles cleanly under -s (no autoload identifiers at compile time).
godot --headless --path . --check-only -s res://tools/tests/test_hit_evaluation.gd   → clean

# 2. Build the test runner scene from the builder (source of truth).
godot --headless --path . -s res://tools/builders/test_hit_evaluation_builder.gd      → tools/tests/test_hit_evaluation.tscn

# 3. Run the regression suite as the main scene (native autoloads available).
godot --headless --path . res://tools/tests/test_hit_evaluation.tscn --quit-after 300
   → 36/36 checks passed, "ALL TESTS PASSED", exit 0

# 4. Bounded runtime test — gameplay compiles and runs with zero SCRIPT ERROR.
godot --headless --path . --quit-after 180
   → chart spawns 8 notes, no errors (2 pre-existing exit-time ObjectDB/resource
     warnings, unrelated to this task; no tracked files were modified)

# 5. Full-game run to completion (also proves gameplay.gd compiles in normal mode).
godot --headless --path . --check-only res://scripts/gameplay/gameplay.gd
   → ran the whole song to "Game finished", zero errors
~~~

## Pitfalls

- Do not `break` after calling `note.hit()` on a wrong side; filter before the loop body.
- Do not use array index as note identity.
- Do not reset combo on ignored input.

## Handoff

The test script becomes a regression suite for Phase 2 and later.

## Completion Notes (2026-12-05)

- **Step 1 (replace `evaluate_hit` if it differs): not needed.** The existing
  implementation already satisfies the contract and `docs/00-project-contracts.md`
  (which overrides this doc where they differ). Two intentional differences from
  the pseudo-code above: it compares `abs(timing_delta_ms)` (signed comparison
  would prefer the furthest-future note), and quality is reported through
  `ScoringSystem.judgment_emitted(kind)` rather than a `note_judged` signal.
  It also skips notes already `is_hit`/`is_missed` (line 338), which the
  pseudo-code omits but which case (d) depends on.
- **Harness design** (`tools/tests/test_hit_evaluation.gd` + builder):
  - The gameplay instance is created detached (never `add_child`ed), so
    `_ready()` never auto-starts audio/chart spawning; `_game_state` defaults
    to `PLAYING`.
  - Song time is driven by setting `_local_elapsed_ms` directly (AudioManager
    never plays, so `_get_song_time_ms()` falls back to it).
  - Notes are injected into the live array returned by `get_active_notes()`
    and parented to the test node so `mark_hit()`'s deferred `queue_free()`
    does not disturb synchronous assertions.
  - Autoloads are reached at runtime via `get_node("/root/...")` and
    `load()` so the script also compiles under `-s` for the builder.
- **Test cases** map 1:1 to Implementation Steps 2–6 (cases a–f), including
  adversarial ordering (wrong-side/farther notes listed first) so a naive
  `break`-on-first-match or signed-delta implementation would fail.
