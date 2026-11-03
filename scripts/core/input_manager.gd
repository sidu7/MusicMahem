extends Node
## Input Manager — AutoLoad singleton that detects LEFT/RIGHT key presses,
## emits typed signals, and delegates hit evaluation to the Gameplay controller.
##
## Hardcoded keybinds for Phase 1 (refined in Phase 5):
##   LEFT  → D  (KEY_D / 4194319)
##   RIGHT → K  (KEY_K / 4194321)


## Emitted when the LEFT key (D) is pressed down.
signal left_pressed()
## Emitted when the LEFT key (D) is released.
signal left_released()
## Emitted when the RIGHT key (K) is pressed down.
signal right_pressed()
## Emitted when the RIGHT key (K) is released.
signal right_released()


const LEFT_KEY: int = KEY_D
const RIGHT_KEY: int = KEY_K


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key: int = event.keycode
		var pressed: bool = event.pressed

		if key == LEFT_KEY:
			if pressed:
				_handle_left_hit()
				left_pressed.emit()
			else:
				left_released.emit()

		elif key == RIGHT_KEY:
			if pressed:
				_handle_right_hit()
				right_pressed.emit()
			else:
				right_released.emit()


## Route a LEFT key press: find nearest in-range note and call hit().
## Emits left_pressed() signal for external listeners.
func _handle_left_hit() -> void:
	var gameplay: Node2D = _get_gameplay()
	if gameplay != null:
		gameplay.evaluate_hit("left")


func _handle_right_hit() -> void:
	var gameplay: Node2D = _get_gameplay()
	if gameplay != null:
		gameplay.evaluate_hit("right")


func _get_gameplay() -> Node2D:
	var gameplay: Node2D = get_tree().get_root().find_node("Gameplay", true, false)
	if is_instance_valid(gameplay):
		return gameplay
	return null
