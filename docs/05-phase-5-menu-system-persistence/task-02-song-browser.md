# Task 2 — Song Browser

## Summary
Implement `song_browser.gd` — a list view of all available beatmaps with metadata display and score info.

## Description
The song browser lists all saved beatmaps with their title, artist, difficulty, and best score. The player selects a song to play, and can navigate back to the main menu from here.

## Acceptance Criteria
- [ ] Displays all beatmap files from `user://beatmaps/` directory.
- [ ] Each entry shows: title, artist, difficulty, best score, best combo.
- [ ] Entries sorted by title (default) or by best score option.
- [ ] Clicking an entry loads and starts the selected beatmap's gameplay.
- [ ] "Best Score" shown as "— " if no score exists yet for that beatmap.
- [ ] "Back" button returns to the main menu.
- [ ] Empty state message when no beatmaps exist: "No songs yet — upload one!"

## Implementation Notes
- Scan `user://beatmaps/` using `DirAccess.open("user://beatmaps/")`.
- Parse each `.json` file to extract metadata for display.
- Read high scores from the save manager (Task 4).
- List item format:
  ```
  [Song Title] — [Difficulty]  ★ Best: 12,340
  ```
- Use a `ItemList` or a custom ` VBoxContainer` with button rows.
- Click handler: `gameplay.gd` loads the selected beatmap's note list.
- Consider adding a thumbnail/icon column (placeholder for Phase 5).

## Dependencies
- Phase 3: Task 5 (Beatmap Data Model)
- Phase 5: Task 4 (Save Manager)
