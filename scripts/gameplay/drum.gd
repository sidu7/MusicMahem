## Drum — The central drum visual with LEFT (red) and RIGHT (blue) halves.
## Provides hit feedback animations.
class_name Drum extends Node2D

signal left_hit
signal right_hit

# Hit zone position (set at ready)
var hit_zone_x: float = 0.0

# Animation state
var left_flash: float = 0.0
var right_flash: float = 0.0

func _ready() -> void:
	hit_zone_x = position.x


func _process(delta: float) -> void:
	# Decay flash animations
	if left_flash > 0:
		left_flash = maxf(0, left_flash - delta * 5)
	if right_flash > 0:
		right_flash = maxf(0, right_flash - delta * 5)


func hit_left() -> void:
	left_flash = 1.0
	left_hit.emit()
	queue_redraw()


func hit_right() -> void:
	right_flash = 1.0
	right_hit.emit()
	queue_redraw()


func _draw() -> void:
	"""Draw the drum with LEFT/RIGHT halves and flash effects."""
	var radius: float = 60.0
	var center: Vector2 = position

	# Left half (red)
	var left_color := Color("#FF3B3B")
	if left_flash > 0:
		left_color = left_color.lerp(Color.WHITE, left_flash * 0.5)
	draw_circle_half(
		Vector2(center.x - radius * 0.5, center.y),
		radius, Color.BLACK, left_color, 180, 0
	)

	# Right half (blue)
	var right_color := Color("#3B8BFF")
	if right_flash > 0:
		right_color = right_color.lerp(Color.WHITE, right_flash * 0.5)
	draw_circle_half(
		Vector2(center.x + radius * 0.5, center.y),
		radius, Color.BLACK, right_color, 0, 180
	)

	# Center line
	draw_line(
		Vector2(center.x, center.y - radius),
		Vector2(center.x, center.y + radius),
		Color.WHITE, 2.0
	)

	# Outer circle outline
	draw_circle(center, radius, Color.BLACK, false, 2.0)


# ── Helper: Draw a semi-circle ──────────────────────────

func draw_circle_half(
	center: Vector2,
	radius: float,
	outline: Color,
	fill: Color,
	angle_from: float,
	angle_to: float
) -> void:
	"""Draw a filled arc from angle_from to angle_to (degrees)."""
	var steps: int = 32
	var points: PackedVector2Array = PackedVector2Array()
	points.append(center)

	for i in range(steps + 1):
		var angle: float = deg_to_rad(angle_from + (angle_to - angle_from) * float(i) / float(steps))
		var point: Vector2 = center + Vector2(cos(angle), sin(angle)) * radius
		points.append(point)

	if fill.a > 0:
		draw_colored_polygon(fill, points)

	if outline.a > 0 and (angle_to - angle_from) > 10:
		draw_arc(center, radius, deg_to_rad(angle_from), deg_to_rad(angle_to), steps, outline, 2.0, true)
