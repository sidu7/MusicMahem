# Task 5 — Beatmap Data Model

## Summary
Implement `beatmap.gd` — a data model class with JSON serialization for storing and loading beatmap data.

## Description
The beatmap class represents the structured data for a playable song chart. It stores metadata (title, artist, BPM, difficulty) and the note list. It must serialize to and deserialize from JSON for persistence.

## Acceptance Criteria
- [ ] `beatmap.gd` extends `RefCounted` as a data-only class.
- [ ] Properties: `title: String`, `artist: String`, `bpm: float`, `difficulty: String`, `notes: Array[Dictionary]`.
- [ ] `to_json() -> String` serializes the beatmap to a JSON string.
- [ ] `from_json(json_string: String) -> bool` deserializes and returns success/failure.
- [ ] `save_to_file(path: String) -> bool` writes JSON to disk.
- [ ] `load_from_file(path: String) -> bool` reads JSON from disk.
- [ ] Validates note format on load (must have `time` and `side` keys).
- [ ] Returns `false` from `from_json` on invalid/malformed JSON.

## Implementation Notes
- JSON structure:
  ```json
  {
      "title": "Song Name",
      "artist": "Artist",
      "bpm": 128.0,
      "difficulty": "Normal",
      "notes": [
          {"time": 1000, "side": "left"},
          {"time": 1500, "side": "right"}
      ]
  }
  ```
- Use Godot's `JSON.parse()` and `JSON.stringify()` for serialization.
- Store beatmaps as `.json` files in the `beatmaps/` directory.
- Filename format: `beatmap_{song_slug}_{difficulty}.json`.
- Consider adding a `version: int` field for future schema migrations.

## Dependencies
- None (standalone data class)
