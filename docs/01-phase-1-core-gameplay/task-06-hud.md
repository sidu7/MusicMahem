# Task 6 — HUD (Score & Combo Display)

## Summary
Implement `hud.gd` — a basic HUD overlay showing score and combo count during gameplay.

## Description
The HUD overlays the gameplay scene with real-time feedback: score (top-right) and combo count (center). It reads values from `scoring_system.gd`.

## Acceptance Criteria
- [ ] `hud.gd` is a `CanvasLayer` with a `Label` for score and a `Label` for combo.
- [ ] Score label: right-aligned, monospace font.
- [ ] Combo label: centered, larger font, hidden when combo is 0.
- [ ] Both labels update on `score_changed` and `combo_changed` signals.
- [ ] Visible during `PLAYING` and `PAUSED`; hidden during `FINISHED`.

## Implementation Notes
- Use `CanvasLayer` to render above all game elements.
- Score at `AnchorPreset.RIGHT_TOP`; combo at `AnchorPreset.CENTER_CENTER`.
- Use `add_theme_font_size_override` for combo label (e.g., 48px).
- Combo text includes "x" suffix: "25x".
- Basic system font for Phase 1; fancy fonts in Phase 6.

## Dependencies
- Task 1 (Project Structure)
- Task 5 (Scoring System)
