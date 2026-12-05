extends Node2D
## Renders a classic Taiko drum: circular body with left (red/don) and
## right (blue/ka) halves, a rim, and a center knot.
##
## Exports let you tune size and colors from the inspector or builder.
##
## Hit feedback (Phase 2 Task 3, Issue #64): call flash(side) when a note of
## that side is hit. The matching half flashes toward white (decaying over
## FLASH_DECAY_S seconds), the whole drum node runs a short scale pulse
## (1.0 -> PULSE_SCALE -> 1.0 via a Tween), and drum_hit(side) is emitted.
## Misses must NOT call flash(). Phase 6 Task 1 reuses this for the cat face.

## Drum radius in pixels.
@export var drum_radius: float = 100.0
## Rim thickness in pixels.
@export var rim_thickness: float = 8.0
## Left half color (Don / red).
@export var left_color: Color = Color(0.90, 0.20, 0.20, 1.0)
## Right half color (Ka / blue).
@export var right_color: Color = Color(0.20, 0.40, 0.90, 1.0)
## Rim color.
@export var rim_color: Color = Color(0.85, 0.75, 0.5, 1.0)
## Center knot color.
@export var knot_color: Color = Color(0.9, 0.8, 0.4, 1.0)
## Center knot radius as fraction of drum_radius.
@export var knot_radius_ratio: float = 0.08

## Seconds for a hit flash to decay back to idle (Phase 2 Task 3).
const FLASH_DECAY_S: float = 0.15
## Peak scale of the whole-node pulse while flashing (1.0 = no pulse).
const PULSE_SCALE: float = 1.06
## Whole-node pulse timing (seconds): fast attack, slower release. The two
## sum to FLASH_DECAY_S so the pulse settles as the color flash fades.
const PULSE_ATTACK_S: float = 0.05
const PULSE_RELEASE_S: float = 0.10

## Emitted when a side is hit and the drum flashes. Phase 6 Task 1 reuses
## flash(side)/drum_hit for the cat ears/face, so keep this API shape.
signal drum_hit(side: String)

## Current flash intensity per side: 1.0 = just hit, 0.0 = idle.
var _left_flash: float = 0.0
var _right_flash: float = 0.0
## Active whole-node scale-pulse tween. Killed and replaced on each new hit
## so rapid hits restart the pulse without stacking tweens. Null when idle.
var _pulse_tween: Tween = null


func _process(delta: float) -> void:
	# Decay the per-side flash values over FLASH_DECAY_S. Only redraw while
	# something is animating so an idle drum costs nothing.
	if _left_flash <= 0.0 and _right_flash <= 0.0:
		return
	_left_flash = maxf(0.0, _left_flash - delta / FLASH_DECAY_S)
	_right_flash = maxf(0.0, _right_flash - delta / FLASH_DECAY_S)
	queue_redraw()


## Trigger the hit animation for the given side ("left" or "right").
## Call ONLY on a successful hit — never on a miss. Rapid hits reset the flash
## to 1.0 and kill/restart the pulse tween, so hits never stack animations.
func flash(side: String) -> void:
	if side == "left":
		_left_flash = 1.0
	else:
		_right_flash = 1.0

	# Whole-node scale pulse: 1.0 -> PULSE_SCALE (attack) -> 1.0 (release).
	# Kill the previous tween first so rapid hits restart without stacking.
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	scale = Vector2.ONE
	_pulse_tween = create_tween()
	_pulse_tween.tween_property(self, "scale", Vector2(PULSE_SCALE, PULSE_SCALE), PULSE_ATTACK_S)
	_pulse_tween.tween_property(self, "scale", Vector2.ONE, PULSE_RELEASE_S)
	_pulse_tween.finished.connect(_on_pulse_finished)

	drum_hit.emit(side)
	queue_redraw()


## Clear the tween reference when the pulse finishes so a later flash() does
## not try to kill an already-completed tween.
func _on_pulse_finished() -> void:
	_pulse_tween = null


func _draw() -> void:
	var center: Vector2 = Vector2(0.0, 0.0)

	# --- Drum body (full circle) ---
	_draw_circle(center, drum_radius, Color.WHITE)

	# --- Left half (Don / red): flash toward white on hit ---
	var left_color_now: Color = left_color.lerp(Color.WHITE, _left_flash)
	_draw_half_circle(center, drum_radius, left_color_now, true)

	# --- Right half (Ka / blue): flash toward white on hit ---
	var right_color_now: Color = right_color.lerp(Color.WHITE, _right_flash)
	_draw_half_circle(center, drum_radius, right_color_now, false)

	# --- Rim ---
	_draw_circle(center, drum_radius, rim_color, false, rim_thickness)

	# --- Center knot ---
	var knot_radius: float = drum_radius * knot_radius_ratio
	_draw_circle(center, knot_radius, knot_color)


## Draw a filled or stroked circle.
func _draw_circle(center: Vector2, radius: float, color: Color, fill: bool = true, thickness: float = 0.0) -> void:
	if fill:
		draw_circle(center, radius, color)
	else:
		draw_arc(center, radius, 0, TAU, 64, color, thickness)


## Draw a half-circle (left or right).
func _draw_half_circle(center: Vector2, radius: float, color: Color, left: bool) -> void:
	if left:
		draw_arc(center, radius, PI * 0.5, PI * 1.5, 32, color, 0, true)
	else:
		draw_arc(center, radius, -PI * 0.5, PI * 0.5, 32, color, 0, true)
