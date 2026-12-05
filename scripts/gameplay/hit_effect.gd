extends Node2D
## Expanding-ring hit effect (Phase 2 Task 4, Issue #65).
##
## A short ring spawned at the hit zone on every successful hit: the radius
## expands from start_radius to end_radius while the ring fades from opaque
## to transparent over `duration` seconds, then the node frees itself
## (queue_free) so effects never accumulate.
##
## Contract colors: LEFT = red Color(0.90, 0.20, 0.20),
##                  RIGHT = blue Color(0.20, 0.40, 0.90).
## Contract position: GameConstants.HIT_ZONE_POSITION (280, 360) — the ring
## always appears at the hit zone, never at the note's current position.

const _GameConstants = preload("res://scripts/core/game_constants.gd")

## Ring geometry / timing (overridable per-instance via the inspector).
@export var start_radius: float = 8.0
@export var end_radius: float = 60.0
@export var duration: float = 0.4

## Ring stroke width in pixels and draw resolution (not contract values).
const RING_WIDTH: float = 4.0
const RING_POINTS: int = 64

## Contract side colors (same values as note_base.gd / drum_visual.gd).
const LEFT_COLOR: Color = Color(0.90, 0.20, 0.20)
const RIGHT_COLOR: Color = Color(0.20, 0.40, 0.90)

var _side: String = "left"
var _color: Color = LEFT_COLOR
var _radius: float = 8.0


## Configure the effect for a hit on `side` ("left" or "right").
## Call before add_child() so the first drawn frame already has the contract
## color; setup() also pins the position to the contract hit zone.
func setup(side: String) -> void:
	_side = side
	_color = LEFT_COLOR if side == "left" else RIGHT_COLOR
	position = _GameConstants.HIT_ZONE_POSITION
	if is_inside_tree():
		queue_redraw()


func _ready() -> void:
	_radius = start_radius
	queue_redraw()
	# Expand the radius and fade the ring in parallel over `duration`, then
	# free this node so effects never accumulate. The tween is bound to this
	# node, so freeing the node also kills the tween.
	var tween := create_tween()
	tween.tween_method(_set_radius, start_radius, end_radius, duration)
	tween.parallel().tween_property(self, "modulate:a", 0.0, duration)
	tween.finished.connect(queue_free)


func _set_radius(value: float) -> void:
	_radius = value
	queue_redraw()


func _draw() -> void:
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, RING_POINTS, _color, RING_WIDTH)