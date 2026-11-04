extends CanvasLayer
## HUD — displays score and combo count during gameplay.
## Reads values from the ScoringSystem AutoLoad singleton.



## Label showing the current score.
@onready var score_label: Label = $ScoreLabel
## Label showing the current combo count.
@onready var combo_label: Label = $ComboLabel



func _ready() -> void:
	# Connect to ScoringSystem signals.
	ScoringSystem.score_changed.connect(_on_scoring_score_changed)
	ScoringSystem.combo_changed.connect(_on_scoring_combo_changed)
	
	# Set initial display.
	score_label.text = "0"
	combo_label.text = ""
	combo_label.visible = false


## Update score display.
func _on_scoring_score_changed(new_score: int) -> void:
	score_label.text = "%d" % new_score


## Update combo display.
func _on_scoring_combo_changed(new_combo: int) -> void:
	if new_combo > 0:
		combo_label.text = "%dx" % new_combo
		combo_label.visible = true
	else:
		combo_label.visible = false


## Set HUD visibility based on game state.
func set_visibility_for_state(game_state: int) -> void:
	## 0 = PLAYING, 1 = PAUSED, 2 = FINISHED
	visible = (game_state != 2)
