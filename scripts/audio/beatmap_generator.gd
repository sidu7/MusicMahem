class_name BeatmapGenerator
extends RefCounted
## Beatmap generator — deterministic beats -> note chart (Phase 3 Task 4, Issue #73).
##
## Converts sorted integer-millisecond beat timestamps (from `BeatDetector`)
## into note entries {"time": int, "side": "left"|"right"} for one of four
## difficulties. Pure static helper: same (beats, difficulty, seed) always
## produces identical output, so Task 6 (wizard logic) and Phase 4 Task 9
## (regeneration in the editor) get reproducible charts.
##
## Density knobs per difficulty (task-04 implementation steps 2-7):
##   - skip ratio: fraction of beats dropped (Easy 50%, Normal 15%, Hard/Expert 0%)
##   - double rate: one double (both sides at the same time) every N kept notes
##   - minimum spacing: notes closer than this (except same-time doubles) are dropped
##   - offbeats: Expert always adds midpoint notes between consecutive beats;
##     Hard only does so below 80 BPM (slow songs need more density)
##   - above 160 BPM, Easy/Normal get extra skipping to stay playable

const DIFFICULTIES: Array[String] = ["Easy", "Normal", "Hard", "Expert"]

## Fraction of beats dropped per difficulty (step 2).
const SKIP_RATIO: Dictionary = {
	"Easy": 0.50,
	"Normal": 0.15,
	"Hard": 0.0,
	"Expert": 0.0,
}
## One double every N kept notes (step 5).
const DOUBLE_EVERY: Dictionary = {
	"Easy": 8,
	"Normal": 6,
	"Hard": 4,
	"Expert": 2,
}
## Minimum gap between kept note times in ms (step 6).
const MIN_SPACING_MS: Dictionary = {
	"Easy": 200,
	"Normal": 150,
	"Hard": 100,
	"Expert": 80,
}
## Fast/slow BPM thresholds for the step-7 adjustments.
const FAST_BPM: float = 160.0
const SLOW_BPM: float = 80.0
## Extra skip ratio applied to Easy/Normal above FAST_BPM (step 7).
const FAST_EXTRA_SKIP: float = 0.20


## Generate chart notes from detected beats.
## Returns Array[Dictionary] with {"time": int, "side": "left"|"right"},
## sorted by time then side ("left" before "right"), with no duplicate
## (time, side) pair. Empty input yields an empty array; an unknown
## difficulty falls back to "Normal" with a warning.
static func generate(beats_ms: Array, difficulty: String, bpm: float, seed_value: int = 0) -> Array:
	var diff: String = difficulty
	if not DIFFICULTIES.has(diff):
		push_warning("BeatmapGenerator: unknown difficulty '%s', falling back to Normal" % difficulty)
		diff = "Normal"

	var times: Array[int] = _clean_times(beats_ms)
	var notes: Array = []
	if times.is_empty():
		return notes

	# Step 3: seeded RNG — deterministic for the same (difficulty, seed).
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(diff) + seed_value

	# Step 2/7 density parameters.
	var skip_ratio: float = SKIP_RATIO[diff]
	if bpm > FAST_BPM and (diff == "Easy" or diff == "Normal"):
		skip_ratio += FAST_EXTRA_SKIP
	var double_every: int = DOUBLE_EVERY[diff]
	# Step 7: offbeats on Expert always; Hard only when the song is slow.
	var add_offbeats: bool = diff == "Expert" or (diff == "Hard" and bpm < SLOW_BPM)

	# Steps 4-5: keep beats, mark doubles, optionally add offbeat midpoints.
	# candidates[i] = {"time": int, "double": bool}
	var candidates: Array = []
	var kept_count: int = 0
	for i: int in times.size():
		if rng.randf() < skip_ratio:
			continue
		var t: int = times[i]
		kept_count += 1
		var is_double: bool = double_every > 0 and kept_count % double_every == 0
		candidates.append({"time": t, "double": is_double})
		if add_offbeats and i + 1 < times.size():
			var mid: int = (t + times[i + 1]) / 2
			if mid > t:
				candidates.append({"time": mid, "double": false})

	# Step 4 + step 8: assign sides, then sort by time, then side.
	notes = _assign_sides(candidates)
	notes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["time"] != b["time"]:
			return a["time"] < b["time"]
		return a["side"] < b["side"])

	# Step 6: drop notes that are too close; same-time doubles survive together.
	return _enforce_spacing(notes, MIN_SPACING_MS[diff])


## Clean input: ints only, non-negative only, sorted, de-duplicated.
## Guards against notes before 0 ms (pitfall) and duplicate timestamps.
static func _clean_times(beats_ms: Array) -> Array[int]:
	var times: Array[int] = []
	for raw: Variant in beats_ms:
		if typeof(raw) != TYPE_INT:
			continue
		var t: int = raw
		if t >= 0:
			times.append(t)
	times.sort()
	var deduped: Array[int] = []
	for t: int in times:
		if deduped.is_empty() or deduped[deduped.size() - 1] != t:
			deduped.append(t)
	return deduped


## Step 4: alternate sides starting with left; doubles emit both sides at
## the same time (pitfall: never one dictionary with two side keys).
static func _assign_sides(candidates: Array) -> Array:
	var notes: Array = []
	var side_index: int = 0
	for candidate: Dictionary in candidates:
		var t: int = candidate["time"]
		if candidate["double"]:
			notes.append({"time": t, "side": "left"})
			notes.append({"time": t, "side": "right"})
			side_index += 2
		else:
			notes.append({"time": t, "side": "left" if side_index % 2 == 0 else "right"})
			side_index += 1
	return notes


## Step 6: iterate sorted notes; keep a whole time group only when it is at
## least min_spacing away from the last kept time. Same-time groups (doubles)
## are exempt from spacing between themselves but must respect it vs. the
## previous kept time.
static func _enforce_spacing(notes: Array, min_spacing: int) -> Array:
	var kept: Array = []
	var last_time: int = -1
	var i: int = 0
	while i < notes.size():
		var t: int = notes[i]["time"]
		if last_time >= 0 and t - last_time < min_spacing:
			# Drop this whole time group.
			while i < notes.size() and notes[i]["time"] == t:
				i += 1
			continue
		# Keep the whole group (both sides of a double share the time).
		while i < notes.size() and notes[i]["time"] == t:
			kept.append(notes[i])
			i += 1
		last_time = t
	return kept