# Task 7 — Mixed Test Beatmap

> **Phase:** Phase 2 — Two-Zone Polish  
> **Status:** ✅ DONE (2026-12-06)  
> **Issue:** #68  
> **Branch:** `feature/p2-task7-mixed-beatmap`  
> **Depends on:** Tasks 1–2  
> **Blocks:** Task 8

## Goal

Create a deterministic mixed chart for testing doubles, rapid sequences, and side routing.

## Non-goals

- No JSON beatmap model; Phase 3.
- No editor; Phase 4.

## Preconditions

- Gameplay accepts an `Array[Dictionary]` chart.
- Hit evaluation is side-aware.

## Files and Contracts

- `scripts/gameplay/test_chart_mixed.gd` — returns `Array[Dictionary]`.
- `scripts/gameplay/gameplay.gd` — optional `use_mixed_chart` export.

Public API / data shape:

~~~
# Each entry has exactly two keys: time (int ms) and side ("left"|"right").
# A double is two entries with the same time and different sides.
[
    {"time": 1000, "side": "left"},
    {"time": 1500, "side": "right"},
    {"time": 2000, "side": "left"},
    {"time": 2000, "side": "right"},  # double
    {"time": 2300, "side": "left"},
    {"time": 2400, "side": "right"},
    {"time": 2500, "side": "left"},
]
~~~

## Implementation Steps

1. Create at least 30 entries spanning 10–15 seconds.
2. Alternate left/right for the basic pattern.
3. Add at least 3 doubles as separate entries with the same `time`.
4. Add at least 2 rapid sequences of 3+ notes within 500 ms.
5. Sort by `time`; keep entries as dictionaries with exactly `time` and `side`.
6. Add a `get_mixed_chart() -> Array[Dictionary]` function that returns a duplicate.
7. Wire `gameplay.gd` to use it when `use_mixed_chart` is true.

## Acceptance Criteria

- [x] Chart has ≥ 30 notes and is sorted.
- [x] At least 3 doubles exist (same time, different side).
- [x] At least 2 rapid sequences exist.
- [x] No dictionary has duplicate `side` keys.
- [x] Gameplay can load the chart without errors.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/gameplay/test_chart_mixed.gd
godot --headless --path . --quit-after 600
~~~

### Result (2026-12-06, branch `feature/p2-task7-mixed-beatmap`)

- `godot --headless --path . res://tools/tests/test_mixed_chart.tscn` → **19/19 checks passed**, `ALL TESTS PASSED`, exit 0, zero `SCRIPT ERROR` lines. Covers: data shape (35 entries, exactly `time`+`side` keys, int ms, valid sides, no negatives), source scan for duplicate-key entry literals (35 literals, none repeats a key), sorted ascending + 12 s span (1000 → 13000 ms), strict left/right alternation, 4 doubles (same time, different sides; no same-side duplicates), ≥ 2 rapid sequences (designed runs at 4250–4550 ms and 7500–7800 ms), deep-duplicate isolation of `get_mixed_chart()`, and gameplay integration (`use_mixed_chart=true` loads the chart entry-for-entry; default keeps the shipped 1250 → 18000 ms chart).
- `godot --headless --path . --quit-after 600` → gameplay boots, shipped chart loads (30 notes), notes spawn; zero `SCRIPT ERROR` (exit-time resource-leak warnings are pre-existing baseline noise).
- Regressions: `test_rank_screen` 47/47, `test_drum_flash` 21/21, `test_hit_evaluation` 36/36, `test_hit_effect` 20/20, `test_combo_animation` 43/43 (one transient headless-timing flake on first run; clean re-run).
- `godot --headless --path . --check-only -s res://scripts/gameplay/test_chart_mixed.gd` → exit 0, no parse errors. (`gameplay.gd` cannot be `--check-only`-checked in `-s` mode because autoload identifiers like `ScoringSystem` don't resolve there — pre-existing on `main` too; it is verified via the test scene and runtime runs instead.)

## Pitfalls

- Do not write `{"time": 2000, "side": "left", "side": "right"}`; the second key overwrites the first.
- Do not use floats for `time`; use int milliseconds.

## Handoff

Phase 2 Task 8 uses this chart for the full-song test; Phase 3 replaces it with generated charts.
