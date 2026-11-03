# Task 6 — Rank Screen

## Summary
Implement `rank_screen.gd` — an end-of-song screen displaying the player's rank (S/A/B/C/D) and detailed stats.

## Description
After a song finishes, the rank screen shows the final score, combo, accuracy, and a letter grade. It provides a clear summary of performance and serves as the transition point back to the song browser (Phase 5) or a replay.

## Acceptance Criteria
- [ ] `rank_screen.gd` is a `Control` scene with rank label, score label, combo label, accuracy bar, and breakdown.
- [ ] Displays letter rank: S (95%+), A (80%+), B (65%+), C (50%+), D (<50%).
- [ ] Rank letter is large, centered, and color-coded (S=gold, A=green, B=blue, C=orange, D=gray).
- [ ] Shows final score, max combo, perfects, goods, and misses.
- [ ] Accuracy shown as a percentage (e.g., "92.3%").
- [ ] Screen fades in over 0.5s when song ends.
- [ ] "Back" button to return to main menu or browser (placeholder button for Phase 2).

## Implementation Notes
- Scene hierarchy:
  ```
  RankScreen (Control)
  ├── Overlay (ColorRect, semi-transparent black)
  ├── RankLabel (Label — big letter grade)
  ├── ScoreLabel (Label)
  ├── StatsPanel ( VBoxContainer)
  │   ├── Accuracy bar
  │   ├── Combo stat
  │   ├── Perfects stat
  │   ├── Goods stat
  │   └── Misses stat
  └── BackButton (Button)
  ```
- Read final stats from `scoring_system.get_results()`.
- Use `Tween` for fade-in: animate `modulate.a` from 0 to 1.
- For Phase 2, "Back" button just prints a message; wired to browser in Phase 5.

## Dependencies
- Phase 1: Task 5 (Scoring System)
