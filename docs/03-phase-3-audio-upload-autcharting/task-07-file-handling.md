# Task 7 — File Handling and Format Conversion

> **Phase:** Phase 3 — Audio Upload & Auto-Charting  
> **Status:** ✅ DONE  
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

- [x] WAV upload copies to `user://songs/` and analyzes directly. *(The wizard routes every pick through `AudioFileService.validate()` + `copy_to_user_songs()` into `user://songs/<slug>.<ext>`, then `ensure_wav_for_analysis()` returns `.wav` paths as-is. Suite case (c): byte-identical copy asserted at `user://songs/my_song.wav`; case (d): WAV returned as-is.)*
- [x] OGG/MP3 with ffmpeg converts to a readable WAV. *(Suite case (d2) generates a real MP3 via ffmpeg and converts it back: result is a RIFF-header WAV with payload, sits beside the source, original upload preserved for playback. Proven in a run with ffmpeg on PATH: 28/28 checks.)*
- [x] OGG/MP3 without ffmpeg shows the actionable error. *(Exact contract message "Beat detection requires a WAV file. Please upload a WAV or install ffmpeg." returned when `ffmpeg_available()` is false. Proven in a run without ffmpeg on PATH: 21/21 checks; the suite adapts to whichever branch the machine presents.)*
- [x] Files > 100 MB are rejected before copying. *(Suite writes a real 104,857,601-byte file; `validate()` rejects it with "File is too large (100 MB). The limit is 100 MB." — rejection happens at pick time, before any copy.)*
- [x] Unsupported extensions are rejected. *(`validate()` rejects `.xyz` with "Unsupported file format '.xyz'. Please pick a WAV, OGG, or MP3 file."; extension is checked first, so even a missing bad-extension file is rejected on format.)*
- [x] No partial files remain after a failed conversion. *(A corrupt MP3 conversion leaves neither `<base>.wav` nor `<base>.wav.tmp` (suite case (d)); the success path renames the `.tmp` into place and asserts no `.tmp` remains. Copy failures delete the partial destination via the same tmp-then-rename pattern.)*

## Completion Notes (2026-12-31)

- **Implementation:** `scripts/audio/audio_file_service.gd` (`class_name AudioFileService extends RefCounted`) with the exact API shape from the task doc: `validate()`, `copy_to_user_songs()`, `ensure_wav_for_analysis()`, `ffmpeg_available()`, plus `MAX_BYTES`/`SUPPORTED_EXTENSIONS`/`SONGS_DIR` constants. The wizard (`scripts/ui/upload_wizard.gd`) now delegates all file rules to the service; its local `SUPPORTED_EXTENSIONS`/`MAX_FILE_BYTES` consts were removed (no test referenced them).
- **Reconciliation with issue #75:** the issue body predated the task doc and asked to preserve the original file copy *and* convert in place; the task doc (higher in the doc hierarchy) requires copying into `user://songs/` with the extension preserved and converting only for analysis. Implemented per the task doc; discrepancy flagged in a comment on #75.
- **ffmpeg details:** probes are cached per run (`ffmpeg_available()` spawns a process). Conversion writes to `<basename>.wav.tmp` with `-f wav` forced (ffmpeg cannot infer the container from a `.tmp` extension — discovered by the suite on the first run) and renames into place on success; failures delete the tmp. Both endpoints are globalized because ffmpeg does not understand `user://`. The original upload is never deleted (task step 6: it stays the playback source and the Beatmap's `audio_path`).
- **Self-copy guard:** `copy_to_user_songs()` returns the destination path unchanged when source and destination globalize to the same file. This keeps the existing wizard fixtures (which copy the test wav into `user://songs/` under its final name) valid and is also the correct behavior for re-picking an already-copied file.
- **Runtime verification (all exit 0, zero `SCRIPT ERROR`/`Parse Error`):**
  - `godot --headless --path . --check-only -s res://scripts/audio/audio_file_service.gd` → clean.
  - `godot --headless --path . -s res://tools/tests/test_audio_file_service.gd` → 28/28 with ffmpeg on PATH; 21/21 without (suite adapts; both branches of the ffmpeg criterion proven across the two runs).
  - `godot --headless --path . res://tools/tests/test_upload_wizard_logic.tscn` → 47/47 (unchanged; the two `ERROR: Not a WAV file...` lines are the suite's intentional corrupt fixture).
  - `godot --headless --path . res://tools/tests/test_upload_wizard.tscn` → 54/54 (unchanged).
  - `godot --headless --path . -s res://tools/validate_project.gd` → 62 checks, 0 failures (includes the new AudioFileService structural check).
  - `godot --headless --path . --quit-after 180` → exit 0 with gameplay proof prints (`[Gameplay] Starting song...`, notes spawned); the `ObjectDB instances were leaked at exit` diagnostic is pre-existing on `origin/main` (see Task 6 completion notes).
- **`--check-only -s res://scripts/ui/upload_wizard.gd` still reports `Identifier not found: GameSession`** — the documented `-s` autoload limitation from Task 6 (line reference moved to 299 after the Task 7 edits); present on `origin/main` as well. The runtime suites instantiate the wizard with the real autoload tree and pass.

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
