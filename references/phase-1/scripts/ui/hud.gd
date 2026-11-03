class_name HUDController extends CanvasLayer
"""Heads-up display ΓÇö shows score, combo counter, and judgment text."""


# ΓöÇΓöÇ References ΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇ

@onready var score_label: Label = $MarginContainer/VBoxContainer/ScoreLabel
@onready var combo_label: Label = $MarginContainer/VBoxContainer/ComboContainer/ComboLabel
@onready var combo_container: Control = $MarginContainer/VBoxContainer/ComboContainer
@onready var judgment_label: Label = $MarginContainer/VBoxContainer/JudgmentLabel

# ΓöÇΓöÇ State ΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇ

var _combo_display_timer: float = 0.0
const COMBO_DISPLAY_DURATION: float = 1.0


# ΓöÇΓöÇ Ready ΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇ

func _ready() -> void:
	reset()


# ΓöÇΓöÇ Public API ΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇ

func update_score(new_score: int) -> void:
	if is_instance_valid(score_label):
		score_label.text = "Score: %d" % new_score


func update_combo(new_combo: int) -> void:
	if is_instance_valid(combo_label):
		if new_combo > 0:
			combo_label.text = "%x Combo" % new_combo
			combo_container.visible = true
			_combo_display_timer = COMBO_DISPLAY_DURATION

			# Pulse animation
			_pulse_combo()
		else:
			combo_container.visible = false


func show_judgment(judgment: String) -> void:
	if not is_instance_valid(judgment_label):
		return

	judgment_label.text = judgment
	judgment_label.visible = true

	# Color by judgment quality
	match judgment:
		"Perfect":
			judgment_label.modulate = Color("#FFD700")  # Gold
		"Good":
			judgment_label.modulate = Color("#00E576")  # Green
		"Ok":
			judgment_label.modulate = Color("#FF9800")  # Orange
		"Poor":
			judgment_label.modulate = Color("#FF5722")  # Red
		"Miss":
			judgment_label.modulate = Color("#9E9E9E")  # Gray

	# Animate in
	var tween := create_tween()
	tween.tween_property(judgment_label, "scale", Vector2(1.2, 1.2), 0.05)
	tween.tween_property(judgment_label, "scale", Vector2(1.0, 1.0), 0.1)

	# Fade out after a brief display
	tween.tween_interval(0.4)
	tween.tween_property(judgment_label, "modulate:a", 0.0, 0.3)


func reset() -> void:
	if is_instance_valid(score_label):
		score_label.text = "Score: 0"

	if is_instance_valid(combo_label):
		combo_label.text = "0 Combo"

	if is_instance_valid(combo_container):
		combo_container.visible = false

	if is_instance_valid(judgment_label):
		judgment_label.text = ""
		judgment_label.visible = false


# ΓöÇΓöÇ Process ΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇ

func _process(delta: float) -> void:
	# Hide combo after its display duration
	if _combo_display_timer > 0:
		_combo_display_timer -= delta
		if _combo_display_timer <= 0:
			if is_instance_valid(combo_container):
				combo_container.visible = false

	# Hide judgment label after fade completes
	if is_instance_valid(judgment_label) and judgment_label.modulate.a < 0.5:
		judgment_label.visible = false


# ΓöÇΓöÇ Helpers ΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇ

func _pulse_combo() -> void:
	"""Brief scale pulse on the combo label for feedback."""
	if not is_instance_valid(combo_container):
		return
	var tween := create_tween()
	tween.tween_property(combo_container, "scale", Vector2(1.15, 1.15), 0.08)
	tween.tween_property(combo_container, "scale", Vector2(1.0, 1.0), 0.15)
