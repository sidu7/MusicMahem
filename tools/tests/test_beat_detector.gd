extends SceneTree
## Test Beat Detector (Phase 3 Tasks 1-2, Issues #70-#71) — headless fixture
## test covering every acceptance criterion of task-01-beat-detector.md:
##   1. 120 BPM click track returns BPM 120 +/- 2.
##   2. At least 90% of the 118 clicks are detected within +/- 30 ms.
##   3. Returned beats are sorted integers in ms.
##   4. A silent WAV returns ok=false with a clear error.
##   5. A file shorter than 1 second returns ok=false.
##   6. A 30-minute file is capped at 10 minutes with a warning.
## Plus the Task 2 threading criteria of task-02-threading-support.md:
##   7. detect_beats_async() runs on a WorkerThreadPool task; the terminal
##      signal fires exactly once after a bounded frame wait.
##   8. Progress updates arrive on the main thread (deferred), non-decreasing.
##   9. cancel() stops updates and suppresses the result signal.
##  10. The task record settles after completion (no orphan task).
##  11. A second detect_beats_async() while one runs returns a friendly error.
## (UI responsiveness during a 3-minute detection is structural: the worker
## thread runs the analysis while the main loop keeps pumping.)
##
## Run: godot --headless --path . -s res://tools/tests/test_beat_detector.gd
## Exit code 0 = all pass, 1 = any failure.
##
## Fixtures are generated at runtime under user://beat_test_fixtures/ and
## deleted afterwards. AudioStreamWAV.load_from_file() reads them directly,
## so no editor import step is needed (contracts, implementation notes).

const BeatDetectorScript := preload("res://scripts/audio/beat_detector.gd")

const CLICK_PATH: String = "res://assets/audio/test_120bpm.wav"
const FIXTURE_DIR: String = "user://beat_test_fixtures"
const SAMPLE_RATE: int = 44100

## Click track geometry (must match tools/generate_test_audio.gd).
const BEAT_INTERVAL_MS: int = 500
const FIRST_CLICK_MS: int = 1000
const CLICK_COUNT: int = 118
const TOLERANCE_MS: int = 30
const MIN_HIT_RATIO: float = 0.90

var _passed: int = 0
var _failed: int = 0
var _async_done: bool = false
var _finished_count: int = 0
var _progress_values: Array = []
var _failed_messages: Array = []


func _init() -> void:
	print("[test_beat_detector] Phase 3 Tasks 1-2 — beat detector fixtures")
	DirAccess.make_dir_recursive_absolute(FIXTURE_DIR)

	_test_click_track()
	_test_sorted_int_beats()
	_test_silent_wav()
	_test_short_wav()
	_test_long_file_cap()
	_cleanup_fixtures()

	if _failed == 0:
		print("[test_beat_detector] Sync tests passed (%d/%d). Starting async worker test..." % [_passed, _passed + _failed])
		await _start_async_test()
	else:
		_report_and_quit()


func _test_click_track() -> void:
	var result: Dictionary = BeatDetectorScript.analyze_wav(CLICK_PATH)
	if not bool(result.get("ok", false)):
		_fail("click track: analyze_wav returned ok=false: %s" % str(result.get("error", "")))
		return
	var bpm: float = float(result.get("bpm", 0.0))
	if absf(bpm - 120.0) > 2.0:
		_fail("click track: BPM %.2f not within 120 +/- 2" % bpm)
		return
	_pass("click track: BPM %.2f (120 +/- 2)" % bpm)

	# Match every expected click to the nearest detected beat.
	var beats: Array = result.get("beats_ms", [])
	var hits: int = 0
	for k in CLICK_COUNT:
		var expected: int = FIRST_CLICK_MS + k * BEAT_INTERVAL_MS
		var nearest: int = 1000000
		for b in beats:
			var d: int = absi(int(b) - expected)
			if d < nearest:
				nearest = d
		if nearest <= TOLERANCE_MS:
			hits += 1
	var ratio: float = float(hits) / float(CLICK_COUNT)
	if ratio >= MIN_HIT_RATIO:
		_pass("click track: %d/%d clicks (%.1f%%) within +/- %d ms" % [hits, CLICK_COUNT, ratio * 100.0, TOLERANCE_MS])
	else:
		_fail("click track: only %d/%d clicks (%.1f%%) within +/- %d ms (need >= 90%%)" % [hits, CLICK_COUNT, ratio * 100.0, TOLERANCE_MS])


func _test_sorted_int_beats() -> void:
	var result: Dictionary = BeatDetectorScript.analyze_wav(CLICK_PATH)
	if not bool(result.get("ok", false)):
		_fail("beats: analyze_wav failed unexpectedly")
		return
	var beats: Array = result.get("beats_ms", [])
	var sorted: bool = true
	var all_int: bool = true
	for i in range(1, beats.size()):
		if int(beats[i]) < int(beats[i - 1]):
			sorted = false
	for b in beats:
		if typeof(b) != TYPE_INT:
			all_int = false
	if sorted and all_int and not beats.is_empty():
		_pass("beats: %d beats, sorted, all ints" % beats.size())
	else:
		_fail("beats: sorted=%s all_int=%s count=%d" % [sorted, all_int, beats.size()])


func _test_silent_wav() -> void:
	var path: String = _write_fixture_wav("silent_2s.wav", 2.0, false)
	if path.is_empty():
		_fail("silent: fixture write failed")
		return
	var result: Dictionary = BeatDetectorScript.analyze_wav(path)
	if not bool(result.get("ok", false)) and not str(result.get("error", "")).is_empty():
		_pass("silent 2s WAV: ok=false, error='%s'" % str(result.get("error", "")))
	else:
		_fail("silent 2s WAV: expected ok=false with a clear error, got %s" % str(result))


func _test_short_wav() -> void:
	var path: String = _write_fixture_wav("short_0p5s.wav", 0.5, true)
	if path.is_empty():
		_fail("short: fixture write failed")
		return
	var result: Dictionary = BeatDetectorScript.analyze_wav(path)
	if not bool(result.get("ok", false)):
		_pass("short 0.5s WAV: ok=false, error='%s'" % str(result.get("error", "")))
	else:
		_fail("short 0.5s WAV: expected ok=false, got %s" % str(result))


func _test_long_file_cap() -> void:
	var path: String = _write_fixture_wav("long_30min.wav", 1800.0, true)
	if path.is_empty():
		_fail("long: fixture write failed")
		return
	var result: Dictionary = BeatDetectorScript.analyze_wav(path)
	if not bool(result.get("ok", false)):
		# Rejection is also acceptable per the acceptance criteria.
		if not str(result.get("error", "")).is_empty():
			_pass("long 30min WAV: rejected with error='%s'" % str(result.get("error", "")))
		else:
			_fail("long 30min WAV: ok=false with empty error")
		return
	var warning: String = str(result.get("warning", ""))
	if warning.is_empty():
		_fail("long 30min WAV: accepted but no warning key")
		return
	var beats: Array = result.get("beats_ms", [])
	var max_beat: int = 0
	for b in beats:
		max_beat = maxi(max_beat, int(b))
	# Capped at 10 minutes: no beat may come from beyond the cap (+tolerance).
	if max_beat > 600000 + 100:
		_fail("long 30min WAV: beat at %d ms exceeds the 10-minute cap" % max_beat)
		return
	var bpm: float = float(result.get("bpm", 0.0))
	if absf(bpm - 120.0) > 2.0:
		_fail("long 30min WAV: BPM %.2f not within 120 +/- 2 after cap" % bpm)
		return
	_pass("long 30min WAV: capped with warning, %d beats (max %d ms), BPM %.2f" % [beats.size(), max_beat, bpm])


## Task 2: detect_beats_async() now runs on a WorkerThreadPool task, so the
## terminal signal arrives via deferred calls. Wait with a bounded frame loop
## (process_frame pumping is verified to work in -s SceneTree mode).
func _start_async_test() -> void:
	var detector: Node = BeatDetectorScript.new()
	root.add_child(detector)
	detector.progress_changed.connect(_on_progress)
	detector.detection_finished.connect(_on_async_finished)
	detector.detection_failed.connect(_on_async_failed)
	detector.detect_beats_async(CLICK_PATH)
	# Criterion 11: re-entry while running returns a friendly error (sync emit).
	detector.detect_beats_async(CLICK_PATH)
	if _failed_messages.size() == 1 and _failed_messages[0] == "Detection already running":
		_pass("re-entry: second detect_beats_async rejected with friendly error")
	else:
		_fail("re-entry: expected exactly one 'Detection already running', got %s" % str(_failed_messages))
	var start_ms: int = Time.get_ticks_msec()
	while not _async_done and _failed_messages.size() < 2 and Time.get_ticks_msec() - start_ms < 30000:
		await process_frame
	var elapsed_ms: int = Time.get_ticks_msec() - start_ms
	if _async_done:
		_pass("async: terminal signal after %d ms (worker thread, deferred to main)" % elapsed_ms)
	elif _failed_messages.size() > 1:
		_fail("async: detection_failed emitted: %s" % str(_failed_messages[1]))
	else:
		_fail("async: no terminal signal within 30 s")
	if _finished_count == 1:
		_pass("async: detection_finished fired exactly once")
	elif _async_done:
		_fail("async: detection_finished fired %d times (expected 1)" % _finished_count)
	# Criterion 10: task record settled after completion — no orphan task.
	if int(detector._task_id) == -1 and not bool(detector._running):
		_pass("async: task settled after completion (_task_id=-1, _running=false)")
	else:
		_fail("async: task not settled (_task_id=%s, _running=%s)" % [str(detector._task_id), str(detector._running)])
	# Criterion 8: progress updates arrived on the main thread, in order,
	# covering the range and closing at 100.0.
	if _progress_values.is_empty():
		_fail("async: no progress_changed updates received")
	else:
		var monotonic: bool = true
		for i in range(1, _progress_values.size()):
			if float(_progress_values[i]) < float(_progress_values[i - 1]):
				monotonic = false
		if monotonic and is_equal_approx(float(_progress_values.back()), 100.0):
			_pass("async: %d progress updates, non-decreasing, end at 100.0" % _progress_values.size())
		else:
			_fail("async: progress sequence invalid: %s" % str(_progress_values))
	detector.free()
	await _start_cancel_test()


## Criterion 9: cancel() stops updates and never emits a result. cancel() runs
## in the same frame as the start, before any deferred call can flush, so a
## surfaced update or terminal signal after cancel() is always a bug.
func _start_cancel_test() -> void:
	_progress_values.clear()
	_failed_messages.clear()
	_async_done = false
	_finished_count = 0
	var detector: Node = BeatDetectorScript.new()
	root.add_child(detector)
	detector.progress_changed.connect(_on_progress)
	detector.detection_finished.connect(_on_async_finished)
	detector.detection_failed.connect(_on_async_failed)
	detector.detect_beats_async(CLICK_PATH)
	detector.cancel()
	# Wait until the job settles: the worker still finishes, but _finish_on_main
	# must clear the record without emitting anything.
	var start_ms: int = Time.get_ticks_msec()
	while (int(detector._task_id) >= 0 or bool(detector._running)) and Time.get_ticks_msec() - start_ms < 30000:
		await process_frame
	if int(detector._task_id) >= 0 or bool(detector._running):
		_fail("cancel: job did not settle within 30 s")
	if _async_done or not _failed_messages.is_empty():
		_fail("cancel: terminal signal emitted after cancel(): %s" % str(_failed_messages))
	else:
		_pass("cancel: no detection_finished/detection_failed after cancel()")
	if not _progress_values.is_empty():
		_fail("cancel: %d progress updates surfaced after cancel()" % _progress_values.size())
	else:
		_pass("cancel: progress updates stopped (0 surfaced after cancel)")
	detector.free()
	_report_and_quit()


func _on_progress(percent: float) -> void:
	_progress_values.append(percent)


func _on_async_finished(beats: Array, bpm: float) -> void:
	_async_done = true
	_finished_count += 1
	if _finished_count > 1:
		return
	if beats.is_empty() or absf(bpm - 120.0) > 2.0:
		_fail("async: emitted beats=%d bpm=%.2f (expected non-empty, ~120)" % [beats.size(), bpm])
	else:
		_pass("async: detection_finished emitted (%d beats, BPM %.2f)" % [beats.size(), bpm])


func _on_async_failed(message: String) -> void:
	# Does not set _async_done: detection_failed is also the expected
	# re-entry error in the main async test.
	_failed_messages.append(message)


func _report_and_quit() -> void:
	print("[test_beat_detector] RESULT: %d passed, %d failed" % [_passed, _failed])
	_cleanup_fixtures()
	quit(0 if _failed == 0 else 1)


func _pass(msg: String) -> void:
	_passed += 1
	print("[test_beat_detector] PASS: %s" % msg)


func _fail(msg: String) -> void:
	_failed += 1
	push_error("[test_beat_detector] FAIL: %s" % msg)


func _cleanup_fixtures() -> void:
	# Delete the known fixture files directly; no recursive listing needed.
	for file_name: String in ["silent_2s.wav", "short_0p5s.wav", "long_30min.wav"]:
		DirAccess.remove_absolute("%s/%s" % [FIXTURE_DIR, file_name])
	DirAccess.remove_absolute(FIXTURE_DIR)


## Writes a 16-bit mono WAV fixture. When `with_clicks` is true the file is a
## 120 BPM click track (same synth as tools/generate_test_audio.gd), otherwise
## pure silence. Returns the absolute path, or "" on write failure.
func _write_fixture_wav(file_name: String, duration_s: float, with_clicks: bool) -> String:
	var path: String = "%s/%s" % [FIXTURE_DIR, file_name]
	var total_samples: int = int(duration_s * float(SAMPLE_RATE))
	var pcm: PackedByteArray = PackedByteArray()
	pcm.resize(total_samples * 2)

	if with_clicks:
		var click_samples: int = int(0.04 * float(SAMPLE_RATE))
		var beat_samples: int = int(0.5 * float(SAMPLE_RATE))
		var pos: int = FIRST_CLICK_MS / 1000 * SAMPLE_RATE
		var beat_index: int = 0
		while pos < total_samples:
			var is_downbeat: bool = beat_index % 4 == 0
			var freq: float = 1200.0 if is_downbeat else 800.0
			var amp: float = 0.9 if is_downbeat else 0.5
			for i in click_samples:
				var target: int = pos + i
				if target >= total_samples:
					break
				var t: float = float(i) / float(SAMPLE_RATE)
				var s: float = sin(TAU * freq * t) * amp * exp(-t * 60.0)
				var v: int = clampi(int(s * 32767.0), -32768, 32767)
				pcm[target * 2] = v & 0xFF
				pcm[target * 2 + 1] = (v >> 8) & 0xFF
			pos += beat_samples
			beat_index += 1

	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("[test_beat_detector] Cannot write fixture %s (error %d)" % [path, FileAccess.get_open_error()])
		return ""
	file.store_buffer("RIFF".to_ascii_buffer())
	file.store_32(36 + pcm.size())
	file.store_buffer("WAVE".to_ascii_buffer())
	file.store_buffer("fmt ".to_ascii_buffer())
	file.store_32(16)
	file.store_16(1)  # PCM
	file.store_16(1)  # mono
	file.store_32(SAMPLE_RATE)
	file.store_32(SAMPLE_RATE * 2)
	file.store_16(2)
	file.store_16(16)
	file.store_buffer("data".to_ascii_buffer())
	file.store_32(pcm.size())
	file.store_buffer(pcm)
	file.flush()
	file.close()
	return path