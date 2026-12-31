extends SceneTree
## AudioFileService regression suite (Phase 3 Task 7, issue #75).
##
## Proves the acceptance criteria from task-07-file-handling.md:
##   (a) constants: MAX_BYTES == 100 MB, SUPPORTED_EXTENSIONS, SONGS_DIR.
##   (b) validate(): valid wav passes; missing file, unsupported extension,
##       and > 100 MB files are rejected with human-readable errors.
##   (c) copy_to_user_songs(): copies into user://songs/ with a sanitized
##       slug, preserves the extension, falls back to "untitled", is a
##       no-op when the file already sits at its final path, and copies
##       byte-identical content.
##   (d) ensure_wav_for_analysis(): WAV returns as-is. With ffmpeg:
##       OGG/MP3 convert to a readable WAV (RIFF header) and the original
##       upload survives; a corrupt source fails with the actionable error
##       and leaves no partial files. Without ffmpeg: the actionable error
##       is returned and nothing is written.
##
## The ffmpeg branches adapt to the machine: run the suite once with ffmpeg
## on PATH and once without to cover both acceptance criteria.
##
## Run: godot --headless --path . -s res://tools/tests/test_audio_file_service.gd

const SERVICE := preload("res://scripts/audio/audio_file_service.gd")
const TEST_WAV_RES: String = "res://assets/audio/test_120bpm.wav"
const WORK_DIR: String = "user://afs_work"
const BIG_FILE_BYTES: int = SERVICE.MAX_BYTES + 1

var _passed: int = 0
var _failed: int = 0
## Files created by the suite, removed again during cleanup.
var _cleanup_files: PackedStringArray = []


func _init() -> void:
	print("[test_audio_file_service] Running AudioFileService suite...")
	if not _prepare_fixtures():
		quit(1)
		return
	_case_constants()
	_case_validate()
	_case_copy()
	_case_ensure_wav()
	_cleanup()
	print("[test_audio_file_service] === Results: %d/%d checks passed ===" \
			% [_passed, _passed + _failed])
	if _failed == 0:
		print("[test_audio_file_service] ALL TESTS PASSED")
		quit(0)
	else:
		printerr("[test_audio_file_service] %d CHECK(S) FAILED" % _failed)
		quit(1)


# --- (a) Constants ----------------------------------------------------------


func _case_constants() -> void:
	print("[case a] service constants")
	_check(SERVICE.MAX_BYTES == 100 * 1024 * 1024,
			"MAX_BYTES == 100 MB, got %d" % SERVICE.MAX_BYTES)
	_check(SERVICE.SUPPORTED_EXTENSIONS == ["wav", "ogg", "mp3"],
			"SUPPORTED_EXTENSIONS == wav/ogg/mp3, got %s" % str(SERVICE.SUPPORTED_EXTENSIONS))
	_check(SERVICE.SONGS_DIR == "user://songs",
			"SONGS_DIR == user://songs, got %s" % SERVICE.SONGS_DIR)


# --- (b) validate() ---------------------------------------------------------


func _case_validate() -> void:
	print("[case b] validate(): extension, existence, size cap")
	# A valid WAV passes with an empty error.
	_check(SERVICE.validate(WORK_DIR + "/tone.wav") == "",
			"valid wav validates clean, got '%s'" % SERVICE.validate(WORK_DIR + "/tone.wav"))
	# Missing file is rejected.
	var missing: String = SERVICE.validate(WORK_DIR + "/nope.wav")
	_check(missing.to_lower().contains("not found"),
			"missing file rejected, got '%s'" % missing)
	# Unsupported extension is rejected (existence is not required for this
	# check — extension is tested first).
	var bad_ext: String = SERVICE.validate(WORK_DIR + "/bad.xyz")
	_check(bad_ext.contains("Unsupported file format"),
			"unsupported extension rejected, got '%s'" % bad_ext)
	# > 100 MB is rejected before anything copies it.
	var big_path: String = WORK_DIR + "/afs_big.wav"
	_check(_write_big_file(big_path), "wrote the %d-byte oversized fixture" % BIG_FILE_BYTES)
	_cleanup_files.append(big_path)
	var big: String = SERVICE.validate(big_path)
	_check(big.contains("too large"), "oversized file rejected, got '%s'" % big)


# --- (c) copy_to_user_songs() -----------------------------------------------


func _case_copy() -> void:
	print("[case c] copy_to_user_songs(): slug, extension, self-copy, content")
	# Messy slug is sanitized; the extension is preserved.
	var copy: Dictionary = SERVICE.copy_to_user_songs(WORK_DIR + "/tone.wav", "My Song!!")
	_check(copy["ok"] == true, "copy ok, error='%s'" % str(copy["error"]))
	_check(str(copy["path"]) == "user://songs/my_song.wav",
			"slug sanitized to my_song.wav, got %s" % str(copy["path"]))
	_check(FileAccess.file_exists("user://songs/my_song.wav"),
			"copied file exists at user://songs/my_song.wav")
	_check(FileAccess.get_file_as_bytes("user://songs/my_song.wav")
			== FileAccess.get_file_as_bytes(WORK_DIR + "/tone.wav"),
			"copied bytes match the source")
	_cleanup_files.append("user://songs/my_song.wav")
	# An unsluggable name falls back to "untitled".
	var fallback: Dictionary = SERVICE.copy_to_user_songs(WORK_DIR + "/tone.wav", "!!!")
	_check(str(fallback["path"]) == "user://songs/untitled.wav",
			"empty slug falls back to untitled.wav, got %s" % str(fallback["path"]))
	_cleanup_files.append("user://songs/untitled.wav")
	# The original extension is preserved for non-wav uploads.
	var junk_ogg: String = WORK_DIR + "/afs_note.ogg"
	_write_text(junk_ogg, "not really an ogg, but the copy is byte-level")
	_cleanup_files.append(junk_ogg)
	var ogg_copy: Dictionary = SERVICE.copy_to_user_songs(junk_ogg, "afs_ogg")
	_check(str(ogg_copy["path"]).ends_with(".ogg"),
			"ogg extension preserved, got %s" % str(ogg_copy["path"]))
	_cleanup_files.append(str(ogg_copy["path"]))
	# Copying a file that already sits at its final path is a no-op success.
	var self_copy: Dictionary = SERVICE.copy_to_user_songs(
			"user://songs/my_song.wav", "my_song")
	_check(self_copy["ok"] == true and str(self_copy["path"]) == "user://songs/my_song.wav",
			"self-copy is a no-op success, got %s" % str(self_copy))
	_check(FileAccess.get_file_as_bytes("user://songs/my_song.wav")
			== FileAccess.get_file_as_bytes(WORK_DIR + "/tone.wav"),
			"self-copy leaves the content intact")


# --- (d) ensure_wav_for_analysis() -------------------------------------------


func _case_ensure_wav() -> void:
	print("[case d] ensure_wav_for_analysis(): wav passthrough + ffmpeg branches")
	var available: bool = SERVICE.ffmpeg_available()
	print("[case d] ffmpeg available on this machine: %s" % str(available))
	# WAV always returns as-is, ffmpeg or not.
	var wav_result: Dictionary = SERVICE.ensure_wav_for_analysis(WORK_DIR + "/tone.wav")
	_check(wav_result["ok"] == true and str(wav_result["wav_path"]) == WORK_DIR + "/tone.wav",
			"wav returns as-is, got %s" % str(wav_result))
	# Corrupt mp3: ffmpeg fails (or is absent) — actionable error, no partials.
	var broken_mp3: String = WORK_DIR + "/broken.mp3"
	_write_text(broken_mp3, "this is not a real mp3")
	_cleanup_files.append(broken_mp3)
	var broken: Dictionary = SERVICE.ensure_wav_for_analysis(broken_mp3)
	_check(broken["ok"] == false, "corrupt mp3 conversion fails")
	_check(str(broken["error"]) == SERVICE.FFMPEG_MISSING_MESSAGE,
			"actionable error text, got '%s'" % str(broken["error"]))
	_check(not FileAccess.file_exists(WORK_DIR + "/broken.wav")
			and not FileAccess.file_exists(WORK_DIR + "/broken.wav.tmp"),
			"no partial files left after a failed conversion")
	if available:
		_case_convert_with_ffmpeg()
	else:
		_check(broken["ok"] == false,
				"without ffmpeg the corrupt mp3 is still rejected")


## With ffmpeg installed: a real OGG/MP3 upload converts to a readable WAV,
## the original upload survives (it stays the playback source), and no .tmp
## intermediate remains.
func _case_convert_with_ffmpeg() -> void:
	print("[case d2] ffmpeg conversion branch")
	var src_mp3: String = WORK_DIR + "/tune.mp3"
	var output: Array = []
	var code: int = OS.execute("ffmpeg",
			["-y", "-i", ProjectSettings.globalize_path(WORK_DIR + "/tone.wav"),
					ProjectSettings.globalize_path(src_mp3)],
			output, true)
	_check(code == OK, "fixture mp3 generated via ffmpeg (exit %d)" % code)
	_cleanup_files.append(src_mp3)
	var result: Dictionary = SERVICE.ensure_wav_for_analysis(src_mp3)
	_check(result["ok"] == true, "mp3 converts to wav, error='%s'" % str(result["error"]))
	_check(str(result["wav_path"]) == WORK_DIR + "/tune.wav",
			"converted wav sits next to the source, got %s" % str(result["wav_path"]))
	_cleanup_files.append(WORK_DIR + "/tune.wav")
	_check(FileAccess.file_exists(WORK_DIR + "/tune.wav"),
			"converted wav exists")
	var wav_file: FileAccess = FileAccess.open(WORK_DIR + "/tune.wav", FileAccess.READ)
	if wav_file != null:
		var magic: String = wav_file.get_buffer(4).get_string_from_ascii()
		var size: int = wav_file.get_length()
		wav_file.close()
		_check(magic == "RIFF", "converted file is a real WAV (RIFF), got '%s'" % magic)
		_check(size > 44, "converted wav has a payload, %d bytes" % size)
	_check(FileAccess.file_exists(src_mp3),
			"the original upload is kept for playback")
	_check(not FileAccess.file_exists(WORK_DIR + "/tune.wav.tmp"),
			"no .tmp intermediate remains after success")


# --- Helpers ----------------------------------------------------------------


## Copy the committed test wav into the work dir and create the oversized
## fixture lazily inside the cases. False = fatal setup error.
func _prepare_fixtures() -> bool:
	var err: Error = DirAccess.make_dir_recursive_absolute(WORK_DIR)
	if err != OK and err != ERR_ALREADY_EXISTS:
		printerr("[test_audio_file_service] FATAL: cannot create " + WORK_DIR)
		return false
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(TEST_WAV_RES)
	if bytes.is_empty():
		printerr("[test_audio_file_service] FATAL: cannot read " + TEST_WAV_RES)
		return false
	var dest: FileAccess = FileAccess.open(WORK_DIR + "/tone.wav", FileAccess.WRITE)
	if dest == null:
		printerr("[test_audio_file_service] FATAL: cannot write tone.wav fixture")
		return false
	dest.store_buffer(bytes)
	dest.close()
	_cleanup_files.append(WORK_DIR + "/tone.wav")
	return true


## Write a file of exactly SERVICE.MAX_BYTES + 1 zero bytes so validate()
## rejects it on the size cap alone.
func _write_big_file(path: String) -> bool:
	var dest: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if dest == null:
		return false
	var chunk: PackedByteArray = PackedByteArray()
	chunk.resize(4 * 1024 * 1024)
	var written: int = 0
	while written < BIG_FILE_BYTES:
		var piece: int = mini(chunk.size(), BIG_FILE_BYTES - written)
		if piece == chunk.size():
			dest.store_buffer(chunk)
		else:
			dest.store_buffer(chunk.slice(0, piece))
		written += piece
	dest.close()
	return FileAccess.get_file_as_bytes(path).size() == BIG_FILE_BYTES


func _write_text(path: String, text: String) -> void:
	var dest: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if dest != null:
		dest.store_string(text)
		dest.close()


## Remove every fixture the suite created (including the 100 MB one).
func _cleanup() -> void:
	for path: String in _cleanup_files:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _check(condition: bool, message: String) -> void:
	if condition:
		_passed += 1
		print("  [PASS] ", message)
	else:
		_failed += 1
		printerr("  [FAIL] ", message)