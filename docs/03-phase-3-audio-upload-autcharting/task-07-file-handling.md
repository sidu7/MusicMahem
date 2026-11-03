# Task 7 — File Handling & Format Conversion

## Summary
Implement file copying and format conversion — ensure uploaded audio files are safely stored in the project's assets directory in a playable format.

## Description
Users upload audio files in various formats (MP3, OGG, WAV, FLAC, M4A). The game must copy the file to a safe location, convert to a Godot-playable format (OGG Vorbis) if necessary, and handle the file metadata (title, artist) for the beatmap.

## Acceptance Criteria
- [ ] Uploaded files are copied to `user://songs/` directory (user data, not project).
- [ ] Non-OGG files are converted to OGG Vorbis for Godot playback.
- [ ] Original filename is preserved (with `.ogg` extension if converted).
- [ ] File size checked: reject files > 100 MB with a clear error message.
- [ ] Supported input formats: OGG, WAV, MP3, FLAC, M4A.
- [ ] Output is always OGG Vorbis (Godot 4 native format, good compression).
- [ ] Conversion progress reported to the upload wizard UI.

## Implementation Notes
- Use `DirAccess` to create the `user://songs/` directory.
- For conversion: use Godot's `AudioServer` import pipeline or a command-line tool (e.g., `ffmpeg`) if available.
- If no conversion library is available, only accept OGG/WAV natively and skip MP3/FLAC conversion for Phase 3.
- Store original file path reference for potential re-import.
- Use `FileAccess` for safe file I/O with error checking at each step.
- Clean up temporary files after conversion.

## Dependencies
- Phase 3: Task 3 (Upload Wizard Scene)
- Phase 3: Task 6 (Upload Wizard Logic)
