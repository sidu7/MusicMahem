extends Node2D
## Note Base Class — reusable for all rhythm notes.
## Notes scroll from right to left and are evaluated at the hit zone.


## Emitted when the note is successfully hit.
signal hit_emitted()
## Emitted when the note passes the hit zone without being hit.
signal miss_emitted()


## Speed in pixels/second.
@export var note_speed: float = 400.0
## X position of the hit zone in world space.
@export var hit_zone_position: float = 300.0
## Hit window range in pixels from the hit zone center.
@export var hit_window_range: float = 80.0
## Which side this note belongs to ("left" or "right").
@export var side: String = "left"

## Whether this note has been hit (final state).
var is_hit: bool = false
## Whether this note has been missed (final state).
var is_missed: bool = false

## Internal: whether miss evaluation has already occurred.
var _miss_evaluated: bool = false
## Internal: the CollisionShape2D for hit detection.
@onready var _collision: CollisionShape2D = _find_collision()


func _ready() -> void:
	# Start off-screen to the right.
	position.x = hit_zone_position + hit_window_range + 200.0
	position.y = get_viewport_rect().size.y / 2.0

	# Ensure a collision shape exists.
	if _collision == null:
		_create_default_collision()


func _process(delta: float) -> void:
	# Move leftward.
	position.x -= note_speed * delta

	# Auto-miss when past the hit zone.
	if not _miss_evaluated and position.x < hit_zone_position - hit_window_range:
		_miss_evaluated = true
		_miss()


## Register a hit on this note.
## @param side — expected side ("left" or "right"), used for validation.
func hit(side: String = "") -> void:
	if is_hit or is_missed:
		return

	if side != "" and side != self.side:
		return

	is_hit = true
	_miss_evaluated = true
	hit_emitted.emit()
	queue_free()


## Register a miss on this note.
func miss() -> void:
	if is_hit or is_missed:
		return

	is_missed = true
	_miss_evaluated = true
	_miss()


## Internal: handle miss emission and cleanup.
func _miss() -> void:
	miss_emitted.emit()
	queue_free()


## Find an existing CollisionShape2D child.
func _find_collision() -> CollisionShape2D:
	for child in get_children():
		if child is CollisionShape2D:
			return child as CollisionShape2D
	return null


## Create a default 40×40 collision shape.
func _create_default_collision() -> void:
	var root: Node2D = self
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(40.0, 40.0)
	var coll: CollisionShape2D = CollisionShape2D.new()
	coll.shape = shape
	coll.owner = root
	add_child(coll)
	_collision = coll
