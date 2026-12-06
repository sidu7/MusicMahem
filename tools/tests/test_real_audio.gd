extends Node
## Test Real Audio (Phase 2 Task 8, Issue #69) — full 60 s playthrough of the
## real 120 BPM click track with the real chart, verifying:
##   1. WAV is exactly 60.0 s, 44.1 kHz mono 16-bit (read back from disk).
##   2. Note/click sync: at checkpoints (1 s, 30 s, 59.5 s) the note's
##      position error at the hit-line crossing converts to ≤ 20 ms of clock
##      drift (sampled by test_real_audio_sampler.gd, recorded there).
##   3. All Phase 2 feedback fires over the whole song: drum flash (drum_hit),
##      hit ring (HitEffect under Effects), judgment + combo (ScoringSystem),
##      final score/rank, rank screen (RankScreen under UILayer at finish).
##   4. No orphan nodes: NoteContainer and Effects are empty ~0.45 s after
##      finish (hit effects self-free after 0.4 s; notes queue_free on hit).
##
## Auto-hit strategy (position-based, clock-agnostic):
##   Per-frame order is test root -> gameplay -> sampler (sampler is gameplay's
##   last child). The test presses a note on the first frame it SEES the note
##   at/past the hit line (position.x <= HIT_ZONE_X) — that is one frame AFTER
##   the sampler sampled the crossing, so there is no race. The press lands
##   within ~2 frame steps (~12 ms headless) of the chart time: perfect.
##   118 perfects -> score 118*300 = 35400, accuracy 1.0, rank "S".
##
## HOW TO RUN (as main scene — autoloads required; -s does not run _process):
##   godot --headless --path . res://tools/tests/test_real_audio.tscn --quit-after 15000
## (--quit-after counts engine iterations, ~175 fps headless ≈ 86 s of song;
## the full 60 s playthrough + 0.45 s orphan sweep needs ~10600 iterations.)
## Exit code 0 = all checks pass.
##
## Built by res://tools/builders/test_real_audio_builder.gd.


const _GameConstants = preload("res://scripts/core/game_constants.gd")
const _NoteBase = preload("res://scripts/gameplay/note_base.gd")
const _TestRealChart = preload("res://scripts/gameplay/test_chart_real.gd")

## Gameplay scene (default chart = real chart, auto-starts in _ready()).
const GAMEPLAY_SCENE_PATH: String = "res://scenes/gameplay.tscn"

## Drift checkpoints (chart times, ms). 59500 = last click. Must match the
## sampler's CHECKPOINTS.
const DRIFT_CHECKPOINTS: Array[int] = [1000, 30000, 59500]
## Max allowed drift between sampled note position and the contract formula.
const MAX_DRIFT_MS: float = 20.0

## Frame-step sanity bound (headless ~6 ms). Press deltas are ≤ ~2 frame
## steps, so anything above 23 ms would push hits toward the perfect/good
## boundary and must be investigated.
const MAX_FRAME_STEP_MS: float = 23.0

## Orphan sweep after finish: hit effects live 0.4 s, so wait 0.45 s.
const ORPHAN_SWEEP_S: float = 0.45

## Total number of real-chart notes and the all-perfect score (300 each).
const EXPECTED_NOTE_COUNT: int = 118
const EXPECTED_SCORE: int = EXPECTED_NOTE_COUNT * 300

## Expected checks for _report(); guards against silently skipped checks.
const EXPECTED_CHECKS: int = 17

var _gameplay: Node = null
var _sampler: Node = null
var _note_container: Node = null
var _effects: Node = null
## ScoringSystem autoload, resolved at runtime (keeps --check-only clean,
## which does not register autoloads).
var _scoring: Node = null

var _checks_run: int = 0
var _checks_passed: int = 0

var _frame_step_max_ms: float = 0.0
## True from the first auto-press until finish. Frame steps are only tracked
## during this window: startup spikes (scene/audio decode before any note
## exists) are not evidence about hit timing.
var _in_play: bool = false
## chart_time_ms -> true; one press per note (never press twice).
var _pressed: Dictionary = {}

var _drum_hits: Array[String] = []
var _judgments: Array[String] = []
var _max_effects_alive: int = 0

var _finished: bool = false
var _finish_results: Dictionary = {}
var _quit_timer_killed: bool = false
var _orphan_sweep_us: int = 0

var _game_finished_handler: Callable


func _ready() -> void:
	print("=== Test Real Audio (Phase 2 Task 8, Issue #69) ===")

	# --- Checks 1–2: the WAV is exactly 60 s, 44.1 kHz mono 16-bit ---
	var stream: AudioStreamWAV = AudioStreamWAV.load_from_file("res://assets/audio/test_120bpm.wav")
	var wav_ok: bool = stream != null and stream.mix_rate == 44100 \
		and stream.format == AudioStreamWAV.FORMAT_16_BITS and not stream.stereo
	var wav_ms: float = -1.0
	if wav_ok:
		# Mono 16-bit: 2 bytes per sample → samples = bytes / 2.
		wav_ms = float(stream.data.size()) / 2.0 / float(stream.mix_rate) * 1000.0
	_check(wav_ok, "test_120bpm.wav loads as 44.1 kHz mono 16-bit")
	_check(is_equal_approx(wav_ms, 60000.0), "WAV duration is 60.0 s (got %.1f ms)" % wav_ms)

	# --- Chart provider sanity ---
	var chart: Array = _TestRealChart.get_real_chart()
	_check(chart.size() == EXPECTED_NOTE_COUNT,
		"real chart has %d notes (got %d)" % [EXPECTED_NOTE_COUNT, chart.size()])

	# --- Boot the gameplay scene (default chart = real chart; auto-starts) ---
	var packed: PackedScene = load(GAMEPLAY_SCENE_PATH)
	_gameplay = packed.instantiate()
	add_child(_gameplay)
	_note_container = _gameplay.get_node("NoteContainer")
	_effects = _gameplay.get_node("Effects")

	# --- Wire observation ---
	var drum: Node = _gameplay.get_node("Drum")
	drum.drum_hit.connect(_on_drum_hit)
	_scoring = get_node("/root/ScoringSystem")
	_scoring.judgment_emitted.connect(_on_judgment)
	_game_finished_handler = _on_game_finished
	_gameplay.game_finished.connect(_game_finished_handler)

	# Sampler: last child of gameplay so it samples AFTER gameplay._process()
	# in the same frame (children process in tree order).
	_sampler = Node.new()
	_sampler.set_script(load("res://tools/tests/test_real_audio_sampler.gd"))
	_gameplay.add_child(_sampler)

	print("=== Wiring complete; awaiting gameplay frames ===")


func _process(_delta: float) -> void:
	# Frame-step sanity (engine real time while playing). Only tracked inside
	# the play window (first press → finish): startup spikes from scene/audio
	# decode happen before any note exists and say nothing about hit timing.
	if _in_play and not _finished:
		var step_ms: float = _delta * 1000.0
		if step_ms > _frame_step_max_ms:
			_frame_step_max_ms = step_ms

	# --- Kill gameplay's headless auto-quit Timer ---
	# finish_game() adds it AFTER emitting game_finished, so it only exists
	# from the next frame on. Stopping it lets the test own the exit code and
	# timing (the orphan sweep runs 0.45 s after finish).
	if _finished and not _quit_timer_killed:
		for child in _gameplay.get_children():
			if child is Timer:
				child.stop()
				child.queue_free()
		_quit_timer_killed = true

	# --- Position-based auto-hit ---
	# Press a note on the first frame its position is seen at/past the hit
	# line. The test root runs BEFORE gameplay each frame, so this is always
	# one frame AFTER the sampler sampled the crossing (no race), and the
	# press lands within ~2 frame steps of the chart time (perfect window).
	var hit_x: float = float(_GameConstants.HIT_ZONE_X)
	for child in _note_container.get_children():
		if not (child is _NoteBase):
			continue
		var note: _NoteBase = child
		if note.is_hit or note.is_missed:
			continue
		if _pressed.has(note.chart_time_ms):
			continue
		if note.position.x <= hit_x:
			_pressed[note.chart_time_ms] = true
			_in_play = true
			_gameplay.evaluate_hit(note.side)

	# --- Hit-ring spawn tracking ---
	_max_effects_alive = maxi(_max_effects_alive, _effects.get_child_count())

	# --- Post-finish orphan sweep ---
	if _finished:
		if _orphan_sweep_us == 0:
			_orphan_sweep_us = Time.get_ticks_usec() + int(ORPHAN_SWEEP_S * 1000000.0)
		elif Time.get_ticks_usec() >= _orphan_sweep_us:
			var orphans_note: int = _note_container.get_child_count()
			var orphans_effect: int = _effects.get_child_count()
			_check(orphans_note == 0, "NoteContainer empty after finish (orphans: %d)" % orphans_note)
			_check(orphans_effect == 0, "Effects empty after finish (orphans: %d)" % orphans_effect)
			_report_and_quit()


func _on_drum_hit(_side: String) -> void:
	_drum_hits.append("hit")


func _on_judgment(kind: String) -> void:
	_judgments.append(kind)


func _on_game_finished(results: Dictionary) -> void:
	_finished = true
	_finish_results = results
	print("=== Game finished: %s ===" % str(results))


func _report_and_quit() -> void:
	print("=== Results ===")
	print("  drum_hit emissions: %d" % _drum_hits.size())
	print("  judgments: %d (perfect=%d good=%d miss=%d)" % [
		_judgments.size(),
		_judgments.count("perfect"), _judgments.count("good"), _judgments.count("miss"),
	])
	print("  final results: %s" % str(_finish_results))
	print("  max effects alive: %d" % _max_effects_alive)
	print("  max frame step (during play): %.2f ms" % _frame_step_max_ms)
	print("  notes pressed: %d" % _pressed.size())

	# --- Drift checks (recorded by the sampler at each crossing) ---
	var drift_results: Dictionary = _sampler.get("drift_results")
	for cp in DRIFT_CHECKPOINTS:
		if not drift_results.has(cp):
			_check(false, "drift checkpoint %d ms: sampler recorded nothing" % cp)
			continue
		var drift_ms: float = float(drift_results[cp])
		print("  drift @ %d ms: %.3f ms" % [cp, drift_ms])
		_check(absf(drift_ms) <= MAX_DRIFT_MS,
			"drift at %d ms ≤ %.0f ms (got %.3f ms)" % [cp, MAX_DRIFT_MS, drift_ms])

	# --- Feedback / scoring assertions ---
	_check(_judgments.count("perfect") == EXPECTED_NOTE_COUNT,
		"all %d notes judged perfect (got %d)" % [EXPECTED_NOTE_COUNT, _judgments.count("perfect")])
	_check(_judgments.count("miss") == 0, "zero misses (got %d)" % _judgments.count("miss"))
	_check(_drum_hits.size() == EXPECTED_NOTE_COUNT,
		"drum flash fired per hit (%d drum_hit vs %d notes)" % [_drum_hits.size(), EXPECTED_NOTE_COUNT])
	_check(_max_effects_alive >= 1, "hit ring spawned at least once (max alive: %d)" % _max_effects_alive)

	var rank_node: Node = _gameplay.get_node_or_null("UILayer/RankScreen")
	_check(rank_node != null, "RankScreen present under UILayer at finish")

	_check(int(_finish_results.get("score", -1)) == EXPECTED_SCORE,
		"final score == %d (all perfect; got %s)" % [EXPECTED_SCORE, str(_finish_results.get("score"))])
	_check(str(_finish_results.get("rank", "")) == "S",
		"final rank == S (accuracy 1.0; got %s)" % str(_finish_results.get("rank")))
	_check(int(_finish_results.get("max_combo", -1)) == EXPECTED_NOTE_COUNT,
		"final max_combo == %d (got %s)" % [EXPECTED_NOTE_COUNT, str(_finish_results.get("max_combo"))])

	_check(_frame_step_max_ms <= MAX_FRAME_STEP_MS,
		"frame step stayed ≤ %.0f ms so hits stay perfect (max %.2f ms)" % [MAX_FRAME_STEP_MS, _frame_step_max_ms])

	_report()


func _check(condition: bool, message: String) -> void:
	_checks_run += 1
	if condition:
		_checks_passed += 1
		print("[PASS] " + message)
	else:
		print("[FAIL] " + message)


func _report() -> void:
	print("=== Test Real Audio: %d/%d checks passed ===" % [_checks_passed, _checks_run])
	if _checks_run != EXPECTED_CHECKS:
		push_error("[test_real_audio] Ran %d checks but expected %d — some checks were skipped (likely a silent method-call failure). Treating as FAILURE." % [_checks_run, EXPECTED_CHECKS])
		_checks_passed = 0
	if _checks_passed == _checks_run and _checks_run == EXPECTED_CHECKS:
		print("=== ALL CHECKS PASSED ===")
		get_tree().quit(0)
	else:
		print("=== TEST FAILED ===")
		get_tree().quit(1)


func _exit_tree() -> void:
	if is_instance_valid(_gameplay) and _gameplay.game_finished.is_connected(_game_finished_handler):
		_gameplay.game_finished.disconnect(_game_finished_handler)