class_name AudioFileService
extends RefCounted
## File handling and format conversion for song uploads (Phase 3 Task 7,
## issue #75). Single source of truth for the upload rules the wizard
## enforces:
##   - validate(): extension, existence, and the 100 MB size cap.
##   - duration_seconds(): best-effort WAV duration for the Task 8
##     short/long-track gates (-1 when undeterminable).
##   - destination_path() / unique_destination_path(): the duplicate
##     overwrite/rename rules (Task 8 step 4).
##   - copy_to_user_songs(): every upload lands in user://songs/ so the
##     Beatmap's audio_path is always a res:// or user:// path (contracts
##     §8) and survives the session; the original extension is preserved.
##   - ensure_wav_for_analysis(): WAV is the only analysis format Godot 4.7
##     exposes PCM for (contracts §Audio). OGG/MP3 are converted to WAV
##     with ffmpeg when it is installed; the original upload is never
##     deleted (it stays the playback source).
##
## Referenced via preload() by callers (established Task 5/6 convention:
## a fresh class_name is not in the global cache until rescan).

## Where uploaded songs live (contracts §8: user data is strictly user://).
const SONGS_DIR: String = "user://songs"
## Hard upload size limit.
const MAX_BYTES: int = 100 * 1024 * 1024
## Extensions the pipeline accepts.
const SUPPORTED_EXTENSIONS: Array[String] = ["wav", "ogg", "mp3"]
## Actionable error shown when OGG/MP3 analysis is attempted without ffmpeg.
const FFMPEG_MISSING_MESSAGE: String = \
		"Beat detection requires a WAV file. Please upload a WAV or install ffmpeg."
## Duration sanity bounds (Task 8 step 2): a track shorter than MIN warns
## the uploader (a chart needs a few beats to be playable); a track longer
## than MAX asks for confirmation (likely a mis-encoded file).
const MIN_DURATION_SECONDS: float = 5.0
const MAX_DURATION_SECONDS: float = 1800.0

## Beatmap.slugify is the canonical slug rule (contracts: ids match
## ^[a-z0-9_]+$). Preloaded, not referenced by class_name, per convention.
const BeatmapScript := preload("res://scripts/core/beatmap.gd")

## Cached ffmpeg probe results (ffmpeg_available() spawns a process; the
## availability cannot change within a run).
static var _ffmpeg_checked: bool = false
static var _ffmpeg_available: bool = false


## Validate a picked upload. Returns a human-readable error, or "" when the
## file is acceptable. Checks, in order: extension, existence, size cap.
static func validate(path: String) -> String:
	var ext: String = path.get_extension().to_lower()
	if not SUPPORTED_EXTENSIONS.has(ext):
		return "Unsupported file format '.%s'. Please pick a WAV, OGG, or MP3 file." % ext
	if not FileAccess.file_exists(path):
		return "File not found: %s" % path
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return "Could not open the file for reading (error %d)." \
				% FileAccess.get_open_error()
	var size_bytes: int = file.get_length()
	file.close()
	if size_bytes > MAX_BYTES:
		return "File is too large (%d MB). The limit is 100 MB." \
				% int(size_bytes / (1024.0 * 1024.0))
	return ""


## Best-effort duration of an audio file in seconds, or -1 when it cannot
## be determined. Only WAV headers are readable without a decode pass, so
## OGG/MP3 always return -1 here (the converted WAV is checked by the
## detector instead). Corrupt files are rejected by the RIFF/WAVE magic
## check before the loader ever sees them, so a bad fixture never emits
## engine errors from this function.
static func duration_seconds(path: String) -> float:
	if path.get_extension().to_lower() != "wav":
		return -1.0
	var probe: FileAccess = FileAccess.open(path, FileAccess.READ)
	if probe == null:
		return -1.0
	var magic: PackedByteArray = probe.get_buffer(12)
	probe.close()
	# slice(begin, end) — end is exclusive, not a length.
	if magic.size() < 12 \
			or magic.slice(0, 4).get_string_from_ascii() != "RIFF" \
			or magic.slice(8, 12).get_string_from_ascii() != "WAVE":
		return -1.0
	var stream: AudioStreamWAV = AudioStreamWAV.load_from_file(path)
	if stream == null or stream.mix_rate <= 0:
		return -1.0
	var channels: int = 2 if stream.stereo else 1
	var frame_count: int = stream.data.size() / (2 * channels)
	return float(frame_count) / float(stream.mix_rate)


## Canonical destination of an upload inside user://songs/: <slug>.<ext>,
## with the slug sanitized by Beatmap.slugify() (empty -> "untitled").
static func destination_path(path: String, slug: String) -> String:
	var clean_slug: String = BeatmapScript.slugify(slug)
	if clean_slug.is_empty():
		clean_slug = "untitled"
	var ext: String = path.get_extension().to_lower()
	return "%s/%s.%s" % [SONGS_DIR, clean_slug, ext]


## Destination for a duplicate upload that must NOT overwrite (Task 8
## step 4): the canonical path when free, otherwise the first free
## <slug>_<n>.<ext> sibling (n = 2, 3, ...). Returns "" when 998 siblings
## are already taken — the caller must surface an error, never silently
## overwrite.
static func unique_destination_path(path: String, slug: String) -> String:
	var dest: String = destination_path(path, slug)
	if not FileAccess.file_exists(dest):
		return dest
	var dir: String = dest.get_base_dir()
	var base: String = dest.get_file().get_basename()
	var ext: String = dest.get_extension()
	for n: int in range(2, 1000):
		var candidate: String = "%s/%s_%d.%s" % [dir, base, n, ext]
		if not FileAccess.file_exists(candidate):
			return candidate
	return ""


## Copy the upload into user://songs/<slug>.<ext>, preserving the original
## extension. The slug is sanitized with Beatmap.slugify(); an empty result
## falls back to "untitled". With unique=true the copy lands on the first
## free <slug>_<n>.<ext> sibling instead (Task 8 step 4: a duplicate never
## overwrites without an explicit Replace choice). The copy is written to a
## .tmp sibling and renamed into place, so a failure never leaves a partial
## file at the final path. Returns {"ok": bool, "path": String, "error": String}.
static func copy_to_user_songs(path: String, slug: String, unique: bool = false) -> Dictionary:
	var result: Dictionary = {"ok": false, "path": "", "error": ""}
	var dest: String = unique_destination_path(path, slug) if unique \
			else destination_path(path, slug)
	if dest.is_empty():
		result["error"] = "Could not find a free file name in the songs folder."
		return result
	# Already in place (e.g. a fixture picked from user://songs/ under its
	# final name): nothing to copy.
	if ProjectSettings.globalize_path(path) == ProjectSettings.globalize_path(dest):
		result["ok"] = true
		result["path"] = dest
		return result
	var dir_err: Error = DirAccess.make_dir_recursive_absolute(SONGS_DIR)
	if dir_err != OK and dir_err != ERR_ALREADY_EXISTS:
		result["error"] = "Could not create the songs folder (error %d)." % dir_err
		return result
	var tmp: String = dest + ".tmp"
	var src: FileAccess = FileAccess.open(path, FileAccess.READ)
	if src == null:
		result["error"] = "Could not open the source file (error %d)." \
				% FileAccess.get_open_error()
		return result
	var dst: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if dst == null:
		src.close()
		result["error"] = "Could not write into user://songs/ (error %d)." \
				% FileAccess.get_open_error()
		return result
	# Chunked copy: uploads can be up to MAX_BYTES (100 MB). Every write
	# is checked (Task 8 step 5): a disk-full or permission error surfaces
	# as a friendly error, and the .tmp sibling is removed so no partial
	# file lingers.
	var buffer: PackedByteArray = src.get_buffer(1024 * 1024)
	# store_buffer() returns bool, not Error — the failure code comes from
	# get_error(), captured before the handles close.
	var write_err: Error = OK
	while not buffer.is_empty():
		if not dst.store_buffer(buffer):
			write_err = dst.get_error()
			if write_err == OK:
				write_err = ERR_FILE_CANT_WRITE
			break
		buffer = src.get_buffer(1024 * 1024)
	src.close()
	dst.close()
	if write_err != OK:
		DirAccess.remove_absolute(tmp)
		result["error"] = "Could not write the copied file (error %d); the disk may be full." \
				% write_err
		return result
	if FileAccess.file_exists(dest):
		DirAccess.remove_absolute(dest)
	var rename_err: Error = DirAccess.rename_absolute(tmp, dest)
	if rename_err != OK:
		DirAccess.remove_absolute(tmp)
		result["error"] = "Could not finalize the copied file (error %d)." % rename_err
		return result
	result["ok"] = true
	result["path"] = dest
	return result


## Return a WAV path suitable for beat analysis. WAV files are returned
## as-is; OGG/MP3 are converted with ffmpeg (when installed) to a sibling
## .wav, written via a .tmp intermediate that is removed on any failure.
## The original upload is never touched (contracts: it stays the playback
## source). Returns {"ok": bool, "wav_path": String, "error": String}.
static func ensure_wav_for_analysis(path: String) -> Dictionary:
	var result: Dictionary = {"ok": false, "wav_path": "", "error": ""}
	if path.get_extension().to_lower() == "wav":
		result["ok"] = true
		result["wav_path"] = path
		return result
	if not ffmpeg_available():
		result["error"] = FFMPEG_MISSING_MESSAGE
		return result
	var dest: String = path.get_basename() + ".wav"
	var tmp: String = dest + ".tmp"
	# ffmpeg is an external process: it does not understand user:// paths,
	# so both endpoints must be globalized before the call. The .tmp
	# extension carries no container hint, so the WAV muxer is forced with
	# -f wav (an output option: it applies to the next output file).
	var args: PackedStringArray = ["-y", "-i",
			ProjectSettings.globalize_path(path),
			"-f", "wav",
			ProjectSettings.globalize_path(tmp)]
	var output: Array = []
	var exit_code: int = OS.execute("ffmpeg", args, output, true)
	if exit_code != OK or not FileAccess.file_exists(tmp):
		if FileAccess.file_exists(tmp):
			DirAccess.remove_absolute(tmp)
		result["error"] = FFMPEG_MISSING_MESSAGE
		return result
	if FileAccess.file_exists(dest):
		DirAccess.remove_absolute(dest)
	var rename_err: Error = DirAccess.rename_absolute(tmp, dest)
	if rename_err != OK:
		DirAccess.remove_absolute(tmp)
		result["error"] = FFMPEG_MISSING_MESSAGE
		return result
	result["ok"] = true
	result["wav_path"] = dest
	return result


## True when an ffmpeg executable is runnable from PATH. Probed once per
## run and cached (Android and minimal desktop installs often lack it;
## callers must degrade gracefully — see FFMPEG_MISSING_MESSAGE).
static func ffmpeg_available() -> bool:
	if not _ffmpeg_checked:
		var output: Array = []
		_ffmpeg_available = OS.execute("ffmpeg", ["-version"], output, true) == OK
		_ffmpeg_checked = true
	return _ffmpeg_available