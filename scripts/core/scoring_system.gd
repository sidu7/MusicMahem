extends Node
## Scoring System — tracks score, combo, max_combo, and accuracy during a play session.
## Registered as an AutoLoad singleton in project.godot.


## Emitted when the player's score changes.
signal score_changed(new_score: int)
## Emitted when the player's combo changes.
signal combo_changed(new_combo: int)
## Emitted when a new max combo is reached.
signal max_combo_reached(max_combo: int)


## Score values.
const PERFECT_SCORE: int = 300
const GOOD_SCORE: int = 100
const MAX_SCORE_VALUE: int = 300


# --- Stats ---

var score: int = 0
var combo: int = 0
var max_combo: int = 0

var _perfects: int = 0
var _goods: int = 0
var _misses: int = 0


## Get the current accuracy (0.0–1.0).
## accuracy = (sum of hit values) / (300 × total notes).
## Returns 1.0 if no notes have been processed.
func get_accuracy() -> float:
	var total_notes: int = _perfects + _goods + _misses
	if total_notes == 0:
		return 1.0
	var total_hit_value: int = (_perfects * PERFECT_SCORE) + (_goods * GOOD_SCORE)
	return float(total_hit_value) / (MAX_SCORE_VALUE * total_notes)


## Register a perfect hit.
func perfect_hit() -> void:
	_perfects += 1
	score += PERFECT_SCORE
	if combo > 0:
		combo += 1
		if combo > max_combo:
			max_combo = combo
			max_combo_reached.emit(max_combo)
	combo_changed.emit(combo)
	score_changed.emit(score)


## Register a good hit.
func good_hit() -> void:
	_goods += 1
	score += GOOD_SCORE
	if combo > 0:
		combo += 1
		if combo > max_combo:
			max_combo = combo
			max_combo_reached.emit(max_combo)
	combo_changed.emit(combo)
	score_changed.emit(score)


## Register a miss. Resets combo to 0.
func miss() -> void:
	_misses += 1
	combo = 0
	combo_changed.emit(combo)


## Reset all stats to initial values.
func reset() -> void:
	score = 0
	combo = 0
	max_combo = 0
	_perfects = 0
	_goods = 0
	_misses = 0
	score_changed.emit(0)
	combo_changed.emit(0)


## Get a dictionary with all final results.
func get_results() -> Dictionary:
	return {
		"score": score,
		"combo": combo,
		"max_combo": max_combo,
		"perfects": _perfects,
		"goods": _goods,
		"misses": _misses,
		"accuracy": get_accuracy(),
	}
