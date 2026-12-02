extends Node2D
## Renders a classic Taiko drum: circular body with left (red/don) and
## right (blue/ka) halves, a rim, and a center knot.
##
## Exports let you tune size and colors from the inspector or builder.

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


func _draw() -> void:
	var center: Vector2 = Vector2(0.0, 0.0)
	var rim_inner: float = drum_radius - rim_thickness

	# --- Drum body (full circle) ---
	_draw_circle(center, drum_radius, Color.WHITE)

	# --- Left half (Don / red) ---
	_draw_half_circle(center, drum_radius, left_color, true)

	# --- Right half (Ka / blue) ---
	_draw_half_circle(center, drum_radius, right_color, false)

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
