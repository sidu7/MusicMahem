extends Control
## Rank screen — displays final results after a song (Phase 2 Task 6, Issue #67).
##
## Shows score, max combo, accuracy, judgment counts, and the S/A/B/C/D rank
## from the results dictionary handed in by gameplay (built from
## ScoringSystem.get_results()). The screen NEVER recomputes score, accuracy,
## or rank itself (task-06 pitfall: no duplicate score computation).
##
## The whole screen fades in over 0.5 s. The Back button emits
## back_requested(); in Phase 2 it only prints a placeholder message —
## navigation is wired in Phase 5 Task 6.


## Emitted when the player presses the Back button.
signal back_requested()


## Rank letter colors (task-06 spec): S gold, A green, B blue, C orange, D gray.
const RANK_COLORS: Dictionary = {
	"S": Color(1.0, 0.84, 0.0),
	"A": Color(0.30, 0.85, 0.35),
	"B": Color(0.30, 0.55, 0.95),
	"C": Color(1.0, 0.60, 0.20),
	"D": Color(0.60, 0.60, 0.60),
}
## Fade-in duration for the whole screen (0.5 s per task-06 spec).
const FADE_IN_S: float = 0.5


## Large rank letter (S/A/B/C/D).
@onready var rank_label: Label = $Panel/RankLabel
## Final score line.
@onready var score_label: Label = $Panel/ScoreLabel
## Max combo + perfect/good/miss counts.
@onready var stats_label: Label = $Panel/StatsLabel
## Accuracy percentage.
@onready var accuracy_label: Label = $Panel/AccuracyLabel
## Back button — emits back_requested() when pressed.
@onready var back_button: Button = $Panel/BackButton


func _ready() -> void:
	back_button.pressed.connect(_on_back_pressed)


## Populate every field from a ScoringSystem.get_results() dictionary.
## Values are READ from `results` only — nothing is recalculated here
## (task-06 pitfall). `is_new_high_score` is accepted for Phase 5
## (high-score comparison); when true a short note is appended to the
## score line.
func show_results(results: Dictionary, is_new_high_score: bool = false) -> void:
	var score: int = int(results.get("score", 0))
	var max_combo: int = int(results.get("max_combo", 0))
	var perfects: int = int(results.get("perfects", 0))
	var goods: int = int(results.get("goods", 0))
	var misses: int = int(results.get("misses", 0))
	var accuracy: float = float(results.get("accuracy", 0.0))
	var rank: String = str(results.get("rank", "D"))

	rank_label.text = rank
	rank_label.add_theme_color_override("font_color", RANK_COLORS.get(rank, RANK_COLORS["D"]))
	score_label.text = "Score: %d" % score
	if is_new_high_score:
		score_label.text += "  (NEW HIGH SCORE!)"
	stats_label.text = "Max Combo: %d\nPerfect: %d   Good: %d   Miss: %d" % [
		max_combo, perfects, goods, misses
	]
	accuracy_label.text = "Accuracy: %.1f%%" % (accuracy * 100.0)

	_fade_in()


## Fade the whole screen in over FADE_IN_S (0.5 s). When the node is not
## inside the SceneTree (e.g. detached headless tests) the tween cannot run,
## so snap straight to fully visible instead.
func _fade_in() -> void:
	if not is_inside_tree():
		modulate.a = 1.0
		return
	modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, FADE_IN_S)


## Back button handler: emit back_requested() and print the Phase 2
## placeholder message (no navigation exists yet; Phase 5 Task 6 connects it).
func _on_back_pressed() -> void:
	print("[RankScreen] Back requested (Phase 2: no navigation yet)")
	back_requested.emit()