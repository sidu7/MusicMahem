## Scene builder: main_menu.tscn
## Generates a simple main menu with title and buttons.
## Usage: Run headless via `godot --headless -s res://tools/builders/main_menu_builder.gd`

extends SceneTree

const SCENE_PATH: String = "res://scenes/main_menu.tscn"


func _init() -> void:
	print("[MainMenuBuilder] Creating main_menu.tscn...")
	_build_main_menu_scene()
	print("[MainMenuBuilder] Done!")
	quit()


func _build_main_menu_scene() -> void:
	# Root
	var root := Control.new()
	root.name = "MainMenu"
	root.anchor_right = 1.0
	root.anchor_bottom = 1.0
	root.add_theme_color_override("bg_color", Color("#1A1A2E"))
	root.set_script(load("res://scripts/menus/main_menu.gd"))

	# VBox
	var vbox := VBoxContainer.new()
	vbox.name = "VBoxContainer"
	vbox.anchor_right = 1.0
	vbox.anchor_bottom = 1.0
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(vbox)
	vbox.owner = root

	# Title
	var title_label := Label.new()
	title_label.name = "TitleLabel"
	title_label.text = "Music Mahem"
	title_label.add_theme_font_size_override("font_size", 64)
	title_label.add_theme_color_override("font_color", Color("#FF6EC7"))
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.size_flags_horizontal = Control.SIZE_FILL
	vbox.add_child(title_label)
	title_label.owner = root

	# Subtitle
	var subtitle := Label.new()
	subtitle.name = "SubtitleLabel"
	subtitle.text = "A Cat-Themed Rhythm Game"
	subtitle.add_theme_font_size_override("font_size", 20)
	subtitle.add_theme_color_override("font_color", Color("#AAAAAA"))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.size_flags_horizontal = Control.SIZE_FILL
	vbox.add_child(subtitle)
	subtitle.owner = root

	# Play button
	var play_btn := Button.new()
	play_btn.name = "PlayButton"
	play_btn.text = "Play"
	play_btn.add_theme_font_size_override("font_size", 28)
	play_btn.size_flags_horizontal = Control.SIZE_FILL
	vbox.add_child(play_btn)
	play_btn.owner = root

	# Settings button
	var settings_btn := Button.new()
	settings_btn.name = "SettingsButton"
	settings_btn.text = "Settings"
	settings_btn.add_theme_font_size_override("font_size", 28)
	settings_btn.size_flags_horizontal = Control.SIZE_FILL
	vbox.add_child(settings_btn)
	settings_btn.owner = root

	# Quit button
	var quit_btn := Button.new()
	quit_btn.name = "QuitButton"
	quit_btn.text = "Quit"
	quit_btn.add_theme_font_size_override("font_size", 28)
	quit_btn.size_flags_horizontal = Control.SIZE_FILL
	vbox.add_child(quit_btn)
	quit_btn.owner = root

	# Pack and save
	var packed := PackedScene.new()
	var result := packed.pack(root)
	if result != OK:
		push_error("[MainMenuBuilder] Failed to pack scene: %d" % result)
		return

	result = ResourceSaver.save(packed, SCENE_PATH)
	if result != OK:
		push_error("[MainMenuBuilder] Failed to save scene: %d" % result)
		return

	print("[MainMenuBuilder] Scene saved to: " + SCENE_PATH)
