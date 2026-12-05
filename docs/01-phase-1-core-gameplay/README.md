# Phase 1 — Core Gameplay

> **Status:** ✅ Done — stabilization gate passed 2026-12-05 (53/53 validator checks + full headless playthrough). Phase 2 is unblocked.

Read `docs/00-project-contracts.md` and `docs/implementation-phases.md` first. This phase has two parts:

1. **Stabilization gate** (R1–R6 in `implementation-phases.md`) — fix the existing Phase 1 code. ✅ **Passed.**
2. **Original tasks 1–10** — keep the task docs as the reference specification. ✅ **All verified.**

---

## Task Order

| # | Task | Primary files | Status | Depends on |
|---|------|---------------|--------|------------|
| 1 | Project structure | `project.godot`, folders | ✅ Done | — |
| 2 | Note base class | `scripts/gameplay/note_base.gd`, `scenes/note_base.tscn` | ✅ Done | 1 |
| 3 | Gameplay loop | `scripts/gameplay/gameplay.gd` | ✅ Done | 2 |
| 4 | Input manager | `scripts/core/input_manager.gd` | ✅ Done (action-based) | 2, 3 |
| 5 | Scoring system | `scripts/core/scoring_system.gd` | ✅ Done (combo fixed) | 2 |
| 6 | HUD | `scripts/ui/hud.gd`, `scenes/hud.tscn` | ✅ Done (wired in UILayer) | 5 |
| 7 | Judgment display | `scripts/ui/judgment.gd`, `scenes/judgment.tscn` | ✅ Done (signal wiring fixed) | 5 |
| 8 | Gameplay scene | `scenes/gameplay.tscn`, builder | ✅ Done (rebuilt) | 2–7, 9 |
| 9 | Drum visual | `scripts/ui/drum_visual.gd`, `scenes/drum.tscn` | ✅ Done (colors corrected) | 1 |
| 10 | Audio manager | `scripts/core/audio_manager.gd` | ✅ Done (integrated) | 1 |

Canonical issues: **#53–#61**. Older #1–#10 are the closed originals; do not recreate them. The canonical set has no dedicated Input Manager issue — track Task 4 under the stabilization gate and mention #56 in the PR if needed. **Issue status updates with verification evidence are still pending (require human approval).**

---

## Stabilization Order

1. **R1** — `GameConstants`, input actions, SFX bus. ✅
2. **R2** — scoring + judgment signals. ✅
3. **R3** — timing, hit evaluation, cleanup. ✅
4. **R4** — rebuild gameplay scene. ✅
5. **R5** — audio integration + generated click track. ✅
6. **R6** — validation script + headless smoke test. ✅

Do not reorder R1–R3; later tasks depend on the contracts.

---

## Shared Files

| File | Purpose |
|------|---------|
| `scripts/core/game_constants.gd` | All shared numeric constants |
| `scripts/core/audio_manager.gd` | Autoload; song clock and playback |
| `scripts/core/input_manager.gd` | Autoload; action → hit request |
| `scripts/core/scoring_system.gd` | Autoload; score/combo/accuracy/judgment |
| `scripts/gameplay/note_base.gd` | Note data + movement + hit/miss signals |
| `scripts/gameplay/gameplay.gd` | Spawn, judge, finish |
| `scripts/ui/hud.gd` | Score/combo/accuracy display |
| `scripts/ui/judgment.gd` | Perfect/Good/Miss text |
| `scripts/ui/drum_visual.gd` | Procedural drum + flash |
| `tools/builders/gameplay_builder.gd` | Source of truth for gameplay scene |

---

## Integration Test (Phase 1 exit) — verified 2026-12-05

~~~powershell
godot --headless --path . -s res://tools/generate_test_audio.gd
godot --headless --path . --import   # required: headless ResourceLoader cannot see un-imported WAVs
godot --headless --path . -s res://tools/validate_project.gd   # expect: PASS — 53 checks, 0 failures
godot --headless --path .                                            # full playthrough: 30 spawns + results + auto-quit
~~~

Note: `--check-only -s` does not register autoloads, so scripts referencing `ScoringSystem`/`AudioManager` identifiers fail standalone compile (pre-existing engine behavior). The full headless run above is the authoritative check.

Manual check:
1. Launch the game.
2. Confirm notes spawn on the right and reach the drum on the click.
3. Press D for left notes and K for right notes.
4. Confirm Perfect/Good/Miss text, score, and combo.
5. Miss a note; confirm combo resets.
6. Wait for the song to finish; confirm no errors.

**Exit:** all boxes in the Phase 1 exit criteria in `docs/implementation-phases.md` are checked and the issues are updated with evidence.

---

## Common Pitfalls

- `owner` must be the scene root when packing, not an intermediate `CanvasLayer`.
- `ScoringSystem.perfect_hit` is a method, not a signal. Use `judgment_emitted`.
- Combo must increment from 0 to 1 on the first hit.
- A wrong-side press must not consume a correct-side note.
- Note positions must come from song time, not `position.x -= speed * delta`.
- `AudioStreamOggVorbis` has no PCM `data` property; WAV is the analysis format.
- The drum and hit zone must share `(280, 360)`.
- Newly generated `.wav` files need `godot --headless --path . --import` before headless `ResourceLoader.load()` can see them.
- Headless dummy audio can freeze `get_playback_position()`; `AudioManager` falls back to delta accumulation (see contracts §15).
