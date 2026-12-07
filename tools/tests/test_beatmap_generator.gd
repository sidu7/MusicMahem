extends SceneTree
## Beatmap generator regression suite (Phase 3 Task 4, Issue #73).
##
## Proves the acceptance criteria from task-04-beatmap-generator.md:
##   - Same input + difficulty + seed -> identical output (determinism).
##   - Easy has the fewest notes; Expert has the most (60 s @ 120 BPM).
##   - At least one double on Normal/Hard/Expert for that input.
##   - No note is closer than the difficulty's minimum spacing
##     (same-time doubles excepted).
##   - All notes use only left/right and integer ms; sorted by time with
##     left before right; no duplicate (time, side).
##   - Empty input returns an empty array; unknown difficulty falls back
##     to Normal; messy input (unsorted, duplicates, negatives, non-ints)
##     is cleaned safely.
##
## Run: godot --headless --path . -s res://tools/tests/test_beatmap_generator.gd
## Exit code 0 = all pass, 1 = any failure.

## Total number of checks this suite must run (same guard convention as
## test_upload_wizard.gd): a runtime script error inside a check's
## arguments can silently skip checks, which could masquerade as "all
## passed"; _report_and_quit() fails loudly if fewer than this ran.
const EXPECTED_CHECKS: int = 28

## Preloaded like test_beat_detector.gd does: a fresh class_name is not in
## the global class cache until the editor rescans, so the test references
## the script resource directly (statics are callable on it).
const GeneratorScript := preload("res://scripts/audio/beatmap_generator.gd")

var _passed: int = 0
var _failed: int = 0

## 60-second 120 BPM click track: 121 beats, 500 ms apart.
const BPM_120: float = 120.0


func _init() -> void:
	print("[test_beatmap_generator] Phase 3 Task 4 - generator fixtures")
	var beats: Array[int] = _make_beats(121, 500)
	_case_determinism(beats)
	_case_density_order(beats)
	_case_doubles(beats)
	_case_spacing(beats)
	_case_note_shape(beats)
	_case_edge_cases()
	_report_and_quit()


# --- Test cases ---


## (a) Same input + difficulty + seed -> identical output.
func _case_determinism(beats: Array[int]) -> void:
	print("[case a] determinism: same (beats, difficulty, seed) -> identical output")
	for difficulty: String in GeneratorScript.DIFFICULTIES:
		var first: Array = GeneratorScript.generate(beats, difficulty, BPM_120, 7)
		var second: Array = GeneratorScript.generate(beats, difficulty, BPM_120, 7)
		_check(first == second, "%s: two runs with seed 7 are identical" % difficulty)
		_check(first.size() > 0, "%s: produces notes for 121-beat input" % difficulty)
	# A different seed must also be reproducible.
	var s1: Array = GeneratorScript.generate(beats, "Normal", BPM_120, 99)
	var s2: Array = GeneratorScript.generate(beats, "Normal", BPM_120, 99)
	_check(s1 == s2, "different seed is still reproducible")


## (b) Easy has the fewest notes; Expert has the most.
func _case_density_order(beats: Array[int]) -> void:
	print("[case b] density order: Easy < Normal < Hard < Expert")
	var counts: Dictionary = {}
	for difficulty: String in GeneratorScript.DIFFICULTIES:
		counts[difficulty] = GeneratorScript.generate(beats, difficulty, BPM_120).size()
	_check(counts["Easy"] < counts["Normal"],
			"Easy (%d) < Normal (%d)" % [counts["Easy"], counts["Normal"]])
	_check(counts["Normal"] < counts["Hard"],
			"Normal (%d) < Hard (%d)" % [counts["Normal"], counts["Hard"]])
	_check(counts["Hard"] < counts["Expert"],
			"Hard (%d) < Expert (%d)" % [counts["Hard"], counts["Expert"]])


## (c) At least one double on Normal/Hard/Expert for the 60 s input.
func _case_doubles(beats: Array[int]) -> void:
	print("[case c] doubles: Normal/Hard/Expert emit same-time pairs")
	for difficulty: String in ["Normal", "Hard", "Expert"]:
		var notes: Array = GeneratorScript.generate(beats, difficulty, BPM_120)
		_check(_count_doubles(notes) >= 1,
				"%s has at least one double, got %d" % [difficulty, _count_doubles(notes)])


## (d) No note is closer than the difficulty's minimum spacing
## (same-time doubles are exempt between themselves).
func _case_spacing(beats: Array[int]) -> void:
	print("[case d] spacing: consecutive distinct times respect min_spacing")
	for difficulty: String in GeneratorScript.DIFFICULTIES:
		var notes: Array = GeneratorScript.generate(beats, difficulty, BPM_120)
		var min_spacing: int = GeneratorScript.MIN_SPACING_MS[difficulty]
		var ok: bool = true
		var last_time: int = -1
		for note: Dictionary in notes:
			var t: int = note["time"]
			if last_time >= 0 and t != last_time and t - last_time < min_spacing:
				ok = false
				break
			last_time = t
		_check(ok, "%s: no gap below %d ms" % [difficulty, min_spacing])


## (e) Note shape: integer ms, left/right only, sorted, left before right
## at equal times, no duplicate (time, side).
func _case_note_shape(beats: Array[int]) -> void:
	print("[case e] note shape: ints, sides, ordering, uniqueness")
	var notes: Array = GeneratorScript.generate(beats, "Hard", BPM_120)
	var bad_type: bool = false
	var bad_side: bool = false
	var bad_order: bool = false
	var dup: bool = false
	var seen: Dictionary = {}
	var last: Dictionary = {}
	for note: Dictionary in notes:
		if typeof(note["time"]) != TYPE_INT:
			bad_type = true
		if note["side"] != "left" and note["side"] != "right":
			bad_side = true
		var key: String = "%d:%s" % [note["time"], note["side"]]
		if seen.has(key):
			dup = true
		seen[key] = true
		if not last.is_empty():
			if note["time"] < last["time"]:
				bad_order = true
			elif note["time"] == last["time"] and note["side"] < last["side"]:
				# "left" must sort before "right" at the same time, so a
				# side smaller than the previous one means wrong order.
				bad_order = true
		last = note
	_check(not bad_type, "all times are int")
	_check(not bad_side, "all sides are left/right")
	_check(not bad_order, "sorted by time, left before right")
	_check(not dup, "no duplicate (time, side) pairs")
	_check(notes.size() > 0 and notes[0]["time"] >= 0, "no notes before 0 ms")


## (f) Edge cases: empty input, unknown difficulty fallback, messy input.
func _case_edge_cases() -> void:
	print("[case f] edge cases: empty, unknown difficulty, messy input")
	var empty: Array = GeneratorScript.generate([], "Normal", BPM_120)
	_check(empty.is_empty(), "empty input returns an empty array")

	var beats: Array[int] = _make_beats(40, 500)
	var normal: Array = GeneratorScript.generate(beats, "Normal", BPM_120)
	var bogus: Array = GeneratorScript.generate(beats, "Extreme", BPM_120)
	_check(bogus == normal, "unknown difficulty falls back to Normal")

	# Messy input: unsorted, duplicates, negatives, non-ints - must match
	# the cleaned equivalent.
	var messy: Array = [3000, -500, 1000, "junk", 1000, 500, 2000, 3000]
	var cleaned: Array = [500, 1000, 2000, 3000]
	_check(GeneratorScript.generate(messy, "Hard", BPM_120)
			== GeneratorScript.generate(cleaned, "Hard", BPM_120),
			"messy input is cleaned to the same chart")
	var junk: Array = GeneratorScript.generate(["a", 1.5, -1], "Easy", BPM_120)
	_check(junk.is_empty(), "input with no valid ints returns an empty array")


# --- Helpers ---


## Evenly spaced integer-ms beats starting at 0.
func _make_beats(count: int, interval_ms: int) -> Array[int]:
	var beats: Array[int] = []
	for i: int in count:
		beats.append(i * interval_ms)
	return beats


## Number of times that carry more than one note (doubles).
func _count_doubles(notes: Array) -> int:
	var counts: Dictionary = {}
	for note: Dictionary in notes:
		counts[note["time"]] = counts.get(note["time"], 0) + 1
	var doubles: int = 0
	for time: Variant in counts.values():
		if time > 1:
			doubles += 1
	return doubles


func _check(condition: bool, message: String) -> void:
	if condition:
		_passed += 1
		print("  [PASS] ", message)
	else:
		_failed += 1
		printerr("  [FAIL] ", message)


func _report_and_quit() -> void:
	if _passed + _failed != EXPECTED_CHECKS:
		printerr("[test_beatmap_generator] FATAL: expected %d checks but only %d ran - a script error likely aborted checks" % [EXPECTED_CHECKS, _passed + _failed])
		quit(1)
		return
	print("[test_beatmap_generator] === Results: %d/%d checks passed ===" % [_passed, _passed + _failed])
	if _failed == 0:
		print("[test_beatmap_generator] ALL TESTS PASSED")
		quit(0)
	else:
		printerr("[test_beatmap_generator] %d CHECK(S) FAILED" % _failed)
		quit(1)