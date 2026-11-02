## HUD — Displays score, combo, and accuracy during gameplay.
## Placed in a CanvasLayer so it renders above gameplay.
class_name HUD extends CanvasLayer

@onready var score_label: Label = $VBoxContainer/ScoreLabel
@onready var combo_label: Label = $VBoxContainer/ComboLabel
@onready var accuracy_label: Label = $VBoxContainer/AccuracyLabel

var _scoring_system: Object


func _ready() -> void:
	update_score(0)
	update_combo(0)
	update_accuracy()


func set_scoring_system(system: Object) -> void:
	_scoring_system = system


func update_score(new_score: int) -> void:
	score_label.text = "%06d" % new_score
	# Brief flash on score increase
	var tween := create_tween()
	tween.tween_property(score_label, "modulate:a", 0.5, 0.03)
	tween.tween_property(score_label, "modulate:a", 1.0, 0.07)


func update_combo(new_combo: int) -> void:
	if new_combo > 0:
		combo_label.text = "%d COMBO" % new_combo
		combo_label.visible = true
		# Pulse animation on combo change
		var tween := create_tween()
		tween.tween_property(combo_label, "scale", Vector2(1.3, 1.3), 0.05)
		tween.tween_property(combo_label, "scale", Vector2(1.0, 1.0), 0.1)
	else:
		combo_label.visible = false


func update_accuracy() -> void:
	if _scoring_system != null and _scoring_system.has_method("get_accuracy"):
		var acc: float = _scoring_system.call("get_accuracy")
		accuracy_label.text = "%.1f%%" % acc


func _on_judgment_issued(judgment: String, points: int, combo: int) -> void:
	"""Update accuracy display when a judgment is issued."""
	if _scoring_system != null:
		update_accuracy()
