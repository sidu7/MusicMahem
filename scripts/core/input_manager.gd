extends Node
## Input Manager — AutoLoad singleton that detects LEFT/RIGHT key presses,
## emits typed signals, and delegates hit evaluation to the Gameplay controller.
##
## Uses InputMap actions: `left_action` and `right_action`.
## Registered as AutoLoad in project.godot.


## Emitted when the LEFT action is pressed down.
signal left_pressed()
## Emitted when the LEFT action is released.
signal left_released()
## Emitted when the RIGHT action is pressed down.
signal right_pressed()
## Emitted when the RIGHT action is released.
signal right_released()

const GameplayScript: Script = preload("res://scripts/gameplay/gameplay.gd")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var pressed: bool = event.pressed

		if InputMap.has_action("left_action"):
			if event.is_action_pressed("left_action"):
				_handle_left_hit()
				left_pressed.emit()
			elif event.is_action_released("left_action"):
				left_released.emit()

		if InputMap.has_action("right_action"):
			if event.is_action_pressed("right_action"):
				_handle_right_hit()
				right_pressed.emit()
			elif event.is_action_released("right_action"):
				right_released.emit()


## Route a LEFT key press: find nearest in-range note and call hit().
## Emits left_pressed() signal for external listeners.
func _handle_left_hit() -> void:
	var gameplay: GameplayScript = _get_gameplay()
	if gameplay != null:
		gameplay.evaluate_hit("left")


func _handle_right_hit() -> void:
	var gameplay: GameplayScript = _get_gameplay()
	if gameplay != null:
		gameplay.evaluate_hit("right")


func _get_gameplay() -> GameplayScript:
	var gameplay_node: Node2D = get_tree().get_root().find_child("Gameplay", true, false)
	if is_instance_valid(gameplay_node) and gameplay_node is GameplayScript:
		return gameplay_node as GameplayScript
	return null
