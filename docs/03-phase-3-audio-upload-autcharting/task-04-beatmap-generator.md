# Task 4 — Beatmap Generator

## Summary
Implement `beatmap_generator.gd` — converts detected beats into a playable note chart based on the selected difficulty level.

## Description
Given a list of beat timestamps and a difficulty setting, the beatmap generator creates a structured note chart. Each beat becomes a note (or double note), with density and pattern complexity varying by difficulty.

## Acceptance Criteria
- [ ] `generate_beatmap(beats: Array[int], difficulty: String) -> Dictionary` method.
- [ ] Each beat maps to a note with LEFT or RIGHT side assignment.
- [ ] Side assignment alternates (L, R, L, R) with occasional doubles at higher difficulties.
- [ ] Easy: every 4th beat is a double; Normal: every 3rd; Hard: every 2nd; Expert: every beat can be double.
- [ ] Returns a dictionary matching the beatmap data format (see Phase 1 Task 3).
- [ ] BPM-aware density: faster songs get more notes per measure at same difficulty.
- [ ] Handles edge case of zero or very few beats (returns minimal chart).

## Implementation Notes
- Difficulty parameters:
  ```gdscript
  var difficulty_params: Dictionary = {
      "Easy": {"double_rate": 0.25, "note_density": 1.0, "skip_rate": 0.3},
      "Normal": {"double_rate": 0.33, "note_density": 1.0, "skip_rate": 0.15},
      "Hard": {"double_rate": 0.5, "note_density": 1.0, "skip_rate": 0.0},
      "Expert": {"double_rate": 0.7, "note_density": 1.0, "skip_rate": 0.0},
  }
  ```
- Use a simple PRNG seeded per difficulty for consistent results.
- Side assignment: alternate L/R, but use double_rate to occasionally produce doubles.
- Consider rhythm patterns: for Expert, introduce 8th-note subdivisions on dense beats.
- Output format matches `gameplay.gd`'s expected chart format.

## Dependencies
- Phase 3: Task 1 (Beat Detector)
