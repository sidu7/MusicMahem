extends Node
## Beat detector — WAV onset + BPM estimation (Phase 3 Tasks 1-2, Issues #70-#71).
##
## Baseline per the Phase 3 scope decision: only `AudioStreamWAV` exposes PCM
## samples in Godot 4.7, so OGG/MP3 must be converted to WAV first (Task 7).
## The algorithm is a pure, thread-safe static helper (`analyze_wav`); the node
## wrapper runs it on a `WorkerThreadPool` task with progress and cancellation
## (Task 2), and Task 4 consumes `beats_ms` / `bpm` for chart generation.
##
## Pipeline: load 16-bit PCM -> mono float [-1, 1] -> downsample to ~11 kHz
## by block averaging -> RMS energy frames (1024/512) -> positive spectral
## flux -> adaptive threshold (mean + 1.0 * std over a 2 s window) -> local
## maxima with 80 ms minimum inter-onset interval -> sub-frame attack
## refinement -> BPM from the median inter-onset interval (clamped 60..200).

signal progress_changed(percent: float)
signal detection_finished(beats_ms: Array, bpm: float)
signal detection_failed(message: String)

## Analysis constants (task-01-beat-detector.md steps 4-10).
const TARGET_RATE: int = 11025
const FRAME_SIZE: int = 1024
const HOP_SIZE: int = 512
const WINDOW_S: float = 2.0
const THRESHOLD_MULT: float = 1.0
const MIN_IOI_MS: int = 80
const MIN_BEATS: int = 4
## Files longer than this are capped to their first 10 minutes (acceptance 6).
const MAX_ANALYSIS_S: float = 600.0
## Fraction of the frame peak a sample must reach to count as the attack.
const ATTACK_RATIO: float = 0.5

var _running: bool = false
var _cancelled: bool = false
var _task_id: int = -1


## Pure helper, safe to call from a worker thread (no node state, no signals).
## progress_cb (optional) is invoked with a float 0..100, throttled to 5%
## steps; the caller decides how to marshal it to the main thread.
## Returns: {"ok": bool, "beats_ms": Array[int], "bpm": float, "error": String}
## plus an optional "warning": String when the file was capped.
static func analyze_wav(path: String, progress_cb: Callable = Callable()) -> Dictionary:
	var result: Dictionary = {"ok": false, "beats_ms": [], "bpm": 0.0, "error": ""}

	# Step 1: load. Only AudioStreamWAV exposes PCM (Phase 3 scope decision).
	var stream: AudioStreamWAV = AudioStreamWAV.load_from_file(path)
	if stream == null:
		result["error"] = "Unsupported or corrupt WAV"
		return result

	# Step 2: baseline supports 16-bit PCM only.
	if stream.format != AudioStreamWAV.FORMAT_16_BITS:
		result["error"] = "Unsupported WAV format: only 16-bit PCM is supported"
		return result
	if stream.mix_rate <= 0:
		result["error"] = "Invalid WAV sample rate"
		return result

	var channels: int = 2 if stream.stereo else 1
	var data: PackedByteArray = stream.data
	var frame_count: int = data.size() / (2 * channels)
	if frame_count == 0:
		result["error"] = "WAV contains no samples"
		return result

	var length_s: float = float(frame_count) / float(stream.mix_rate)
	# Acceptance 5: reject anything shorter than 1 second.
	if length_s < 1.0:
		result["error"] = "File shorter than 1 second"
		return result

	# Acceptance 6: cap very long files at 10 minutes with a warning.
	var warning: String = ""
	if length_s > MAX_ANALYSIS_S:
		frame_count = int(MAX_ANALYSIS_S * float(stream.mix_rate))
		warning = "File capped to the first %d seconds for analysis" % int(MAX_ANALYSIS_S)
		push_warning("[BeatDetector] %s" % warning)

	# Steps 3-4: mono float [-1, 1], then block-average downsample.
	var mono: PackedFloat32Array = _to_mono_f32(data, frame_count, channels)
	var samples: PackedFloat32Array = _downsample(mono, stream.mix_rate, progress_cb)
	var rate: int = int(round(float(stream.mix_rate) / _downsample_factor(stream.mix_rate)))
	if samples.size() < FRAME_SIZE:
		result["error"] = "No clear beats detected"
		return result

	# Steps 5-9: energy envelope, flux, adaptive threshold, onsets, timing.
	var beats_ms: Array = _detect_onsets_ms(samples, rate, warning)
	if beats_ms.is_empty():
		result["error"] = "No clear beats detected"
		return result

	# Step 10: BPM from the median inter-onset interval, clamped 60..200.
	var diffs: Array = []
	for i in range(1, beats_ms.size()):
		diffs.append(int(beats_ms[i]) - int(beats_ms[i - 1]))
	diffs.sort()
	var median_ms: float = 0.0
	var half: int = diffs.size() / 2
	if diffs.size() % 2 == 1:
		median_ms = float(diffs[half])
	else:
		median_ms = (float(diffs[half - 1]) + float(diffs[half])) * 0.5
	if median_ms <= 0.0:
		result["error"] = "No clear beats detected"
		return result
	var bpm: float = clampf(60000.0 / median_ms, 60.0, 200.0)

	if not warning.is_empty():
		result["warning"] = warning
	result["ok"] = true
	result["beats_ms"] = beats_ms
	result["bpm"] = bpm
	return result


## Node-side wrapper: runs the analysis on a WorkerThreadPool task (Task 2)
## and marshals progress/results through signals on the main thread. Emits at
## most one terminal signal per detection. One job at a time (non-goal: no
## concurrent detections).
func detect_beats_async(path: String) -> void:
	if _running:
		detection_failed.emit("Detection already running")
		return
	_running = true
	_cancelled = false
	_task_id = WorkerThreadPool.add_task(
		Callable(self, "_worker").bind(path), false, "BeatDetector"
	)


func cancel() -> void:
	_cancelled = true


func _exit_tree() -> void:
	# Never let the worker touch a freed node: cancel and wait for the task
	# before the engine frees us (task-02 pitfalls). wait_for_task_completion
	# blocks this (main) thread only until the running analysis finishes.
	_cancelled = true
	if _task_id >= 0:
		var err: Error = WorkerThreadPool.wait_for_task_completion(_task_id)
		if err != OK:
			push_warning("[BeatDetector] wait_for_task_completion at exit: %d" % err)
		_task_id = -1
	_running = false


## Runs on the worker thread: pure analysis only (no node state, no signals,
## no scene access). The single deferred hop back to the main thread is the
## only cross-thread contact point.
func _worker(path: String) -> void:
	var result: Dictionary = analyze_wav(path, Callable(self, "_report_progress"))
	call_deferred("_finish_on_main", result)


## Runs on the worker thread (invoked by analyze_wav's progress callback):
## skip when cancelled, otherwise defer the hop to the main thread.
func _report_progress(percent: float) -> void:
	if _cancelled:
		return
	call_deferred("_emit_progress", percent)


## Main thread: re-check cancellation — progress calls already queued before
## cancel() must not surface after it — then relay to the UI.
func _emit_progress(percent: float) -> void:
	if _cancelled:
		return
	progress_changed.emit(percent)


## Main thread, deferred from the worker: settle the task record, then emit
## exactly one terminal signal.
func _finish_on_main(result: Dictionary) -> void:
	if _task_id >= 0:
		var err: Error = WorkerThreadPool.wait_for_task_completion(_task_id)
		if err != OK:
			push_warning("[BeatDetector] wait_for_task_completion: %d" % err)
		_task_id = -1
	_running = false
	if _cancelled:
		return
	var ok: bool = bool(result.get("ok", false))
	if ok:
		# Close the progress bar before the terminal signal (Task 6 UI).
		progress_changed.emit(100.0)
		detection_finished.emit(result.get("beats_ms", []), float(result.get("bpm", 0.0)))
	else:
		detection_failed.emit(str(result.get("error", "Detection failed")))


# ---------------------------------------------------------------------------
# Static helpers (thread-safe: no node state touched)
# ---------------------------------------------------------------------------


static func _downsample_factor(mix_rate: int) -> int:
	return int(maxf(1.0, round(float(mix_rate) / float(TARGET_RATE))))


static func _to_mono_f32(data: PackedByteArray, frame_count: int, channels: int) -> PackedFloat32Array:
	var mono: PackedFloat32Array = PackedFloat32Array()
	mono.resize(frame_count)
	for f in frame_count:
		var acc: float = 0.0
		for c in channels:
			var lo: int = data[(f * channels + c) * 2]
			var hi: int = data[(f * channels + c) * 2 + 1]
			var s: int = (hi << 8) | lo
			if s >= 0x8000:
				s -= 0x10000
			acc += float(s) / 32768.0
		mono[f] = acc / float(channels)
	return mono


static func _downsample(mono: PackedFloat32Array, mix_rate: int, progress_cb: Callable) -> PackedFloat32Array:
	var factor: int = _downsample_factor(mix_rate)
	var out_len: int = mono.size() / factor
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(out_len)
	var last_percent: float = -100.0
	for i in out_len:
		var acc: float = 0.0
		for j in factor:
			acc += mono[i * factor + j]
		out[i] = acc / float(factor)
		if progress_cb.is_valid() and i % 4096 == 0:
			var percent: float = float(i) / float(out_len) * 50.0
			if percent - last_percent >= 5.0:
				last_percent = percent
				progress_cb.call(percent)
	return out


## Steps 5-9: RMS envelope -> positive flux -> adaptive threshold -> local
## maxima -> min-IOI filtering -> sub-frame attack refinement -> sorted ms.
static func _detect_onsets_ms(samples: PackedFloat32Array, rate: int, warning: String) -> Array:
	var n: int = samples.size()
	var frame_count: int = (n - FRAME_SIZE) / HOP_SIZE + 1
	if frame_count <= 0:
		return []

	# Step 5: RMS energy per frame.
	var rms: PackedFloat32Array = PackedFloat32Array()
	rms.resize(frame_count)
	for i in frame_count:
		var start: int = i * HOP_SIZE
		var sq_sum: float = 0.0
		for j in FRAME_SIZE:
			var v: float = samples[start + j]
			sq_sum += v * v
		rms[i] = sqrt(sq_sum / float(FRAME_SIZE))

	# Step 6: positive flux.
	var flux: PackedFloat32Array = PackedFloat32Array()
	flux.resize(frame_count)
	flux[0] = rms[0]
	for i in range(1, frame_count):
		flux[i] = maxf(0.0, rms[i] - rms[i - 1])

	# Step 7: adaptive threshold, mean + 1.0 * std over a 2 s window.
	# Prefix sums keep the sliding window O(1) per frame.
	var window_frames: int = int(WINDOW_S * float(rate) / float(HOP_SIZE))
	var prefix: PackedFloat64Array = PackedFloat64Array()
	var prefix_sq: PackedFloat64Array = PackedFloat64Array()
	prefix.resize(frame_count + 1)
	prefix_sq.resize(frame_count + 1)
	for i in frame_count:
		prefix[i + 1] = prefix[i] + float(flux[i])
		prefix_sq[i + 1] = prefix_sq[i] + float(flux[i]) * float(flux[i])

	# Candidate onsets: local maxima of flux above their local threshold.
	var candidates: Array = []  # [{ms: int, flux: float}]
	for i in frame_count:
		var f: float = flux[i]
		if f <= 0.0:
			continue
		if i > 0 and flux[i - 1] > f:
			continue
		if i < frame_count - 1 and flux[i + 1] > f:
			continue
		var lo: int = maxi(0, i - window_frames / 2)
		var hi: int = mini(frame_count, i + window_frames / 2 + 1)
		var count: int = hi - lo
		var mean: float = (prefix[hi] - prefix[lo]) / float(count)
		var variance: float = (prefix_sq[hi] - prefix_sq[lo]) / float(count) - mean * mean
		var threshold: float = mean + THRESHOLD_MULT * sqrt(maxf(0.0, variance))
		if f > threshold:
			candidates.append({"ms": _frame_center_ms(i, rate), "flux": f, "frame": i})

	if candidates.is_empty():
		return []

	# Step 8: enforce MIN_IOI_MS, keeping the stronger onset when two are close.
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["ms"] < b["ms"])
	var accepted: Array = []
	for cand in candidates:
		if accepted.is_empty() or int(cand["ms"]) - int(accepted[accepted.size() - 1]["ms"]) >= MIN_IOI_MS:
			accepted.append(cand)
		elif float(cand["flux"]) > float(accepted[accepted.size() - 1]["flux"]):
			accepted[accepted.size() - 1] = cand

	# Step 9: convert to ms with sub-frame attack refinement so onsets land
	# within a few ms of the true click even with 93 ms frames.
	var beats: Array = []
	for cand in accepted:
		var frame: int = cand["frame"]
		var attack_ms: int = _refine_attack_ms(samples, frame, rate)
		beats.append(attack_ms)
	beats.sort()
	return beats


static func _frame_center_ms(frame: int, rate: int) -> int:
	return int(round((float(frame * HOP_SIZE) + float(FRAME_SIZE) / 2.0) / float(rate) * 1000.0))


## Scan the onset frame for the first sample reaching ATTACK_RATIO of the
## frame's peak amplitude; that is the click attack. Falls back to the frame
## center when no clear attack is found inside the frame.
static func _refine_attack_ms(samples: PackedFloat32Array, frame: int, rate: int) -> int:
	var start: int = frame * HOP_SIZE
	var end: int = min(start + FRAME_SIZE, samples.size())
	if end <= start:
		return _frame_center_ms(frame, rate)
	var peak: float = 0.0
	for i in range(start, end):
		peak = maxf(peak, absf(samples[i]))
	if peak <= 0.0:
		return _frame_center_ms(frame, rate)
	var trigger: float = peak * ATTACK_RATIO
	for i in range(start, end):
		if absf(samples[i]) >= trigger:
			return int(round(float(i) / float(rate) * 1000.0))
	return _frame_center_ms(frame, rate)