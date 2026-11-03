# Task 6 — High Score Comparison & Display

## Summary
Implement high score comparison logic and display in the song browser — show best scores and track new high score achievements.

## Description
When the player finishes a song, if their score beats the previous best for that beatmap, it's displayed as a "New High Score!" on the rank screen. The song browser shows each song's best score and combo.

## Acceptance Criteria
- [ ] After gameplay, rank screen checks if the new score > stored best score.
- [ ] If it's a new high score: display "NEW HIGH SCORE!" banner in gold.
- [ ] If not: display "Best: {previous_best_score}" below the score.
- [ ] Song browser shows best score on each beatmap entry.
- [ ] Best score includes: score, combo, accuracy, and date achieved.
- [ ] Tied high scores (equal to best) are not flagged as "new."
- [ ] High score data persists across game sessions.

## Implementation Notes
- Comparison in rank screen:
  ```gdscript
  var best: Dictionary = SaveManager.get_best_score(beatmap_slug)
  if score > best.score:
      SaveManager.save_score(beatmap_slug, score, combo, accuracy)
      show_new_high_score_banner()
  ```
- Song browser reads best scores via `SaveManager.get_best_score()`.
- Format date: `Time.get_datetime_string_from_system()` or store as timestamp.
- Consider adding a "Leaderboard" column placeholder for future online features.

## Dependencies
- Phase 5: Task 2 (Song Browser)
- Phase 5: Task 4 (Save Manager)
- Phase 2: Task 6 (Rank Screen)
