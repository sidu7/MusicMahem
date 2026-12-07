## Scene builder: upload_wizard.tscn
## Generates the three-step upload wizard: file pick -> difficulty ->
## processing (Phase 3 Task 3, Issue #72). Root is a full-rect Control with
## upload_wizard.gd attached; Background, StepIndicator, StepPanel (with the
## three step containers and the shared FileDialog), ErrorDialog, and a
## NavigationBar holding Back/Continue.
## Usage: Run headless via `godot --headless -s res://tools/builders/upload_wizard_builder.gd`

extends SceneTree

const SCENE_PATH: String = "res://scenes/upload_wizard.tscn"

## Background tint for the wizard screen.
const BG_COLOR: Color = Color(0.08, 0.09, 0.11)
## Panel margin in pixels (task-03 step 7).
const MARGIN: float = 24.0


func _init() -> void:
	print("[UploadWizardBuilder] Creating upload_wizard.tscn...")
	_build_upload_wizard_scene()
	print("[UploadWizardBuilder] Done!")
	quit()


func _build_upload_wizard_scene() -> void:
	# Root Control with upload_wizard.gd — full-rect, stops mouse propagation.
	var root := Control.new()
	root.name = "UploadWizard"
	root.set_script(preload("res://scripts/ui/upload_wizard.gd"))
	root.anchor_right = 1.0
	root.anchor_bottom = 1.0
	root.mouse_filter = Control.MOUSE_FILTER_STOP

	# Background — dark full-rect ColorRect.
	var background := ColorRect.new()
	background.name = "Background"
	background.color = BG_COLOR
	background.anchor_right = 1.0
	background.anchor_bottom = 1.0
	root.add_child(background)
	background.owner = root

	# StepIndicator — "1. File / 2. Difficulty / 3. Processing" labels.
	var step_indicator := HBoxContainer.new()
	step_indicator.name = "StepIndicator"
	step_indicator.anchor_right = 1.0
	step_indicator.offset_left = MARGIN
	step_indicator.offset_right = -MARGIN
	step_indicator.offset_top = MARGIN
	step_indicator.offset_bottom = MARGIN + 28.0
	step_indicator.alignment = BoxContainer.ALIGNMENT_CENTER
	step_indicator.add_theme_constant_override("separation", 32)
	root.add_child(step_indicator)
	step_indicator.owner = root

	for i: int in range(1, 4):
		var label := Label.new()
		label.name = "Step%dLabel" % i
		label.text = "%d. %s" % [i, ["File", "Difficulty", "Processing"][i - 1]]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		step_indicator.add_child(label)
		label.owner = root

	# StepPanel — centered VBox holding the three step containers.
	var step_panel := VBoxContainer.new()
	step_panel.name = "StepPanel"
	step_panel.anchor_left = 0.5
	step_panel.anchor_top = 0.5
	step_panel.anchor_right = 0.5
	step_panel.anchor_bottom = 0.5
	step_panel.offset_left = -220.0
	step_panel.offset_right = 220.0
	step_panel.offset_top = -140.0
	step_panel.offset_bottom = 140.0
	step_panel.add_theme_constant_override("separation", 16)
	root.add_child(step_panel)
	step_panel.owner = root

	# --- FileStep -------------------------------------------------------
	var file_step := VBoxContainer.new()
	file_step.name = "FileStep"
	file_step.size_flags_vertical = Control.SIZE_EXPAND_FILL
	step_panel.add_child(file_step)
	file_step.owner = root

	var pick_button := Button.new()
	pick_button.name = "PickButton"
	pick_button.text = "Pick Audio File..."
	pick_button.custom_minimum_size = Vector2(0.0, 40.0)
	file_step.add_child(pick_button)
	pick_button.owner = root

	var file_label := Label.new()
	file_label.name = "FileLabel"
	file_label.text = "No file selected"
	file_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	file_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	file_label.custom_minimum_size = Vector2(0.0, 40.0)
	file_step.add_child(file_label)
	file_label.owner = root

	# FileDialog — one shared dialog for the whole wizard (task-03 pitfall).
	var file_dialog := FileDialog.new()
	file_dialog.name = "FileDialog"
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.add_filter("*.wav ; WAV audio")
	file_dialog.add_filter("*.ogg ; OGG audio")
	file_dialog.add_filter("*.mp3 ; MP3 audio")
	file_step.add_child(file_dialog)
	file_dialog.owner = root

	# --- DifficultyStep ---------------------------------------------------
	var difficulty_step := VBoxContainer.new()
	difficulty_step.name = "DifficultyStep"
	difficulty_step.visible = false
	difficulty_step.size_flags_vertical = Control.SIZE_EXPAND_FILL
	step_panel.add_child(difficulty_step)
	difficulty_step.owner = root

	# Exclusive toggle group so only one difficulty stays pressed.
	var group := ButtonGroup.new()

	var difficulties: Array = [["EasyButton", "Easy"], ["NormalButton", "Normal"],
			["HardButton", "Hard"], ["ExpertButton", "Expert"]]
	for entry: Array in difficulties:
		var button := Button.new()
		button.name = entry[0]
		button.text = entry[1]
		button.toggle_mode = true
		button.button_group = group
		button.custom_minimum_size = Vector2(0.0, 40.0)
		difficulty_step.add_child(button)
		button.owner = root

	# --- ProcessingStep -----------------------------------------------------
	var processing_step := VBoxContainer.new()
	processing_step.name = "ProcessingStep"
	processing_step.visible = false
	processing_step.size_flags_vertical = Control.SIZE_EXPAND_FILL
	step_panel.add_child(processing_step)
	processing_step.owner = root

	var progress_bar := ProgressBar.new()
	progress_bar.name = "ProgressBar"
	progress_bar.min_value = 0.0
	progress_bar.max_value = 100.0
	progress_bar.step = 1.0
	progress_bar.show_percentage = false
	progress_bar.custom_minimum_size = Vector2(0.0, 24.0)
	processing_step.add_child(progress_bar)
	progress_bar.owner = root

	var status_label := Label.new()
	status_label.name = "StatusLabel"
	status_label.text = "Ready"
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	processing_step.add_child(status_label)
	status_label.owner = root

	# ErrorDialog — AcceptDialog for errors; confirming returns to the file step.
	var error_dialog := AcceptDialog.new()
	error_dialog.name = "ErrorDialog"
	error_dialog.title = "Upload Error"
	error_dialog.dialog_text = ""
	error_dialog.ok_button_text = "OK"
	root.add_child(error_dialog)
	error_dialog.owner = root

	# NavigationBar — Back / Continue at the bottom right, 24 px margins.
	var nav_bar := HBoxContainer.new()
	nav_bar.name = "NavigationBar"
	nav_bar.anchor_top = 1.0
	nav_bar.anchor_right = 1.0
	nav_bar.offset_left = -MARGIN
	nav_bar.offset_right = -MARGIN
	nav_bar.offset_top = -MARGIN - 40.0
	nav_bar.offset_bottom = -MARGIN
	nav_bar.alignment = BoxContainer.ALIGNMENT_END
	nav_bar.add_theme_constant_override("separation", 12)
	root.add_child(nav_bar)
	nav_bar.owner = root

	var back_button := Button.new()
	back_button.name = "BackButton"
	back_button.text = "Back"
	back_button.disabled = true
	back_button.custom_minimum_size = Vector2(100.0, 40.0)
	nav_bar.add_child(back_button)
	back_button.owner = root

	var continue_button := Button.new()
	continue_button.name = "ContinueButton"
	continue_button.text = "Continue"
	continue_button.disabled = true
	continue_button.custom_minimum_size = Vector2(100.0, 40.0)
	nav_bar.add_child(continue_button)
	continue_button.owner = root

	# Pack & save.
	var scene := PackedScene.new()
	var result := scene.pack(root)
	if result != OK:
		push_error("[UploadWizardBuilder] Failed to pack scene: %d" % result)
		return

	result = ResourceSaver.save(scene, SCENE_PATH)
	if result != OK:
		push_error("[UploadWizardBuilder] Failed to save scene: %d" % result)
		return

	print("[UploadWizardBuilder] Scene saved to: " + SCENE_PATH)