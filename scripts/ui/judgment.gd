extends CanvasLayer
## Judgment Display — shows "Perfect!", "Good!", "Miss!" text on hit/miss.
## Text appears centered above the hit zone and fades out over ~0.5 seconds.



## The judgment label.
@onready var judgment_label: Label = $JudgmentLabel

## Tween for fade animation.
var _tween: Tween

## Whether a judgment is currently being displayed.
var _is_active: bool = false


func _ready() -> void:
	# Connect to ScoringSystem.judgment_emitted signal (not methods).
	ScoringSystem.judgment_emitted.connect(_on_judgment_emitted)
	
	# Configure label.
	judgment_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	judgment_label.offset_left = -120.0
	judgment_label.offset_right = 120.0
	judgment_label.offset_top = -30.0
	judgment_label.offset_bottom = 10.0
	judgment_label.add_theme_font_size_override("font_size", 36)
	judgment_label.visible = false


## Show a judgment message with the given text and color.
func _show_judgment(message: String, color: Color) -> void:
	# Kill any active fade tween.
	if _tween and _tween.is_running():
		_tween.kill()
	
	judgment_label.text = message
	judgment_label.add_theme_color_override("font_color", color)
	judgment_label.visible = true
	_is_active = true
	
	# Fade out after a short display.
	_tween = create_tween()
	_tween.tween_property(judgment_label, "modulate:a", 0.0, 0.5)
	_tween.tween_callback(_on_fade_complete)


## Handle the fade-out callback.
func _on_fade_complete() -> void:
	judgment_label.visible = false
	_is_active = false


## Called when a perfect hit is scored.
func _on_perfect_hit() -> void:
	_show_judgment("Perfect!", Color(1.0, 1.0, 0.0, 1.0))


## Called when a good hit is scored.
func _on_good_hit() -> void:
	_show_judgment("Good!", Color(0.2, 0.8, 1.0, 1.0))


## Called when a miss is scored.
func _on_miss() -> void:
	_show_judgment("Miss", Color(0.6, 0.6, 0.6, 1.0))


## Direct handler from judgment_emitted signal.
func _on_judgment_emitted(kind: String) -> void:
	if kind == "perfect":
		_on_perfect_hit()
	elif kind == "good":
		_on_good_hit()
	else:
		_on_miss()
