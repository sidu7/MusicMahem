## Beatmap — Represents a single song's note chart.
## Can be created programmatically (auto-charting) or manually and saved/loaded as JSON.
class_name Beatmap extends RefCounted

enum Difficulty { EASY, NORMAL, HARD, EXPERT }

var song_file_path: String = ""
var song_title: String = "Unknown"
var artist: String = "Unknown"
var bpm: float = 120.0
var difficulty: Difficulty = Difficulty.NORMAL
var scroll_speed: float = 200.0
var total_duration: float = 0.0
var notes: Array[Dictionary] = []  # [{ "time": float, "type": String ("left"/"right") }]
var generated_at: String = ""


# ── JSON Serialization ──────────────────────────────────

func to_dict() -> Dictionary:
	var difficulty_names = ["Easy", "Normal", "Hard", "Expert"]
	return {
		"song_file_path": song_file_path,
		"song_title": song_title,
		"artist": artist,
		"bpm": bpm,
		"difficulty": difficulty_names[difficulty],
		"scroll_speed": scroll_speed,
		"total_duration": total_duration,
		"notes": notes,
		"generated_at": generated_at,
	}


func to_json() -> String:
	var dict := to_dict()
	return JSON.stringify(dict)


static func from_json(json_str: String) -> Beatmap:
	var data = JSON.parse_string(json_str)
	if data is not Dictionary:
		push_error("[Beatmap] Invalid JSON data.")
		return null

	var beatmap := Beatmap.new()
	beatmap.song_file_path = data.get("song_file_path", "")
	beatmap.song_title = data.get("song_title", "Unknown")
	beatmap.artist = data.get("artist", "Unknown")
	beatmap.bpm = data.get("bpm", 120.0)
	beatmap.scroll_speed = data.get("scroll_speed", 200.0)
	beatmap.total_duration = data.get("total_duration", 0.0)
	beatmap.generated_at = data.get("generated_at", "")

	# Parse difficulty name back to enum
	var diff_names = ["Easy", "Normal", "Hard", "Expert"]
	var diff_str = data.get("difficulty", "Normal")
	beatmap.difficulty = diff_names.find(diff_str) if diff_str in diff_names else Difficulty.NORMAL

	# Parse notes
	var notes_arr = data.get("notes", [])
	if notes_arr is Array:
		for note_data in notes_arr:
			if note_data is Dictionary:
				beatmap.notes.append({
					"time": float(note_data.get("time", 0.0)),
					"type": str(note_data.get("type", "left")),
				})

	return beatmap


# ── Note helpers ─────────────────────────────────────────

func add_note(time: float, note_type: String) -> void:
	notes.append({ "time": time, "type": note_type })
	sort_notes()


func remove_note_at_index(index: int) -> bool:
	if index < 0 or index >= notes.size():
		return false
	notes.remove_at(index)
	return true


func clear_notes() -> void:
	notes.clear()


# ── Sort notes by time (insertion sort for efficiency) ─

func sort_notes() -> void:
	notes.sort_custom(_compare_notes)


static func _compare_notes(a: Dictionary, b: Dictionary) -> bool:
	return a["time"] < b["time"]


# ── Difficulty presets ──────────────────────────────────

static func get_scroll_speed(difficulty: Difficulty) -> float:
	match difficulty:
		Difficulty.EASY:   return 250.0
		Difficulty.NORMAL: return 220.0
		Difficulty.HARD:   return 200.0
		Difficulty.EXPERT: return 180.0
	return 200.0


static func get_note_density(difficulty: Difficulty) -> float:
	"""Fraction of detected beats that become notes (0.0–1.0)."""
	match difficulty:
		Difficulty.EASY:   return 0.5
		Difficulty.NORMAL: return 0.7
		Difficulty.HARD:   return 0.85
		Difficulty.EXPERT: return 1.0
	return 0.7
