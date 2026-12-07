extends SceneTree
## Beatmap data model regression suite (Phase 3 Task 5, Issue #74).
##
## Proves the acceptance criteria from task-05-beatmap-data-model.md:
##   - A valid v1 dictionary round-trips through JSON unchanged.
##   - Invalid JSON returns false and does not crash.
##   - Missing time/side, wrong side, negative time, and duplicate
##     (time, side) pairs are rejected (plus the rest of contract §8).
##   - save_to_file() creates a readable file under user://beatmaps/.
##   - load_from_file() restores all fields.
##   - slugify("My Song!") == "my_song".
##
## Run: godot --headless --path . -s res://tools/tests/test_beatmap.gd
## Exit code 0 = all pass, 1 = any failure.

## Total number of checks this suite must run (same guard convention as
## test_upload_wizard.gd): _report_and_quit() fails loudly if fewer ran.
const EXPECTED_CHECKS: int = 48

## Preloaded like test_beat_detector.gd does: a fresh class_name is not in
## the global class cache until the editor rescans, so the test references
## the script resource directly.
const BeatmapScript := preload("res://scripts/core/beatmap.gd")

const TEST_BEATMAP_PATH: String = "user://beatmaps/test_beatmap_normal.json"
const TEST_GARBAGE_PATH: String = "user://beatmaps/test_garbage.json"

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	print("[test_beatmap] Phase 3 Task 5 - beatmap data model fixtures")
	_case_round_trip()
	_case_invalid_json()
	_case_rejections()
	_case_file_io()
	_case_slugify()
	_case_misc()
	_cleanup_test_files()
	_report_and_quit()


# --- Test cases ---


## (a) A valid v1 dictionary round-trips through JSON unchanged.
func _case_round_trip() -> void:
	print("[case a] round trip: valid v1 dictionary survives JSON")
	var original: Dictionary = _valid_dict()
	var bm := BeatmapScript.new()
	_check(bm.from_dict(original), "from_dict accepts a valid v1 dictionary")

	var text: String = bm.to_json()
	var restored := BeatmapScript.new()
	_check(restored.from_json(text), "from_json accepts the serialized JSON")
	_check(restored.id == original["id"], "id restored")
	_check(restored.title == original["title"], "title restored")
	_check(restored.artist == original["artist"], "artist restored")
	_check(restored.audio_path == original["audio_path"], "audio_path restored")
	_check(restored.bpm == float(original["bpm"]), "bpm restored")
	_check(restored.offset_ms == int(original["offset_ms"]), "offset_ms restored")
	_check(restored.difficulty == original["difficulty"], "difficulty restored")
	_check(restored.to_dict() == original, "to_dict() equals the original dictionary")


## (b) Invalid JSON returns false and does not crash.
func _case_invalid_json() -> void:
	print("[case b] invalid JSON: false returns, no crash")
	var bm := BeatmapScript.new()
	_check(not bm.from_json("this is not json"), "garbage text returns false")
	_check(not bm.from_json(""), "empty string returns false")
	_check(not bm.from_json("[1, 2, 3]"), "array root returns false")
	_check(not bm.from_json("42"), "scalar root returns false")


## (c) Schema rejections (contract §8 validation rules).
func _case_rejections() -> void:
	print("[case c] rejections: every contract violation is refused")
	_expect_rejected(_with_missing_time(), "note missing 'time'")
	_expect_rejected(_with_missing_side(), "note missing 'side'")
	_expect_rejected(_with_side("up"), "side 'up' is not left/right")
	_expect_rejected(_with_time(-1), "negative note time")
	_expect_rejected(_with_duplicate_pair(), "duplicate (time, side) pair")
	_expect_rejected(_with_unsorted_notes(), "notes not sorted by time")
	_expect_rejected(_with_empty_notes(), "empty notes array")
	_expect_rejected(_with_field("id", "My Song!"), "id with uppercase/spaces")
	_expect_rejected(_with_field("title", ""), "empty title")
	_expect_rejected(_with_field("audio_path", "user://songs/song.txt"), "bad audio extension")
	_expect_rejected(_with_field("audio_path", "C:/songs/song.wav"), "audio_path without res:// or user://")
	_expect_rejected(_with_field("bpm", 0.0), "bpm <= 0")
	_expect_rejected(_with_field("difficulty", "Extreme"), "unknown difficulty")
	_expect_rejected(_with_field("offset_ms", -5), "negative offset_ms")
	_expect_rejected(_with_field("version", 2), "version != 1")
	_expect_rejected(_with_field("notes", "not an array"), "notes not an array")
	_expect_rejected(_with_float_time(), "non-integer note time")


## (d) File I/O under user://beatmaps/.
func _case_file_io() -> void:
	print("[case d] file I/O: save creates, load restores")
	DirAccess.make_dir_recursive_absolute("user://beatmaps")

	var bm := BeatmapScript.new()
	bm.from_dict(_valid_dict())
	_check(bm.save_to_file(TEST_BEATMAP_PATH) == OK, "save_to_file returns OK")
	_check(FileAccess.file_exists(TEST_BEATMAP_PATH), "saved file exists on disk")

	var loaded := BeatmapScript.new()
	_check(loaded.load_from_file(TEST_BEATMAP_PATH) == OK, "load_from_file returns OK")
	_check(loaded.id == bm.id and loaded.title == bm.title
			and loaded.artist == bm.artist and loaded.audio_path == bm.audio_path
			and loaded.bpm == bm.bpm and loaded.offset_ms == bm.offset_ms
			and loaded.difficulty == bm.difficulty,
			"all scalar fields restored by load_from_file")
	_check(loaded.to_dict()["notes"] == bm.to_dict()["notes"],
			"notes restored by load_from_file")

	_check(loaded.load_from_file("user://beatmaps/does_not_exist.json") == ERR_FILE_NOT_FOUND,
			"missing file returns ERR_FILE_NOT_FOUND")

	# Garbage content must be rejected, not crash.
	var garbage := FileAccess.open(TEST_GARBAGE_PATH, FileAccess.WRITE)
	if garbage != null:
		garbage.store_string("{{{ not json")
		garbage.close()
	var broken := BeatmapScript.new()
	_check(broken.load_from_file(TEST_GARBAGE_PATH) == ERR_INVALID_DATA,
			"garbage file returns ERR_INVALID_DATA")


## (e) slugify behavior.
func _case_slugify() -> void:
	print("[case e] slugify: lowercase, underscores, collapse, trim")
	_check(BeatmapScript.slugify("My Song!") == "my_song", "slugify('My Song!') == 'my_song'")
	_check(BeatmapScript.slugify("  Hello   World  ") == "hello_world",
			"spaces collapse to a single underscore and trim")
	_check(BeatmapScript.slugify("ABC123") == "abc123", "uppercase and digits")
	_check(BeatmapScript.slugify("---") == "", "all-separator input trims to empty")
	_check(BeatmapScript.slugify("_trim_me_") == "trim_me", "leading/trailing underscores trimmed")


## (f) validate(), duration_ms(), sort_notes().
func _case_misc() -> void:
	print("[case f] misc: validate, duration_ms, sort_notes")
	var fresh := BeatmapScript.new()
	_check(not fresh.validate().is_empty(), "a default Beatmap is invalid")

	var bm := BeatmapScript.new()
	bm.from_dict(_valid_dict())
	_check(bm.validate().is_empty(), "a loaded valid beatmap has no validation errors")
	_check(bm.duration_ms() == 1500, "duration_ms returns the last note time")
	_check(BeatmapScript.new().duration_ms() == 0, "duration_ms is 0 for empty notes")

	var sorter := BeatmapScript.new()
	var unsorted: Array[Dictionary] = []
	unsorted.append({"time": 1500, "side": "right"})
	unsorted.append({"time": 1000, "side": "right"})
	unsorted.append({"time": 1000, "side": "left"})
	sorter.notes = unsorted
	sorter.sort_notes()
	var expected: Array[Dictionary] = []
	expected.append({"time": 1000, "side": "left"})
	expected.append({"time": 1000, "side": "right"})
	expected.append({"time": 1500, "side": "right"})
	_check(sorter.notes == expected, "sort_notes orders by time, left before right")


# --- Mutation helpers (each returns a dictionary that must be rejected) ---


func _valid_dict() -> Dictionary:
	return {
		"version": 1,
		"id": "test_song",
		"title": "Test Song",
		"artist": "Tester",
		"audio_path": "user://songs/test_song.wav",
		"bpm": 120.0,
		"offset_ms": 0,
		"difficulty": "Normal",
		"notes": [
			{"time": 1000, "side": "left"},
			{"time": 1000, "side": "right"},
			{"time": 1500, "side": "left"},
		],
	}


func _expect_rejected(dict: Dictionary, message: String) -> void:
	var bm := BeatmapScript.new()
	_check(not bm.from_dict(dict), "rejected: %s" % message)


func _with_missing_time() -> Dictionary:
	var dict: Dictionary = _valid_dict()
	dict["notes"][0] = {"side": "left"}
	return dict


func _with_missing_side() -> Dictionary:
	var dict: Dictionary = _valid_dict()
	dict["notes"][0] = {"time": 1000}
	return dict


func _with_side(side: String) -> Dictionary:
	var dict: Dictionary = _valid_dict()
	dict["notes"][0]["side"] = side
	return dict


func _with_time(time: int) -> Dictionary:
	var dict: Dictionary = _valid_dict()
	dict["notes"][0]["time"] = time
	return dict


func _with_float_time() -> Dictionary:
	var dict: Dictionary = _valid_dict()
	dict["notes"][0]["time"] = 1000.5
	return dict


func _with_duplicate_pair() -> Dictionary:
	var dict: Dictionary = _valid_dict()
	dict["notes"][2] = {"time": 1000, "side": "left"}
	return dict


func _with_unsorted_notes() -> Dictionary:
	var dict: Dictionary = _valid_dict()
	dict["notes"] = [
		{"time": 1500, "side": "left"},
		{"time": 1000, "side": "left"},
	]
	return dict


func _with_empty_notes() -> Dictionary:
	var dict: Dictionary = _valid_dict()
	dict["notes"] = []
	return dict


func _with_field(key: String, value: Variant) -> Dictionary:
	var dict: Dictionary = _valid_dict()
	dict[key] = value
	return dict


# --- Harness ---


func _cleanup_test_files() -> void:
	var dir := DirAccess.open("user://beatmaps")
	if dir == null:
		return
	if dir.file_exists(TEST_BEATMAP_PATH):
		dir.remove(TEST_BEATMAP_PATH)
	if dir.file_exists(TEST_GARBAGE_PATH):
		dir.remove(TEST_GARBAGE_PATH)


func _check(condition: bool, message: String) -> void:
	if condition:
		_passed += 1
		print("  [PASS] ", message)
	else:
		_failed += 1
		printerr("  [FAIL] ", message)


func _report_and_quit() -> void:
	if _passed + _failed != EXPECTED_CHECKS:
		printerr("[test_beatmap] FATAL: expected %d checks but only %d ran - a script error likely aborted checks" % [EXPECTED_CHECKS, _passed + _failed])
		quit(1)
		return
	print("[test_beatmap] === Results: %d/%d checks passed ===" % [_passed, _passed + _failed])
	if _failed == 0:
		print("[test_beatmap] ALL TESTS PASSED")
		quit(0)
	else:
		printerr("[test_beatmap] %d CHECK(S) FAILED" % _failed)
		quit(1)