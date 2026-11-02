## Judgment — Shows large judgment text centered on screen.
## Displays "Perfect!", "Good!", "Miss!" with animations and colors.
class_name Judgment extends CanvasLayer

@onready var judgment_text: Label = $CenterContainer/VBoxContainer/JudgmentText
@onready var judgment_subtext: Label = $CenterContainer/VBoxContainer/JudgmentSubtext

var _is_animating: bool = false
var _queued_judgment: String = ""

var _judgment_colors: Dictionary = {
	"Perfect": Color("#FFD700"),  # Gold
	"Good": Color("#90EE90"),     # Light green
	"Ok": Color("#87CEEB"),       # Light blue
	"Poor": Color("#FFA07A"),     # Light salmon
	"Miss": Color("#FF6B6B"),     # Red
}

var _judgment_labels: Dictionary = {
	"Perfect": "Perfect!",
	"Good": "Good!",
	"Ok": "Ok!",
	"Poor": "Poor...",
	"Miss": "Miss!",
}


func _ready() -> void:
	judgment_text.visible = false
	judgment_subtext.visible = false


func show_judgment(text: String, points: int = 0) -> void:
	"""Display a judgment with animation. Queues if already animating."""
	if _is_animating:
		_queued_judgment = text
		return

	_is_animating = true
	judgment_text.visible = true

	# Set text
	var label = _judgment_labels.get(text, text)
	judgment_text.text = label
	judgment_text.modulate = _judgment_colors.get(text, Color.WHITE)

	# Set subtext (points earned)
	if points > 0:
		judgment_subtext.text = "+%d" % points
		judgment_subtext.visible = true
	else:
		judgment_subtext.visible = false

	# Animate in
	judgment_text.scale = Vector2(0.5, 0.5)
	judgment_text.modulate = Color(_judgment_colors.get(text, Color.WHITE).r,
		_judgment_colors.get(text, Color.WHITE).g,
		_judgment_colors.get(text, Color.WHITE).b, 0.0)

	var tween := create_tween()
	tween.tween_property(judgment_text, "scale", Vector2(1.2, 1.2), 0.05)
	tween.tween_property(judgment_text, "modulate:a", 1.0, 0.05)
	tween.tween_property(judgment_text, "scale", Vector2(1.0, 1.0), 0.1)

	await tween.finished

	# Hold then fade out
	var delay: float = 0.15 if text == "Miss" else 0.3
	await get_tree().create_timer(delay).timeout
	await fade_out()


func fade_out() -> void:
	var tween := create_tween()
	tween.tween_property(judgment_text, "modulate:a", 0.0, 0.15)
	await tween.finished

	judgment_text.visible = false
	_is_animating = false

	# Process queued judgment
	if _queued_judgment != "":
		var q = _queued_judgment
		_queued_judgment = ""
		show_judgment(q)
