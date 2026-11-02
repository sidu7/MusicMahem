## InputManager — Processes player input and evaluates hits.
## Called from Gameplay scene to check for LEFT/RIGHT key presses.
class_name InputManager extends Node

signal left_pressed
signal right_pressed
signal hit_evaluated(note: NoteBase, judgment: String)

# Judgment windows (milliseconds)
const PERFECT_WINDOW: float = 30.0   # ±30ms
const GOOD_WINDOW: float = 80.0      # ±80ms
const OK_WINDOW: float = 150.0       # ±150ms
const POOR_WINDOW: float = 200.0     # ±200ms


func _unhandled_input(event: InputEvent) -> void:
	"""Catch gameplay key presses."""
	if event is InputEventKey:
		if not event.pressed:
			return

		if event.keycode == KEY_D or event.keycode == KEY_LEFT:
			left_pressed.emit()
			_input(event)
		elif event.keycode == KEY_K or event.keycode == KEY_RIGHT:
			right_pressed.emit()
			_input(event)


func _input(event: InputEvent) -> void:
	"""Handle LEFT/RIGHT actions for hit evaluation."""
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_D or event.keycode == KEY_LEFT:
			_process_hit(NoteBase.NoteType.LEFT)
		elif event.keycode == KEY_K or event.keycode == KEY_RIGHT:
			_process_hit(NoteBase.NoteType.RIGHT)


func _process_hit(type: NoteBase.NoteType) -> void:
	"""Find the nearest unhit note of the matching type and evaluate."""
	# This method is called by the Gameplay scene which passes
	# the list of active notes. We use a static helper approach:
	# The Gameplay scene should call evaluate_hit(note, type) for
	# each relevant note.
	pass


# ── Static evaluation helper ────────────────────────────

static func evaluate_hit(note: NoteBase, type: NoteBase.NoteType) -> String:
	"""Evaluate a single note hit and return the judgment string.
	
	Returns: "Perfect", "Good", "Ok", "Poor", or "" (no judgment).
	"""
	if note.note_type != type:
		return ""
	if note.is_hit or note.is_missed:
		return ""

	var time_diff_ms: float = abs(note.beat_time - note.song_time) * 1000.0

	if time_diff_ms <= PERFECT_WINDOW:
		return "Perfect"
	elif time_diff_ms <= GOOD_WINDOW:
		return "Good"
	elif time_diff_ms <= OK_WINDOW:
		return "Ok"
	elif time_diff_ms <= POOR_WINDOW:
		return "Poor"
	else:
		return ""  # Too early — ignore the press
