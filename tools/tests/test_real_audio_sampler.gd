extends Node
## Phase 2 Task 8 (Issue #69): drift sampler for the real-audio test.
##
## Attached as a child of the Gameplay node (added last, so it runs AFTER
## gameplay._process() each frame: test root -> gameplay -> sampler).
##
## On the first frame a note's position reaches/crosses the hit line
## (position.x <= HIT_ZONE_X), the note is exactly at the line per the
## contract formula:
##   position.x = HIT_ZONE_X + ((chart_time - song_time) / 1000) * NOTE_SPEED
## so the position error converted back to milliseconds,
##   drift_ms = (position.x - HIT_ZONE_X) / NOTE_SPEED * 1000,
## measures how far the song clock is from the chart time at the moment the
## note visually arrives. A contract-compliant clock-driven implementation
## yields drift in [-frame_step, 0] (~ -6 ms headless). A delta-integrated
## or drifted clock would diverge over the song, which is what this guards
## against (task-08: fix the clock, never the chart).
##
## Drift at the DRIFT_CHECKPOINTS is recorded into `drift_results`
## (checkpoint ms -> drift ms) for the harness to read at report time.

const _GameConstants = preload("res://scripts/core/game_constants.gd")
const _NoteBase = preload("res://scripts/gameplay/note_base.gd")

## Checkpoint chart times (ms) to record. Must match the harness's
## DRIFT_CHECKPOINTS. 59500 = last click of the 60 s track.
const CHECKPOINTS: Array[int] = [1000, 30000, 59500]

## Checkpoint ms -> drift ms, recorded when the checkpoint note crosses.
var drift_results: Dictionary = {}

## chart_time_ms -> true; one sample per note (the first crossing frame).
var _sampled: Dictionary = {}


func _process(_delta: float) -> void:
	var gameplay: Node = get_parent()
	if gameplay == null:
		return
	var container: Node = gameplay.get_node_or_null("NoteContainer")
	if container == null:
		return

	var hit_x: float = float(_GameConstants.HIT_ZONE_X)
	for child in container.get_children():
		if not (child is _NoteBase):
			continue
		var note: _NoteBase = child
		if _sampled.has(note.chart_time_ms):
			continue
		# Notes spawn at NOTE_SPAWN_X (right of the hit line); the first frame
		# their position is at/past the line is the crossing frame.
		if note.position.x > hit_x:
			continue
		_sampled[note.chart_time_ms] = true
		var drift_ms: float = (note.position.x - hit_x) / float(_GameConstants.NOTE_SPEED) * 1000.0
		# Store INT keys: the harness looks checkpoints up with int chart times
		# (chart_time_ms is a float on the note; GDScript dict lookups do not
		# guarantee int/float key equivalence across the boundary).
		if int(note.chart_time_ms) in CHECKPOINTS:
			drift_results[int(note.chart_time_ms)] = drift_ms
			print("[DriftSampler] checkpoint %d ms: position drift %.3f ms" % [int(note.chart_time_ms), drift_ms])