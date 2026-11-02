## ScoringSystem — Tracks score, combo, accuracy, and rank.
## Emits signals on score changes so the HUD can update.
class_name ScoringSystem extends RefCounted

signal score_changed(new_score: int)
signal combo_changed(new_combo: int)
signal max_combo_changed(new_max_combo: int)
signal judgment_issued(judgment: String, points: int, combo: int)

var score: int = 0
var combo: int = 0
var max_combo: int = 0

# Hit counters
var perfects: int = 0
var goods: int = 0
var oks: int = 0
var poors: int = 0
var misses: int = 0

# Total notes hit (for accuracy calculation)
var total_notes: int = 0
var hit_notes: int = 0


# ── Judgment points ─────────────────────────────────────

const JUDGMENTS: Dictionary = {
	"Perfect": { "points": 300, "perfects_inc": true },
	"Good":    { "points": 100, "goods_inc": true },
	"Ok":      { "points": 50,  "oks_inc": true },
	"Poor":    { "points": 0,   "poors_inc": true, "reset_combo": true },
	"Miss":    { "points": 0,   "misses_inc": true, "reset_combo": true },
}


func process_judgment(judgment_str: String) -> void:
	"""Process a judgment and update score/combo."""
	if judgment_str == "":
		return

	total_notes += 1

	var data = JUDGMENTS.get(judgment_str, { "points": 0 })
	var points: int = data.get("points", 0)

	# Update counters
	if data.get("perfects_inc", false):
		perfects += 1
	elif data.get("goods_inc", false):
		goods += 1
	elif data.get("oks_inc", false):
		oks += 1
	elif data.get("poors_inc", false):
		poors += 1
	elif data.get("misses_inc", false):
		misses += 1

	# Reset combo on Poor or Miss
	if data.get("reset_combo", false):
		combo = 0
	else:
		combo += 1
		hit_notes += 1

	# Update score
	score += points
	if score < 0:
		score = 0

	# Track max combo
	if combo > max_combo:
		max_combo = combo

	# Emit signals
	score_changed.emit(score)
	combo_changed.emit(combo)
	if combo == max_combo:
		max_combo_changed.emit(max_combo)
	judgment_issued.emit(judgment_str, points, combo)


# ── Query helpers ────────────────────────────────────────

func get_accuracy() -> float:
	"""Calculate accuracy as a percentage (0.0–100.0)."""
	if total_notes == 0:
		return 100.0

	var max_possible: float = total_notes * 300.0  # Perfect = 300 pts
	if max_possible == 0.0:
		return 100.0

	return (float(score) / max_possible) * 100.0


func get_rank() -> String:
	"""Determine rank based on accuracy."""
	var acc: float = get_accuracy()
	if acc >= 95.0:
		return "S"
	elif acc >= 85.0:
		return "A"
	elif acc >= 70.0:
		return "B"
	elif acc >= 50.0:
		return "C"
	else:
		return "D"


func reset() -> void:
	"""Reset all scoring data for a new song."""
	score = 0
	combo = 0
	max_combo = 0
	perfects = 0
	goods = 0
	oks = 0
	poors = 0
	misses = 0
	total_notes = 0
	hit_notes = 0



