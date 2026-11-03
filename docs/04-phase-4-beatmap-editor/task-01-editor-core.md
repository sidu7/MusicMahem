# Task 1 — Beatmap Editor Core

## Summary
Implement `beatmap_editor.gd` — the main script for the beatmap editor scene that manages the playhead, note list, and editing state.

## Description
The beatmap editor allows users to review and manually edit auto-generated note charts. The editor plays the audio, displays a timeline with beat markers, and allows adding, deleting, and moving notes.

## Acceptance Criteria
- [ ] `beatmap_editor.gd` extends `Control` and serves as the editor root.
- [ ] Loads a beatmap (either auto-generated or a saved file).
- [ ] Plays the associated audio file with transport controls (play, pause, seek).
- [ ] Displays a moving playhead synced to audio playback position.
- [ ] Shows all notes from the beatmap on the timeline as markers.
- [ ] Editing state tracked: `is_editing: bool`, `is_playing: bool`.
- [ ] "Save" and "Cancel" buttons at the bottom.

## Implementation Notes
Scene structure:
```
BeatmapEditor (Control)
├── TransportBar (HBoxContainer — play/pause/stop + time display)
├── TimelineArea (Container)
│   ├── Timeline (custom Control — draws beat markers and notes)
│   └── Playhead (Node2D or Line2D)
├── NoteList (ItemList or custom list)
└── NavigationBar (HBoxContainer — save, cancel, regenerate)
```
- Use `AudioStreamPlayer.play()` for playback, track position via `stream_position`.
- Playhead position = `audio_player.get_playback_position() * timeline_width`.
- Store beatmap as a `Beatmap` resource instance.

## Dependencies
- Phase 3: Task 5 (Beatmap Data Model)
