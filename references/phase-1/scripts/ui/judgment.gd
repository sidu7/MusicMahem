class_name JudgmentDisplay extends Control
"""Dedicated judgment display for showing hit feedback.
This is a lightweight companion to the HUD controller for
more elaborate judgment animations in future phases."""


# ΓöÇΓöÇ References ΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇ

@onready var label: Label = $JudgmentText
@onready var bar: ProgressBar = $JudgmentBar

# ΓöÇΓöÇ Judgment colors ΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇ

enum JudgmentQuality {
	PERFECT,   # 0
	GOOD,      # 1
	OK,        # 2
	POOR,      # 3
	MISS,      # 4
}

const JUDGMENT_COLORS: Dictionary = {
	JudgmentQuality.PERFECT: Color("#FFD700"),
	JudgmentQuality.GOOD: Color("#00E576"),
	JudgmentQuality.OK: Color("#FF9800"),
	JudgmentQuality.POOR: Color("#FF5722"),
	JudgmentQuality.MISS: Color("#9E9E9E"),
}

const JUDGMENT_LABELS: Dictionary = {
	JudgmentQuality.PERFECT: "Perfect",
	JudgmentQuality.GOOD: "Good",
	JudgmentQuality.OK: "Ok",
	JudgmentQuality.POOR: "Poor",
	JudgmentQuality.MISS: "Miss",
}

const TIMING_SCORE: Dictionary = {
	JudgmentQuality.PERFECT: 1.0,
	JudgmentQuality.GOOD: 0.7,
	JudgmentQuality.OK: 0.4,
	JudgmentQuality.POOR: 0.1,
	JudgmentQuality.MISS: 0.0,
}


# ΓöÇΓöÇ Ready ΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇ

func _ready() -> void:
	hide()


# ΓöÇΓöÇ Public API ΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇ

func show_judgment(judgment: String) -> void:
	"""Display a judgment with its associated color and timing bar."""
	var quality: JudgmentQuality = _judgment_to_quality(judgment)

	label.text = JUDGMENT_LABELS.get(quality, judgment)
	label.modulate = JUDGMENT_COLORS.get(quality, Color.WHITE)
	bar.value = TIMING_SCORE.get(quality, 0.0)

	visible = true

	# Animate in
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.1, 1.1), 0.05)
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.1)

	# Auto-hide after a short duration
	tween.tween_interval(0.6)
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_callback(hide)


# ΓöÇΓöÇ Helpers ΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇ

func _judgment_to_quality(text: String) -> JudgmentQuality:
	match text:
		"Perfect": return JudgmentQuality.PERFECT
		"Good": return JudgmentQuality.GOOD
		"Ok": return JudgmentQuality.OK
		"Poor": return JudgmentQuality.POOR
		"Miss": return JudgmentQuality.MISS
	return JudgmentQuality.MISS
