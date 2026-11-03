# Task 8 — Save Beatmap

## Summary
Implement save functionality — write the edited beatmap JSON to disk with a user-confirmable filename.

## Description
When the user is satisfied with their chart, they save it. The save writes the beatmap data to a JSON file in the `beatmaps/` directory and makes it available in the song browser for playback.

## Acceptance Criteria
- [ ] "Save" button in the navigation bar saves the current beatmap.
- [ ] On first save: prompt for a filename (or auto-generate from song title + difficulty).
- [ ] On subsequent saves: overwrite the existing file without prompting.
- [ ] Saved file is valid JSON that can be re-loaded by `beatmap.gd`.
- [ ] Save path stored as `beatmaps/beatmap_{title}_{difficulty}.json`.
- [ ] File save error handled gracefully (show error dialog, don't crash).
- [ ] After save, show a brief "Saved!" confirmation message.

## Implementation Notes
- Use `beatmap.save_to_file(path)` from Task 5 of Phase 3.
- Auto-generate filename:
  ```gdscript
  var slug: String = title.to_lower().replace(" ", "_").replace("/", "_")
  var filename: String = "beatmap_%s_%s.json" % [slug, difficulty]
  var save_path: String = "user://beatmaps/%s" % filename
  ```
- Create `user://beatmaps/` directory if it doesn't exist.
- On save success: emit `saved` signal, optionally close editor or return to browser.
- Use `FileAccess.open()` with error checking.

## Dependencies
- Phase 3: Task 5 (Beatmap Data Model)
- Phase 4: Task 1 (Beatmap Editor Core)
