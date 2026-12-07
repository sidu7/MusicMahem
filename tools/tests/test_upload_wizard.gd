extends SceneTree
## Upload wizard regression suite (Phase 3 Task 3, Issue #72).
##
## Proves the acceptance criteria from task-03-upload-wizard-scene.md:
##   - Scene parses and runs: exact node tree, root Control with the
##     upload_wizard.gd script, full-rect mouse-blocking root.
##   - Exactly one step is visible at a time through the whole flow
##     (file -> difficulty -> processing), via `visible` toggling only.
##   - The scene's single FileDialog carries the three audio filters.
##   - Continue is disabled until a file is selected, and disabled again
##     until a difficulty is selected; Back gates per step.
##   - file_selected(path) / difficulty_selected(difficulty) signals fire.
##   - show_error() fills the AcceptDialog; confirming returns to the
##     file step (a usable step).
##   - ProgressBar is 0-100 and set_progress() writes through.
##
## Run: godot --headless --path . -s res://tools/tests/test_upload_wizard.gd
## Exit code 0 = all pass, 1 = any failure.
##
## Harness notes (same conventions as test_beat_detector.gd):
##   - The scene is reached at RUNTIME via load(), never preload.
##   - FileDialog results are simulated by emitting file_selected(path)
##     (headless has no OS file picker); the shared dialog is never
##     recreated.

const WIZARD_SCENE_PATH: String = "res://scenes/upload_wizard.tscn"

## Total number of checks this suite must run. A runtime script error inside
## a check's arguments can silently skip checks (the engine logs the error
## and continues), which could masquerade as "all passed"; _report() fails
## loudly if fewer than this ran.
const EXPECTED_CHECKS: int = 50

var _passed: int = 0
var _failed: int = 0
var _wizard: Control = null
var _file_events: Array = []
var _difficulty_events: Array = []


func _init() -> void:
	print("[test_upload_wizard] Phase 3 Task 3 — upload wizard fixtures")
	var scene: PackedScene = load(WIZARD_SCENE_PATH)
	if scene == null:
		printerr("[test_upload_wizard] FATAL: failed to load " + WIZARD_SCENE_PATH)
		_report_and_quit()
		return
	_wizard = scene.instantiate() as Control
	if _wizard == null:
		printerr("[test_upload_wizard] FATAL: upload_wizard.tscn root is not a Control")
		_report_and_quit()
		return
	root.add_child(_wizard)
	# Under `-s` the ready notification is deferred to the first frame, so
	# the wizard's @onready refs and signal connections are not live yet.
	await process_frame

	_case_structure()
	_case_initial_step_state()
	_case_file_dialog_filters()
	_case_file_selection_flow()
	_case_difficulty_flow()
	_case_back_navigation()
	_case_error_dialog()
	_case_progress_bar()

	_report_and_quit()


# --- Test cases ---


## (a) Scene structure: exact contract node tree from task-03.
func _case_structure() -> void:
	print("[case a] scene structure: node tree, root script, full rect")
	_check(_wizard.get_script() != null, "root has a script attached")
	_check(_wizard.get_script().resource_path == "res://scripts/ui/upload_wizard.gd",
			"root script is scripts/ui/upload_wizard.gd, got %s"
					% str(_wizard.get_script().resource_path))
	_check(_wizard.anchor_right == 1.0 and _wizard.anchor_bottom == 1.0,
			"root is anchored to full rect")
	_check(_wizard.mouse_filter == Control.MOUSE_FILTER_STOP,
			"root stops mouse propagation")
	var expected: Array = [
			["Background", "ColorRect"],
			["StepIndicator", "HBoxContainer"],
			["StepPanel", "VBoxContainer"],
			["ErrorDialog", "AcceptDialog"],
			["NavigationBar", "HBoxContainer"],
	]
	for entry: Array in expected:
		var node: Node = _wizard.get_node_or_null(entry[0])
		_check(node != null and node.is_class(entry[1]),
				"root child %s exists as %s" % [entry[0], entry[1]])
	var panel: Node = _wizard.get_node_or_null("StepPanel")
	if panel != null:
		for step: String in ["FileStep", "DifficultyStep", "ProcessingStep"]:
			_check(panel.get_node_or_null(step) != null,
					"StepPanel child %s exists" % step)
		var nav: Node = _wizard.get_node_or_null("NavigationBar")
		if nav != null:
			_check(nav.get_node_or_null("BackButton") != null
					and nav.get_node_or_null("ContinueButton") != null,
					"NavigationBar holds BackButton and ContinueButton")


## (b) Initial state: only FileStep visible, nav buttons gated.
func _case_initial_step_state() -> void:
	print("[case b] initial state: file step visible, nav gated")
	_check(_visible_step_count() == 1,
			"exactly one step visible at start, got %d" % _visible_step_count())
	_check(_step_visible("FileStep"), "FileStep is the visible step")
	var cont: Button = _wizard.get_node("NavigationBar/ContinueButton")
	var back: Button = _wizard.get_node("NavigationBar/BackButton")
	_check(cont.disabled, "Continue disabled before a file is picked")
	_check(back.disabled, "Back disabled on the file step")


## (c) FileDialog carries the three audio filters.
func _case_file_dialog_filters() -> void:
	print("[case c] file dialog filters audio extensions")
	var dialog: FileDialog = _wizard.get_node("StepPanel/FileStep/FileDialog")
	_check(dialog != null, "shared FileDialog exists in the scene")
	if dialog == null:
		return
	var filters: PackedStringArray = dialog.filters
	_check(filters.size() == 3, "dialog has exactly 3 filters, got %d" % filters.size())
	_check(filters.has("*.wav ; WAV audio"), "dialog filters *.wav")
	_check(filters.has("*.ogg ; OGG audio"), "dialog filters *.ogg")
	_check(filters.has("*.mp3 ; MP3 audio"), "dialog filters *.mp3")


## (d) Picking a file: label updates, signal fires, Continue enables,
## then Continue advances to the difficulty step (one visible step).
func _case_file_selection_flow() -> void:
	print("[case d] file selection flow: signal, gating, step advance")
	_wizard.file_selected.connect(func(path: String): _file_events.append(path))
	_wizard.difficulty_selected.connect(
			func(difficulty: String): _difficulty_events.append(difficulty))
	var dialog: FileDialog = _wizard.get_node("StepPanel/FileStep/FileDialog")
	dialog.file_selected.emit("user://songs/my_track.wav")
	_check(_file_events.size() == 1 and _file_events[0] == "user://songs/my_track.wav",
			"file_selected emitted with the picked path, got %s" % str(_file_events))
	var label: Label = _wizard.get_node("StepPanel/FileStep/FileLabel")
	_check(label.text == "my_track.wav",
			"file label shows the file name, got %s" % label.text)
	var cont: Button = _wizard.get_node("NavigationBar/ContinueButton")
	_check(not cont.disabled, "Continue enabled after a file is picked")
	cont.pressed.emit()
	_check(_visible_step_count() == 1,
			"exactly one step visible after advancing, got %d" % _visible_step_count())
	_check(_step_visible("DifficultyStep"), "DifficultyStep is the visible step")
	_check(not _step_visible("FileStep"), "FileStep is hidden after advancing")


## (e) Difficulty gating + selection, then advance to processing.
func _case_difficulty_flow() -> void:
	print("[case e] difficulty flow: gating, signal, advance to processing")
	var cont: Button = _wizard.get_node("NavigationBar/ContinueButton")
	_check(cont.disabled, "Continue disabled before a difficulty is chosen")
	var easy: Button = _wizard.get_node("StepPanel/DifficultyStep/EasyButton")
	easy.button_pressed = true
	_check(_difficulty_events.size() == 1 and _difficulty_events[0] == "easy",
			"difficulty_selected emitted with 'easy', got %s" % str(_difficulty_events))
	_check(not cont.disabled, "Continue enabled after a difficulty is chosen")
	cont.pressed.emit()
	_check(_visible_step_count() == 1,
			"exactly one step visible after advancing, got %d" % _visible_step_count())
	_check(_step_visible("ProcessingStep"), "ProcessingStep is the visible step")
	# Difficulty buttons are exclusive (ButtonGroup): picking another
	# unpresses the previous one without emitting a second selection.
	var hard: Button = _wizard.get_node("StepPanel/DifficultyStep/HardButton")
	hard.button_pressed = true
	_check(not easy.button_pressed, "difficulty buttons are mutually exclusive")


## (f) Back navigation: disabled on processing, enabled on difficulty,
## returns to the file step. PROCESSING only exits via the error dialog
## (Task 6 will add the real flow), so use OK to get back to the file step.
func _case_back_navigation() -> void:
	print("[case f] back navigation")
	var cont: Button = _wizard.get_node("NavigationBar/ContinueButton")
	var back: Button = _wizard.get_node("NavigationBar/BackButton")
	# Currently on PROCESSING: Back and Continue are disabled there.
	_check(back.disabled, "Back disabled on the processing step")
	_check(cont.disabled, "Continue disabled on the processing step")
	var error_dialog: AcceptDialog = _wizard.get_node("ErrorDialog")
	_wizard.call("show_error", "test escape")
	error_dialog.get_ok_button().pressed.emit()
	_check(_step_visible("FileStep"), "error dismissal returns to the file step")
	# Re-run the flow to land on DIFFICULTY and test Back.
	var dialog: FileDialog = _wizard.get_node("StepPanel/FileStep/FileDialog")
	dialog.file_selected.emit("user://songs/second.wav")
	cont.pressed.emit()
	_check(_step_visible("DifficultyStep"), "re-advanced to the difficulty step")
	_check(not back.disabled, "Back enabled on the difficulty step")
	back.pressed.emit()
	_check(_step_visible("FileStep"), "Back returns to the file step")
	_check(_visible_step_count() == 1,
			"exactly one step visible after Back, got %d" % _visible_step_count())


## (g) Error dialog: show_error fills it; the OK button dismisses it and
## returns to a usable step.
func _case_error_dialog() -> void:
	print("[case g] error dialog: fill, dismiss, return to file step")
	var error_dialog: AcceptDialog = _wizard.get_node("ErrorDialog")
	_wizard.call("show_error", "Detection failed")
	_check(error_dialog.dialog_text == "Detection failed",
			"show_error sets the dialog text, got %s" % error_dialog.dialog_text)
	_check(error_dialog.visible, "error dialog is visible after show_error")
	var ok: Button = error_dialog.get_ok_button()
	_check(ok != null, "error dialog has an OK button")
	# Pressing OK emits confirmed (wizard returns to the file step) and
	# hides the dialog.
	ok.pressed.emit()
	_check(not error_dialog.visible, "error dialog hides after OK")
	_check(_step_visible("FileStep"), "OK returns to the file step")
	_check(_visible_step_count() == 1,
			"exactly one step visible after error dismissal, got %d" % _visible_step_count())


## (h) ProgressBar range and set_progress/set_status write-through.
func _case_progress_bar() -> void:
	print("[case h] progress bar 0-100 and write-through")
	var bar: ProgressBar = _wizard.get_node("StepPanel/ProcessingStep/ProgressBar")
	_check(bar.min_value == 0.0 and bar.max_value == 100.0,
			"progress bar range is 0-100, got %f-%f" % [bar.min_value, bar.max_value])
	_wizard.call("set_progress", 42.0)
	_check(is_equal_approx(bar.value, 42.0),
			"set_progress(42) writes through, got %f" % bar.value)
	var status: Label = _wizard.get_node("StepPanel/ProcessingStep/StatusLabel")
	_wizard.call("set_status", "Analyzing...")
	_check(status.text == "Analyzing...",
			"set_status writes through, got %s" % status.text)


# --- Helpers ---


## Number of step containers currently visible.
func _visible_step_count() -> int:
	var count: int = 0
	for step: String in ["FileStep", "DifficultyStep", "ProcessingStep"]:
		if _step_visible(step):
			count += 1
	return count


func _step_visible(step: String) -> bool:
	var node: Node = _wizard.get_node_or_null("StepPanel/" + step)
	return node != null and node.visible


func _check(condition: bool, message: String) -> void:
	if condition:
		_passed += 1
		print("  [PASS] ", message)
	else:
		_failed += 1
		printerr("  [FAIL] ", message)


func _report_and_quit() -> void:
	if _passed + _failed != EXPECTED_CHECKS:
		printerr("[test_upload_wizard] FATAL: expected %d checks but only %d ran — a script error likely aborted checks" % [EXPECTED_CHECKS, _passed + _failed])
		quit(1)
		return
	print("[test_upload_wizard] === Results: %d/%d checks passed ===" % [_passed, _passed + _failed])
	if _failed == 0:
		print("[test_upload_wizard] ALL TESTS PASSED")
		quit(0)
	else:
		printerr("[test_upload_wizard] %d CHECK(S) FAILED" % _failed)
		quit(1)