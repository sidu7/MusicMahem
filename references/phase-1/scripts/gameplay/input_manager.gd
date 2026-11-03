class_name InputManager extends Node
"""Processes player input and determines note hit evaluation."""

const JUDGMENT_THRESHOLD: float = 0.200  # 200 ms (Poor threshold)

signal hit_evaluated(note: NoteBase, judgment: String, points: int)
signal miss_press

# Active notes array ΓÇö set by GameplayController at runtime
var active_notes: Array[NoteBase] = []


func _set_notes(notes: Array[NoteBase]) -> void:
	"""Receive reference to all active notes from GameplayController."""
	active_notes = notes


func _unhandled_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo():
		if event.is_action_pressed("left_action"):
			_process_hit(NoteBase.NoteType.LEFT)
		elif event.is_action_pressed("right_action"):
			_process_hit(NoteBase.NoteType.RIGHT)


func _process_hit(note_type: NoteBase.NoteType) -> void:
	var parent = get_parent()
	if not parent:
		return

	var current_time: float = get_node("/root/AudioManager").get_time()

	var closest_note: NoteBase = null
	var closest_diff: float = INF

	# Find closest unhit note of the correct type
	for note in active_notes:
		if not is_instance_valid(note):
			continue
		if note.note_type == note_type and not note.is_hit:
			var diff: float = abs(note.beat_time - current_time)
			if diff < closest_diff:
				closest_diff = diff
				closest_note = note

	if closest_note and closest_diff <= JUDGMENT_THRESHOLD:
		# Determine judgment
		var judgment: String
		if closest_diff <= 0.030:
			judgment = "Perfect"
		elif closest_diff <= 0.080:
			judgment = "Good"
		elif closest_diff <= 0.150:
			judgment = "Ok"
		else:
			judgment = "Poor"

		closest_note.is_hit = true
		closest_note.judgment = judgment
		closest_note.hit()

		# Notify scoring system
		var scoring: ScoringSystem = parent.get_node_or_null("ScoringSystem")
		if is_instance_valid(scoring):
			scoring.on_note_hit(judgment)

		# Drum hit animation
		var drum: Node = parent.get_node_or_null("DrumVisual")
		if is_instance_valid(drum) and drum.has_method("hit"):
			drum.hit(note_type)

		# Hit effect
		var hit_effect: Node = parent.get_node_or_null("HitEffect")
		if is_instance_valid(hit_effect) and hit_effect.has_method("spawn"):
			hit_effect.spawn(note_type, closest_note.position)

		# Show judgment text
		var hud: Node = parent.get_node_or_null("HUD")
		if is_instance_valid(hud) and hud.has_method("show_judgment"):
			hud.show_judgment(judgment)

		hit_evaluated.emit(closest_note, judgment, _get_points(judgment))
	else:
		# Miss press ΓÇö no note in range
		var scoring: ScoringSystem = parent.get_node_or_null("ScoringSystem")
		if is_instance_valid(scoring):
			scoring.on_miss_press()

		var hud: Node = parent.get_node_or_null("HUD")
		if is_instance_valid(hud) and hud.has_method("show_judgment"):
			hud.show_judgment("Miss")

		miss_press.emit()


func _get_points(judgment: String) -> int:
	match judgment:
		"Perfect": return 300
		"Good": return 100
		"Ok": return 50
		_: return 0
