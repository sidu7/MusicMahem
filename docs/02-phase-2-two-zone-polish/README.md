# Phase 2 — Two-Zone Polish

> **Status:** ✅ Phase 2 complete — 8/8 tasks done; exit Integration Test PASSED 2026-12-06 (7/7 headless suites, 203/203 checks, main @ `e803b32`). Task 1 (note visuals) ✅ DONE 2026-12-05; Task 2 (side-aware input verification) ✅ DONE 2026-12-05 (36/36 headless checks, `tools/tests/test_hit_evaluation.tscn`); Task 3 (drum hit animation) ✅ DONE 2026-12-05 (21/21 headless checks, `tools/tests/test_drum_flash.tscn`; 36/36 regression); Task 4 (hit effect) ✅ DONE 2026-12-05 (20/20 headless checks, `tools/tests/test_hit_effect.tscn`; 36/36 + 21/21 regression); Task 5 (combo animation) ✅ DONE 2026-12-05 (43/43 headless checks, `tools/tests/test_combo_animation.tscn`; 36/36 + 21/21 + 20/20 regression); Task 6 (rank screen) ✅ DONE 2026-12-05 (47/47 headless checks, `tools/tests/test_rank_screen.tscn`; 36/36 + 21/21 + 20/20 + 43/43 regression); Task 7 (mixed test beatmap) ✅ DONE 2026-12-06 (19/19 headless checks, `tools/tests/test_mixed_chart.tscn`; 47/47 + 36/36 + 21/21 + 20/20 + 43/43 regression); Task 8 (real audio testing) ✅ DONE 2026-12-06 (17/17 headless checks, `tools/tests/test_real_audio.tscn`; full 60 s playthrough of the regenerated 120 BPM click track, drift ≤ 0.7 ms at the 1 s / 30 s / 59.5 s checkpoints, 118/118 perfect, rank S, 0 orphans; 19/19 + 47/47 + 36/36 + 21/21 + 20/20 + 43/43 regression). Next: Phase 3 (unblocked — Phase 2 gate passed).

Read `docs/00-project-contracts.md`, `docs/implementation-phases.md`, and `docs/01-phase-1-core-gameplay/README.md` first.

**Goal:** Make the two-zone game feel complete: distinct left/right feedback, hit effects, combo animation, rank screen, and real-audio testing.

---

## Task Order

| # | Task | Primary files | Depends on |
|---|------|---------------|------------|
| 1 | Note visuals | `scripts/gameplay/note_base.gd`, `scenes/note.tscn` | Phase 1 R4 |
| 2 | Side-aware input verification | `scripts/gameplay/gameplay.gd`, `scripts/core/input_manager.gd` | 1 |
| 3 | Drum hit animation | `scripts/ui/drum_visual.gd` | Phase 1 R4 |
| 4 | Hit effect | `scenes/hit_effect.tscn`, `scripts/gameplay/hit_effect.gd` | 1, 3 |
| 5 | Combo animation | `scripts/ui/hud.gd` | Phase 1 R2 |
| 6 | Rank screen | `scenes/rank_screen.tscn`, `scripts/ui/rank_screen.gd` | Phase 1 R2 |
| 7 | Mixed test beatmap | `scripts/gameplay/test_chart_mixed.gd` | 1, 2 |
| 8 | Real-audio test | `assets/audio/test_120bpm.wav`, chart data | 1–7 |

Canonical issues: **#62–#69**.

---

## Shared Contracts

- One note scene only. Set `side` and body color at spawn; do not duplicate the note script.
- Left = red, right = blue everywhere (notes, drum halves, hit effects).
- Hit zone = `(280, 360)`.
- All hit feedback is triggered by `Gameplay.note_judged(kind)` or `NoteBase.hit_emitted(note)`; do not poll state.
- Rank thresholds live in `ScoringSystem.get_rank()`; the rank screen only displays them.

---

## Integration Test (Phase 2 exit)

1. Play the mixed chart: 30+ notes, at least 3 doubles, at least 2 rapid runs.
2. Confirm left notes only respond to D and right notes only to K.
3. Confirm the correct drum half flashes and the correct hit ring appears.
4. Build a 20+ combo; confirm the HUD pulses at milestones.
5. Miss; confirm combo resets and no pulse plays.
6. Finish the song; confirm the rank screen shows score, max combo, accuracy, and rank.
7. Play the generated 120 BPM test track; confirm notes stay on the clicks for at least 60 seconds.

**Exit:** all Phase 2 exit criteria in `docs/implementation-phases.md` pass.

### Results — ✅ PASSED 2026-12-06 (main @ `e803b32`)

All seven steps verified headlessly by the regression suites (run as main scenes; exit 0 each):

| Step | Proof | Result |
|------|-------|--------|
| 1. Mixed chart end-to-end (30+ notes, 3+ doubles, 2+ rapid runs) | `test_mixed_chart.tscn` | 19/19 |
| 2. Left notes only respond to D, right notes only to K | `test_hit_evaluation.tscn` | 36/36 |
| 3. Correct drum half flashes, correct hit ring appears | `test_drum_flash.tscn` + `test_hit_effect.tscn` | 21/21 + 20/20 |
| 4. 20+ combo; HUD pulses at milestones | `test_combo_animation.tscn` | 43/43 |
| 5. Miss resets combo; no pulse plays | `test_combo_animation.tscn` + `test_hit_evaluation.tscn` | 43/43 + 36/36 |
| 6. Rank screen shows score, max combo, accuracy, rank | `test_rank_screen.tscn` | 47/47 |
| 7. 120 BPM track; notes stay on clicks for 60 s | `test_real_audio.tscn` | 17/17 — drift ≤ 0.7 ms @ 1 s/30 s/59.5 s, 118/118 perfect, rank S, 0 orphans |

Gate note: the first battery run (HEAD `a7c3590`) flaked in `test_combo_animation` case (a) — a fixed-instant mid-pulse sample overshot the 0.2 s pulse under frame hitch (42/43 twice, then 43/43 idle). Hardened to per-frame polling in PR #126 (issue #125); re-run clean. No product regressions.

---

## Common Pitfalls

- Do not create `left_note.gd` / `right_note.gd` copies of the note script.
- Do not put side checks only in the note; filter by side in `evaluate_hit` so a wrong-side press cannot block a correct note.
- Hit effect nodes must free themselves; otherwise they accumulate.
- Rank screen must read `ScoringSystem.get_results()` once at song end, not every frame.
- A double note is two entries with the same `time` and different `side`; never use duplicate dictionary keys.
