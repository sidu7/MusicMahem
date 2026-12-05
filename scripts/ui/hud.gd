extends CanvasLayer
## HUD — displays score and combo count during gameplay.
## Reads values from the ScoringSystem AutoLoad singleton.
##
## Combo animations (Phase 2 Task 5, Issue #66):
##   - Every combo increase pulses the label (scale 1.0 -> 1.15 -> 1.0, 0.2 s).
##   - Milestones (10/25/50/100) flash the label gold for 0.2 s, once per song.
##   - The first milestone (10) also gets a short horizontal shake.
##   - A miss hides the label, cancels in-flight animations, never pulses.


## Combo values that flash the label (once each per song).
const MILESTONES: Array[int] = [10, 25, 50, 100]
## Peak scale of the combo pulse.
const COMBO_PULSE_SCALE: float = 1.15
## Duration of each pulse leg (rise + fall = 0.2 s total).
const COMBO_PULSE_LEG_S: float = 0.1
## Duration the milestone gold flash is held before restoring.
const MILESTONE_FLASH_S: float = 0.2
## Gold flash color for milestone combos.
const MILESTONE_COLOR: Color = Color(1.0, 0.84, 0.0)
## Resting color of the combo label.
const COMBO_LABEL_COLOR: Color = Color(1.0, 1.0, 1.0)
## Horizontal amplitude of the first-milestone shake, in pixels.
const SHAKE_AMPLITUDE: float = 6.0
## Duration of one shake oscillation leg.
const SHAKE_LEG_S: float = 0.05


## Label showing the current score.
@onready var score_label: Label = $ScoreLabel
## Label showing the current combo count.
@onready var combo_label: Label = $ComboLabel

## Last milestone flashed this song (0 = none). Reset only on song start,
## never on a miss (task-05 pitfall).
var _last_milestone: int = 0
## Active combo pulse tween; interrupted (killed) by the next hit so pulses
## never stack (same pattern as drum_visual.gd).
var _combo_tween: Tween = null
## Active milestone flash tween.
var _flash_tween: Tween = null
## Active first-milestone shake tween.
var _shake_tween: Tween = null
## Combo label resting position, captured in _ready().
var _combo_base_position: Vector2 = Vector2.ZERO


func _ready() -> void:
	# Connect to ScoringSystem signals.
	ScoringSystem.score_changed.connect(_on_scoring_score_changed)
	ScoringSystem.combo_changed.connect(_on_scoring_combo_changed)
	
	# Set initial display.
	score_label.text = "0"
	combo_label.text = ""
	combo_label.visible = false
	_combo_base_position = combo_label.position


## Update score display.
func _on_scoring_score_changed(new_score: int) -> void:
	score_label.text = "%d" % new_score
	# score_changed(0) is emitted only by ScoringSystem.reset() at song start
	# (miss() never emits score_changed), so this is the song-start hook that
	# re-arms the milestone dedupe for the new song.
	if new_score == 0:
		_last_milestone = 0
		_cancel_combo_animations()


## Update combo display and drive the pulse / milestone animations.
func _on_scoring_combo_changed(new_combo: int) -> void:
	if new_combo <= 0:
		# Miss: hide the label, cancel in-flight animations, never pulse.
		combo_label.visible = false
		_cancel_combo_animations()
		return
	combo_label.text = "%dx" % new_combo
	combo_label.visible = true
	_pulse_combo()
	if new_combo in MILESTONES and new_combo != _last_milestone:
		_last_milestone = new_combo
		_flash_milestone()
		if new_combo == MILESTONES[0]:
			_shake_combo()


## Pulse the combo label scale 1.0 -> 1.15 -> 1.0 over 0.2 s. A new hit
## kills the previous tween and restarts, so rapid hits never stack.
func _pulse_combo() -> void:
	if _combo_tween != null and _combo_tween.is_valid():
		_combo_tween.kill()
	combo_label.scale = Vector2.ONE
	_combo_tween = create_tween()
	_combo_tween.tween_property(combo_label, "scale", Vector2.ONE * COMBO_PULSE_SCALE, COMBO_PULSE_LEG_S)
	_combo_tween.tween_property(combo_label, "scale", Vector2.ONE, COMBO_PULSE_LEG_S)
	_combo_tween.finished.connect(_on_combo_pulse_finished)


## Clear the pulse reference once the tween completes naturally, so a later
## kill attempt never touches an already-completed tween.
func _on_combo_pulse_finished() -> void:
	_combo_tween = null


## Flash the combo label gold for MILESTONE_FLASH_S, then restore white.
func _flash_milestone() -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	combo_label.modulate = MILESTONE_COLOR
	_flash_tween = create_tween()
	_flash_tween.tween_interval(MILESTONE_FLASH_S)
	_flash_tween.tween_callback(_restore_combo_color)
	_flash_tween.finished.connect(_on_milestone_flash_finished)


## Restore the combo label to its resting color.
func _restore_combo_color() -> void:
	combo_label.modulate = COMBO_LABEL_COLOR


func _on_milestone_flash_finished() -> void:
	_flash_tween = null


## Short horizontal shake, fired when the combo first reaches 10.
func _shake_combo() -> void:
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	combo_label.position = _combo_base_position
	var amp: float = SHAKE_AMPLITUDE
	_shake_tween = create_tween()
	_shake_tween.tween_property(combo_label, "position:x", _combo_base_position.x + amp, SHAKE_LEG_S)
	_shake_tween.tween_property(combo_label, "position:x", _combo_base_position.x - amp, SHAKE_LEG_S)
	_shake_tween.tween_property(combo_label, "position:x", _combo_base_position.x + amp * 0.5, SHAKE_LEG_S)
	_shake_tween.tween_property(combo_label, "position:x", _combo_base_position.x - amp * 0.5, SHAKE_LEG_S)
	_shake_tween.tween_property(combo_label, "position:x", _combo_base_position.x, SHAKE_LEG_S)
	_shake_tween.finished.connect(_on_combo_shake_finished)


func _on_combo_shake_finished() -> void:
	_shake_tween = null


## Cancel in-flight combo animations and restore the label's resting state.
## Does NOT touch _last_milestone — only song start re-arms the dedupe.
func _cancel_combo_animations() -> void:
	if _combo_tween != null and _combo_tween.is_valid():
		_combo_tween.kill()
	_combo_tween = null
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = null
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	_shake_tween = null
	combo_label.scale = Vector2.ONE
	combo_label.modulate = COMBO_LABEL_COLOR
	combo_label.position = _combo_base_position


## Set HUD visibility based on game state.
func set_visibility_for_state(game_state: int) -> void:
	## 0 = PLAYING, 1 = PAUSED, 2 = FINISHED
	visible = (game_state != 2)