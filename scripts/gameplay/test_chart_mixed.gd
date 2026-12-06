extends RefCounted
## Deterministic mixed test chart — Phase 2 Task 7 (Issue #68).
##
## A hand-authored chart for exercising doubles, rapid sequences, and side
## routing against the real gameplay loop. Data shape (task-07 contract):
##   - Each entry is a Dictionary with exactly two keys:
##       "time" — int milliseconds from the start of the audio (never float)
##       "side" — "left" or "right"
##   - A double is two entries sharing the same "time" with different sides.
##   - Entries are sorted ascending by "time".
##
## Chart shape (35 notes, 1000 ms → 13000 ms — a 12 s span):
##   - 120 BPM base pattern (500 ms gaps) with sides strictly alternating.
##   - 4 doubles (same time, both sides, separate entries).
##   - 2 designed rapid runs (4 notes within 300 ms each).
##
## get_mixed_chart() builds a fresh chart on every call and returns a deep
## duplicate, so callers may mutate the result freely (task-07 contract:
## "returns a duplicate"; a shallow duplicate() would share the inner
## Dictionaries across calls).
##
## Non-goals: no JSON beatmap model (Phase 3), no editor (Phase 4).


## Returns a fresh, deep-copied mixed test chart: an Array[Dictionary] with
## exactly "time" (int ms) and "side" ("left"|"right") keys per entry, sorted
## by time, ≥ 30 entries spanning 10–15 seconds, alternating sides, with at
## least 3 doubles and 2 rapid sequences of 3+ notes within 500 ms.
static func get_mixed_chart() -> Array[Dictionary]:
	var chart: Array[Dictionary] = []
	# Opening 120 BPM alternation (500 ms gaps).
	chart.append({"time": 1000,  "side": "left"})
	chart.append({"time": 1500,  "side": "right"})
	chart.append({"time": 2000,  "side": "left"})
	chart.append({"time": 2500,  "side": "right"})
	chart.append({"time": 3000,  "side": "left"})
	chart.append({"time": 3000,  "side": "right"})  # double 1
	chart.append({"time": 3500,  "side": "left"})
	chart.append({"time": 4000,  "side": "right"})
	# Rapid run 1 — four notes within 300 ms.
	chart.append({"time": 4250,  "side": "left"})
	chart.append({"time": 4350,  "side": "right"})
	chart.append({"time": 4450,  "side": "left"})
	chart.append({"time": 4550,  "side": "right"})
	chart.append({"time": 5000,  "side": "left"})
	chart.append({"time": 5500,  "side": "right"})
	chart.append({"time": 6000,  "side": "left"})
	chart.append({"time": 6000,  "side": "right"})  # double 2
	chart.append({"time": 6500,  "side": "left"})
	chart.append({"time": 7000,  "side": "right"})
	# Rapid run 2 — four notes within 300 ms.
	chart.append({"time": 7500,  "side": "left"})
	chart.append({"time": 7600,  "side": "right"})
	chart.append({"time": 7700,  "side": "left"})
	chart.append({"time": 7800,  "side": "right"})
	chart.append({"time": 8000,  "side": "left"})
	chart.append({"time": 8500,  "side": "right"})
	chart.append({"time": 9000,  "side": "left"})
	chart.append({"time": 9500,  "side": "right"})
	chart.append({"time": 10000, "side": "left"})
	chart.append({"time": 10000, "side": "right"}) # double 3
	chart.append({"time": 10500, "side": "left"})
	chart.append({"time": 11000, "side": "right"})
	chart.append({"time": 11500, "side": "left"})
	chart.append({"time": 11500, "side": "right"}) # double 4
	chart.append({"time": 12000, "side": "left"})
	chart.append({"time": 12500, "side": "right"})
	chart.append({"time": 13000, "side": "left"})
	# Deep duplicate: callers may mutate entries without touching this
	# provider on the next call.
	return chart.duplicate(true)