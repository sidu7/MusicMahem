# Task 4 — Beatmap Generator

> **Phase:** Phase 3 — Audio Upload & Auto-Charting  
> **Status:** ⬜ TODO  
> **Issue:** #73  
> **Branch:** `feature/p3-task4-beatmap-generator`  
> **Depends on:** Task 1  
> **Blocks:** Task 6, Phase 4 Task 9

## Goal

Convert detected beats into deterministic note charts for Easy, Normal, Hard, and Expert.

## Non-goals

- No audio analysis.
- No manual editing; Phase 4.

## Preconditions

- Beat timestamps are sorted integer ms.
- Read the beatmap schema in `docs/00-project-contracts.md`.

## Files and Contracts

- `scripts/audio/beatmap_generator.gd` — `class_name BeatmapGenerator extends RefCounted`.
- `tools/tests/test_beatmap_generator.gd` — determinism/density test.

Public API / data shape:

~~~
class_name BeatmapGenerator
extends RefCounted

const DIFFICULTIES: Array[String] = ["Easy", "Normal", "Hard", "Expert"]

static func generate(beats_ms: Array, difficulty: String, bpm: float, seed_value: int = 0) -> Array:
    # Returns Array[Dictionary] with {"time": int, "side": "left"|"right"}
    # Sorted by time, no duplicate (time, side).
~~~

## Implementation Steps

1. Validate `difficulty`; fall back to `"Normal"` with a warning.
2. Set density parameters: Easy skip 50%, Normal skip 15%, Hard skip 0%, Expert skip 0% + offbeat additions.
3. Use `RandomNumberGenerator` with `seed = hash(difficulty) + seed_value` for deterministic results.
4. Alternate sides starting with left. For a double, emit two entries at the same time with different sides.
5. Double rate: Easy every 8th note, Normal every 6th, Hard every 4th, Expert every 2nd.
6. Enforce minimum spacing: Easy 200 ms, Normal 150 ms, Hard 100 ms, Expert 80 ms; drop notes that are too close.
7. For BPM > 160, increase Easy/Normal skipping; for BPM < 80, add offbeats only on Hard/Expert.
8. Sort by time, then side (`left` before `right`).
9. Return an empty array for empty input; do not crash.

## Acceptance Criteria

- [ ] Same input + difficulty + seed → identical output.
- [ ] Easy has the fewest notes; Expert has the most.
- [ ] At least one double exists on Normal/Hard/Expert for a 60-second 120 BPM input.
- [ ] No note is closer than the difficulty's minimum spacing.
- [ ] All notes use only `left`/`right` and integer ms.
- [ ] Empty input returns an empty array.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/audio/beatmap_generator.gd
godot --headless --path . -s res://tools/tests/test_beatmap_generator.gd
~~~

## Pitfalls

- Do not use the global RNG without a seed; results must be reproducible.
- Do not emit a double as one dictionary with two `side` keys.
- Do not generate notes before 0 ms.

## Handoff

Task 6 calls `generate()` after detection; Phase 4 Task 9 reuses it for regeneration.
