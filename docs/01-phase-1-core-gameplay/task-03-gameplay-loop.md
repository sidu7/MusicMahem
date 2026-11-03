# Task 3 — Gameplay Loop & Note Spawning

## Summary
Implement `gameplay.gd` — the main game controller that manages note spawning from a hardcoded chart, runs the game loop, and coordinates with audio.

## Description
`gameplay.gd` is the central controller for a single play session. It loads a beatmap, spawns notes at correct time offsets, tracks game state, and triggers end-of-song logic.

## Acceptance Criteria
- [ ] `gameplay.gd` extends `Node2D` and serves as the root of the gameplay scene.
- [ ] Notes spawn from a hardcoded test chart (array of time entries).
- [ ] Notes spawn off-screen right at the correct time offset.
- [ ] Game auto-starts when audio begins.
- [ ] When all notes are evaluated, game transitions to "finished" state.
- [ ] Pause toggle via Escape key.
- [ ] Game state: `PLAYING`, `PAUSED`, or `FINISHED`.

## Implementation Notes
- Hardcoded chart example:
  ```gdscript
  var test_chart: Array[Dictionary] = [
      {"time": 1000, "side": "left"},
      {"time": 1500, "side": "right"},
      {"time": 2000, "side": "left"},
  ]
  ```
- Use `AudioStreamPlayer.play(offset_ms)` for playback.
- Track `elapsed_ms: float` in `_process`; spawn notes when elapsed matches chart entry time.
- Use `note_pool: PackedScene` to instantiate notes via `instantiate()`.
- Track active notes in an `Array[Node2D]`, remove on `queue_free`.

## Dependencies
- Task 1 (Project Structure)
- Task 2 (Note Base Class)
