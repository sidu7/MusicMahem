## Main Menu — The first scene. Provides navigation to Play, Upload, and Settings.
class_name MainMenu extends Control

@onready var play_button: Button = $CenterContainer/VBoxContainer/PlayButton
@onready var upload_button: Button = $CenterContainer/VBoxContainer/UploadButton
@onready var settings_button: Button = $CenterContainer/VBoxContainer/SettingsButton
@onready var quit_button: Button = $CenterContainer/VBoxContainer/QuitButton


func _ready() -> void:
	# Focus the Play button on start
	play_button.grab_focus()


func _on_play_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/song_browser.tscn")


func _on_upload_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/upload_wizard.tscn")


func _on_settings_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/settings.tscn")


func _on_quit_pressed() -> void:
	get_tree().quit()
