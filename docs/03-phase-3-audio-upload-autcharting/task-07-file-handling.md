# Task 7 — File Handling and Format Conversion

> **Phase:** Phase 3 — Audio Upload & Auto-Charting  
> **Status:** ⬜ TODO  
> **Issue:** #75  
> **Branch:** `feature/p3-task7-file-handling`  
> **Depends on:** Tasks 3, 6  
> **Blocks:** Task 8

## Goal

Copy uploads into `user://songs/`, validate size/extension, and convert OGG/MP3 to WAV for analysis when ffmpeg is available.

## Non-goals

- No pure-GDScript OGG/MP3 decoder.
- No cloud storage.

## Preconditions

- Task 6 flow exists.
- `ffmpeg` may or may not be installed; handle both.

## Files and Contracts

- `scripts/audio/audio_file_service.gd` — `class_name AudioFileService extends RefCounted`.

Public API / data shape:

~~~
class_name AudioFileService
extends RefCounted

const MAX_BYTES: int = 100 * 1024 * 1024
const SUPPORTED_EXTENSIONS: Array[String] = ["wav", "ogg", "mp3"]

static func validate(path: String) -> String   # empty = ok
static func copy_to_user_songs(path: String, slug: String) -> Dictionary
# Returns {"ok": bool, "path": String, "error": String}
static func ensure_wav_for_analysis(path: String) -> Dictionary
# Returns {"ok": bool, "wav_path": String, "error": String}
static func ffmpeg_available() -> bool
~~~

## Implementation Steps

1. Create `user://songs/` with `DirAccess.make_dir_recursive_absolute`.
2. `validate()` checks existence, extension, and size ≤ 100 MB; returns a human-readable error or empty string.
3. `copy_to_user_songs()` sanitizes the slug, preserves the extension, copies with `FileAccess` read/write, and returns the new path.
4. `ensure_wav_for_analysis()`: if the file is `.wav`, return it; otherwise check `ffmpeg_available()` and run `OS.execute("ffmpeg", ["-y", "-i", src, dst], output, true)`.
5. If ffmpeg is unavailable or fails, return `ok=false` with: “Beat detection requires a WAV file. Please upload a WAV or install ffmpeg.”
6. Do not delete the original upload; keep it for playback.
7. Clean up partial `.tmp` files on failure.

## Acceptance Criteria

- [ ] WAV upload copies to `user://songs/` and analyzes directly.
- [ ] OGG/MP3 with ffmpeg converts to a readable WAV.
- [ ] OGG/MP3 without ffmpeg shows the actionable error.
- [ ] Files > 100 MB are rejected before copying.
- [ ] Unsupported extensions are rejected.
- [ ] No partial files remain after a failed conversion.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/audio/audio_file_service.gd
godot --headless --path . -s res://tools/tests/test_audio_file_service.gd
~~~

## Pitfalls

- Do not use `res://` for uploads; exported builds cannot write there.
- Do not assume ffmpeg exists on Android.
- Do not use `DirAccess.copy()` for absolute paths without checking the return code.

## Handoff

Task 8 maps every failure to a user-facing message.
