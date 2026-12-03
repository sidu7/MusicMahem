# Phase 6 — Cat Theme & Polish

> **Status:** ⬜ Not started. **Blocked by Phase 5.**

Read `docs/00-project-contracts.md` first.

**Goal:** Cat-themed presentation, SFX, Android touch, and release builds — without breaking gameplay.

---

## Asset Policy

- **No copyrighted assets.** Use procedural `_draw()` shapes for Phase 6 art unless a licensed asset is added to `assets/` with its license file.
- All generated art must be replaceable by a `Texture2D` later; keep the node names stable.
- If a font is added, include its license in `assets/fonts/LICENSE.txt`; otherwise use Godot's default font.
- If an SFX file is missing, log a warning and skip playback; do not crash.
- Placeholder SFX may be synthesized by `tools/generate_placeholder_sfx.gd`.

---

## Art Guide (summary)

| Element | Colors | Notes |
|---------|--------|-------|
| Cat base | Ginger `#E8A15B` | Warm orange |
| Left zone | Red `#E63946` | LEFT / D |
| Right zone | Blue `#3A86FF` | RIGHT / K |
| Outline | Dark brown `#3B2A20` | 3–4 px |
| Background wall | `#2B2140` | Dim purple |
| Floor | `#3A2A22` | Dark brown |
| Accent | Cream `#FFF3D6` | Whiskers, highlights |

Cat face layout:
- Two triangular ears on top.
- Two eyes, one in each colored half.
- A mouth that changes: neutral, happy, sad.
- Blink every 3–8 seconds.
- Ears wiggle on hit.

---

## Task Order

| # | Task | Primary files | Depends on |
|---|------|---------------|------------|
| 1 | Cat drum art | `scripts/ui/drum_visual.gd` | Phase 5 |
| 2 | Paw-pad notes | `scripts/gameplay/note_visual.gd`, `scenes/note.tscn` | Phase 5 |
| 3 | Hit sparkles | `scenes/hit_sparkle.tscn`, `scripts/gameplay/hit_sparkle.gd` | 1 |
| 4 | Stylized judgment | `scripts/ui/judgment.gd`, `assets/fonts/` | Phase 5 |
| 5 | Combo milestones | `scripts/ui/hud.gd`, `scenes/combo_cat.tscn` | 4 |
| 6 | Cat room background | `scenes/cat_room_background.tscn`, script | Phase 5 |
| 7 | Hit SFX | `scripts/core/audio_manager.gd`, `assets/sfx/` | Phase 5 |
| 8 | Cat SFX | `scripts/ui/cat_sfx.gd`, `assets/sfx/` | 7 |
| 9 | Android touch | `scripts/core/input_manager.gd` | 1 |
| 10 | Export presets | `export_presets.cfg`, `project.godot` | all |
| 11 | Bug/perf pass | all | all |

Canonical issues: **#93–#103**.

---

## Integration Test (Phase 6 exit)

1. Play a full song: cat drum, paw notes, sparkles, judgment, combo milestones, background.
2. Confirm the cat expressions change on hit/miss and blink periodically.
3. Confirm SFX play on the SFX bus and the volume slider works.
4. Run on Android: tap left/right; confirm multi-touch doubles.
5. Export Windows and Android; launch both; play a song.
6. Run a 5-minute session; check FPS, memory, orphan nodes, and audio sync.
7. Confirm no missing-asset errors in the output.

**Exit:** all Phase 6 exit criteria in `docs/implementation-phases.md` pass.

---

## Common Pitfalls

- Do not block gameplay on art; procedural shapes are the baseline.
- Do not add a 50 ms minimum touch duration; it adds input latency. Debounce duplicate events instead.
- `InputEventScreenTouch` has `index`; track each finger separately for multi-touch.
- Particle nodes must free themselves or be pooled.
- Android export requires the Android SDK and a debug keystore; document the setup in the task.
- Keep the background dim; notes must remain readable.
