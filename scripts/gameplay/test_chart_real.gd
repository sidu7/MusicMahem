extends RefCounted
## Real-audio test chart — Phase 2 Task 8 (Issue #69).
##
## One note per click of the 120 BPM click track (tools/generate_test_audio.gd,
## assets/audio/test_120bpm.wav): clicks land every 500 ms starting at
## 1000 ms, so the chart runs 1000 ms → 59500 ms with 118 entries. The last
## click is 500 ms before the 60 s file ends — a note at exactly 60000 ms
## could never be judged (the song clock resets when the stream finishes).
##
## Data shape (task-07 contract, reused verbatim):
##   - Each entry is a Dictionary with exactly two keys:
##       "time" — int milliseconds from the start of the audio (never float)
##       "side" — "left" or "right"
##   - Entries are sorted ascending by "time".
##   - Sides strictly alternate, starting with "left" at 1000 ms.
##
## get_real_chart() builds a fresh chart on every call and returns a deep
## duplicate, so callers may mutate the result freely (task-07 contract:
## "returns a duplicate"; a shallow duplicate() would share the inner
## Dictionaries across calls).
##
## Non-goals: no auto-charting (Phase 3), no JSON beatmap model (Phase 3).


## Number of notes in the real-audio chart (clicks at 1000–59500 ms, step 500).
const NOTE_COUNT: int = 118
## First note time in ms (matches FIRST_CLICK_MS in the generator).
const FIRST_NOTE_MS: int = 1000
## Beat interval in ms (120 BPM).
const BEAT_MS: int = 500


## Returns a fresh, deep-copied real-audio chart: an Array[Dictionary] with
## exactly "time" (int ms) and "side" ("left"|"right") keys per entry, sorted
## by time — one note per click track beat, sides strictly alternating.
static func get_real_chart() -> Array[Dictionary]:
	var chart: Array[Dictionary] = []
	for i in NOTE_COUNT:
		chart.append({
			"time": FIRST_NOTE_MS + i * BEAT_MS,
			"side": "left" if i % 2 == 0 else "right",
		})
	# Deep duplicate: callers may mutate entries without touching this
	# provider on the next call.
	return chart.duplicate(true)