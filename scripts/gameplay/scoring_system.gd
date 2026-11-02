class_name ScoringSystem extends Node
"""Tracks score, combo, accuracy, and rank throughout gameplay."""

var score: int = 0
var combo: int = 0
var max_combo: int = 0
var perfects: int = 0
var goods: int = 0
var oks: int = 0
var poors: int = 0
var misses: int = 0
var total_notes: int = 0
var total_hit_notes: int = 0

signal score_changed(new_score: int)
signal combo_changed(new_combo: int)
signal max_combo_changed(new_max: int)

const SCORE_TABLE: Dictionary = {
	"Perfect": 300,
	"Good": 100,
	"Ok": 50,
	"Poor": 0,
	"Miss": 0,
}

const COMBO_TABLE: Dictionary = {
	"Perfect": true,
	"Good": true,
	"Ok": true,
	"Poor": false,
	"Miss": false,
}


func on_note_hit(judgment: String) -> void:
	var points: int = SCORE_TABLE.get(judgment, 0)
	score += points
	total_hit_notes += 1

	if COMBO_TABLE.get(judgment, false):
		combo += 1
		if combo > max_combo:
			max_combo = combo
			max_combo_changed.emit(max_combo)
	else:
		combo = 0

	match judgment:
		"Perfect": perfects += 1
		"Good": goods += 1
		"Ok": oks += 1
		"Poor": poors += 1

	score_changed.emit(score)
	combo_changed.emit(combo)


func on_miss_press() -> void:
	combo = 0
	combo_changed.emit(0)


func on_note_missed() -> void:
	misses += 1
	combo = 0
	combo_changed.emit(0)


func get_accuracy() -> float:
	var total: int = perfects + goods + oks + poors + misses
	if total == 0:
		return 100.0
	var weighted: float = (perfects * 1.0) + (goods * 0.7) + (oks * 0.4) + (poors * 0.1)
	return (weighted / total) * 100.0


func get_rank() -> String:
	if total_hit_notes + misses == 0:
		return "?"

	var acc: float = get_accuracy()
	if acc >= 95.0:
		return "S"
	if acc >= 90.0:
		return "A"
	if acc >= 80.0:
		return "B"
	if acc >= 60.0:
		return "C"
	return "D"


func reset() -> void:
	score = 0
	combo = 0
	max_combo = 0
	perfects = 0
	goods = 0
	oks = 0
	poors = 0
	misses = 0
	total_hit_notes = 0
	total_notes = 0
