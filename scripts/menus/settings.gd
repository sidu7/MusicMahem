## Settings — Keybinds, scroll speed, and volume settings.
class_name Settings extends Control

@onready var left_key_button: Button = $VBoxContainer/ControlsSection/LeftKeyContainer/LeftKeyButton
@onready var right_key_button: Button = $VBoxContainer/ControlsSection/RightKeyContainer/RightKeyButton
@onready var scroll_speed_slider: HSlider = $VBoxContainer/GameplaySection/ScrollSpeedSlider
@onready var master_volume_slider: HSlider = $VBoxContainer/AudioSection/MasterVolumeSlider
@onready var music_volume_slider: HSlider = $VBoxContainer/AudioSection/MusicVolumeSlider
@onready var back_button: Button = $VBoxContainer/BackButton


func _ready() -> void:
	left_key_button.text = "D / Left Arrow"
	right_key_button.text = "K / Right Arrow"
	scroll_speed_slider.value = 200.0
	master_volume_slider.value = 0.0
	music_volume_slider.value = 0.0


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _on_save_pressed() -> void:
	# Save settings to config (Phase 2: persist to file)
	push_warning("[Settings] Settings saved (placeholder)")
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _on_left_key_pressed() -> void:
	# Phase 2: Open key rebinding dialog
	push_warning("[Settings] Left key rebinding not implemented yet")


func _on_right_key_pressed() -> void:
	# Phase 2: Open key rebinding dialog
	push_warning("[Settings] Right key rebinding not implemented yet")
