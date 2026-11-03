# Task 7 — Mixed Test Beatmap

## Summary
Create a hardcoded beatmap with mixed LEFT/RIGHT notes for thorough testing of the two-zone gameplay.

## Description
Phase 1 used a simple single-side test chart. Phase 2 requires a more complex beatmap that alternates between LEFT and RIGHT notes at varying intervals, including double hits (simultaneous left+right) and rapid sequences.

## Acceptance Criteria
- [ ] `test_beatmap_mixed.gd` (or embedded array) contains at least 30 notes.
- [ ] Notes alternate between LEFT and RIGHT sides.
- [ ] Includes at least 3 double-note entries (simultaneous left + right).
- [ ] Includes at least 2 rapid sequences (3+ notes within 500ms).
- [ ] Time range: 10 seconds of notes (for quick testing).
- [ ] Chart can be loaded by `gameplay.gd` as an alternative to the Phase 1 test chart.

## Implementation Notes
- Format as an array of dictionaries:
  ```gdscript
  var mixed_chart: Array[Dictionary] = [
      {"time": 1000, "side": "left"},
      {"time": 1500, "side": "right"},
      {"time": 2000, "side": "left", "side": "right"},  # double note
      {"time": 2500, "side": "left"},
      {"time": 2500, "side": "right"},  # same time = double
      {"time": 3000, "side": "right"},
      {"time": 3100, "side": "left"},
      {"time": 3200, "side": "right"},  # rapid sequence
      {"time": 3300, "side": "left"},
      {"time": 3400, "side": "right"},
  ]
  ```
- `gameplay.gd` should accept a chart parameter to swap test charts.
- Use this chart for manual QA testing of side-aware input, drum animation, hit effects, and combo tracking.

## Dependencies
- Phase 1: Task 3 (Gameplay Loop)
- Phase 2: Task 1 (Left/Right Note Types)
- Phase 2: Task 2 (Side-Aware Input Manager)
