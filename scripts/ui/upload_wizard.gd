extends Control
## Upload wizard — three-step upload UI (Phase 3 Task 3, Issue #72).
##
## Steps: 1) pick a WAV/OGG/MP3 file, 2) choose a difficulty, 3) processing.
## This task is the skeleton: step visibility, Continue/Back gating, the
## progress bar, and the error dialog. Task 6 wires BeatDetector to the
## difficulty buttons and drives set_progress()/set_status() from the
## worker signals.
##
## Step containers are toggled with `visible` only (task-03 pitfall:
## VISIBLE_MODE_DISABLED is not the API for hiding a step). The FileDialog
## lives in the scene and is reused — never created per click (task-03
## pitfall).


## Emitted when the user picks an audio file in the FileDialog.
signal file_selected(path: String)
## Emitted when the user toggles one of the four difficulty buttons.
signal difficulty_selected(difficulty: String)

## The three wizard steps, in order.
enum Step { FILE, DIFFICULTY, PROCESSING }

## Color of the active step indicator label.
const STEP_ACTIVE_COLOR: Color = Color(1.0, 1.0, 1.0)
## Color of the inactive step indicator labels.
const STEP_INACTIVE_COLOR: Color = Color(0.55, 0.58, 0.62)


@onready var step_indicator: HBoxContainer = $StepIndicator
@onready var file_step: VBoxContainer = $StepPanel/FileStep
@onready var pick_button: Button = $StepPanel/FileStep/PickButton
@onready var file_label: Label = $StepPanel/FileStep/FileLabel
@onready var file_dialog: FileDialog = $StepPanel/FileStep/FileDialog
@onready var difficulty_step: VBoxContainer = $StepPanel/DifficultyStep
@onready var easy_button: Button = $StepPanel/DifficultyStep/EasyButton
@onready var normal_button: Button = $StepPanel/DifficultyStep/NormalButton
@onready var hard_button: Button = $StepPanel/DifficultyStep/HardButton
@onready var expert_button: Button = $StepPanel/DifficultyStep/ExpertButton
@onready var processing_step: VBoxContainer = $StepPanel/ProcessingStep
@onready var progress_bar: ProgressBar = $StepPanel/ProcessingStep/ProgressBar
@onready var status_label: Label = $StepPanel/ProcessingStep/StatusLabel
@onready var error_dialog: AcceptDialog = $ErrorDialog
@onready var back_button: Button = $NavigationBar/BackButton
@onready var continue_button: Button = $NavigationBar/ContinueButton

## Currently displayed step.
var _current_step: Step = Step.FILE
## Path picked in the FileDialog ("" until a file is selected).
var _selected_path: String = ""
## Difficulty chosen on the difficulty step ("" until selected).
var _selected_difficulty: String = ""


func _ready() -> void:
	pick_button.pressed.connect(_on_pick_pressed)
	file_dialog.file_selected.connect(_on_file_picked)
	easy_button.toggled.connect(_on_difficulty_toggled.bind("easy"))
	normal_button.toggled.connect(_on_difficulty_toggled.bind("normal"))
	hard_button.toggled.connect(_on_difficulty_toggled.bind("hard"))
	expert_button.toggled.connect(_on_difficulty_toggled.bind("expert"))
	error_dialog.confirmed.connect(_on_error_confirmed)
	back_button.pressed.connect(_on_back_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	_show_step(Step.FILE)


## Show exactly one step container and refresh the indicator + nav buttons.
func _show_step(step: Step) -> void:
	_current_step = step
	file_step.visible = step == Step.FILE
	difficulty_step.visible = step == Step.DIFFICULTY
	processing_step.visible = step == Step.PROCESSING
	for i: int in range(step_indicator.get_child_count()):
		var label: Label = step_indicator.get_child(i) as Label
		if label != null:
			label.add_theme_color_override("font_color",
					STEP_ACTIVE_COLOR if i == int(step) else STEP_INACTIVE_COLOR)
	_refresh_nav()


## Continue/Back gating (task-03 criterion: Continue stays disabled until
## the required input for the current step exists).
func _refresh_nav() -> void:
	match _current_step:
		Step.FILE:
			back_button.disabled = true
			continue_button.disabled = _selected_path.is_empty()
		Step.DIFFICULTY:
			back_button.disabled = false
			continue_button.disabled = _selected_difficulty.is_empty()
		Step.PROCESSING:
			back_button.disabled = true
			continue_button.disabled = true


## Show an error in the AcceptDialog; confirming returns to the file step.
## Driven by Task 6 when detection or saving fails.
func show_error(message: String) -> void:
	error_dialog.dialog_text = message
	error_dialog.popup_centered()


## Set the processing progress bar (0-100). Driven by Task 6.
func set_progress(percent: float) -> void:
	progress_bar.value = percent


## Set the processing status text. Driven by Task 6.
func set_status(text: String) -> void:
	status_label.text = text


func _on_pick_pressed() -> void:
	# Reuse the scene's FileDialog — never create a new one per click.
	file_dialog.popup_centered()


func _on_file_picked(path: String) -> void:
	_selected_path = path
	file_label.text = path.get_file()
	_refresh_nav()
	file_selected.emit(path)


func _on_difficulty_toggled(pressed: bool, difficulty: String) -> void:
	if not pressed:
		return
	_selected_difficulty = difficulty
	_refresh_nav()
	difficulty_selected.emit(difficulty)


func _on_error_confirmed() -> void:
	_show_step(Step.FILE)


func _on_back_pressed() -> void:
	if _current_step == Step.DIFFICULTY:
		_show_step(Step.FILE)


func _on_continue_pressed() -> void:
	match _current_step:
		Step.FILE:
			if not _selected_path.is_empty():
				_show_step(Step.DIFFICULTY)
		Step.DIFFICULTY:
			if not _selected_difficulty.is_empty():
				_show_step(Step.PROCESSING)
		Step.PROCESSING:
			pass
