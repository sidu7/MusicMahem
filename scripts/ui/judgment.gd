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
	# Connect to ScoringSystem signals.
	ScoringSystem.perfect_hit.connect(_on_perfect_hit)
	ScoringSystem.good_hit.connect(_on_good_hit)
	ScoringSystem.miss.connect(_on_miss)
	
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
	# Kill any active fade animation.
	if _tween and _tween.is_running():
		_tween.kill()
	
	# Only one judgment visible at a time — reset first.
	judgment_label.visible = true
	judgment_label.modulate = Color(1.0, 1.0, 1.0, 1.0)
	judgment_label.text = message
	_is_active = true
	
	# Animate: hold briefly then fade out.
	_tween = create_tween()
	_tween.tween_property(judgment_label, "modulate", Color(1.0, 1.0, 1.0, 0.0), 0.5).set_delay(0.2)
	_tween.tween_callback(_on_fade_complete)


func _on_fade_complete() -> void:
	judgment_label.visible = false
	_is_active = false


# --- Signal handlers ---

func _on_perfect_hit() -> void:
	_show_judgment("Perfect!", Color(0.2, 0.9, 0.2))


func _on_good_hit() -> void:
	_show_judgment("Good!", Color(1.0, 1.0, 0.2))


func _on_miss() -> void:
	_show_judgment("Miss!", Color(0.9, 0.2, 0.2))
