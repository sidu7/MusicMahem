class_name Beatmap
extends RefCounted
## Beatmap data model — validation, JSON serialization, and file I/O
## (Phase 3 Task 5, Issue #74).
##
## Implements the Beatmap JSON schema v1 from `docs/00-project-contracts.md`
## §8. All later phases pass `Beatmap` objects, not raw dictionaries:
## construct via `from_dict()` / `from_json()` / `load_from_file()` (all
## return false/error on invalid input, never crash), mutate fields, then
## `to_dict()` / `to_json()` / `save_to_file()`.
##
## Contract rules enforced by validate():
##   - version == 1
##   - id matches ^[a-z0-9_]+$ and is non-empty
##   - title is non-empty
##   - audio_path starts with res:// or user:// and ends in .wav/.ogg/.mp3
##   - bpm > 0
##   - offset_ms >= 0 (integer)
##   - difficulty is exactly Easy/Normal/Hard/Expert
##   - notes is a non-empty array, sorted by time
##   - each note has integer time >= 0 and side in {left, right}
##   - duplicate (time, side) pairs are invalid; same time with different
##     sides is a valid double note

const VALID_DIFFICULTIES: Array[String] = ["Easy", "Normal", "Hard", "Expert"]
const VALID_SIDES: Array[String] = ["left", "right"]
const VALID_AUDIO_EXTENSIONS: Array[String] = [".wav", ".ogg", ".mp3"]
const SCHEMA_VERSION: int = 1

var version: int = SCHEMA_VERSION
var id: String = ""
var title: String = ""
var artist: String = "Unknown"
var audio_path: String = ""
var bpm: float = 120.0
var offset_ms: int = 0
var difficulty: String = "Normal"
var notes: Array[Dictionary] = []


## Serialize to a Dictionary with exactly the schema v1 keys.
func to_dict() -> Dictionary:
	var note_list: Array[Dictionary] = []
	for note: Dictionary in notes:
		note_list.append({"time": note["time"], "side": note["side"]})
	return {
		"version": version,
		"id": id,
		"title": title,
		"artist": artist,
		"audio_path": audio_path,
		"bpm": bpm,
		"offset_ms": offset_ms,
		"difficulty": difficulty,
		"notes": note_list,
	}


## Populate from a Dictionary; returns false (leaving this instance
## untouched) when validation fails.
func from_dict(data: Dictionary) -> bool:
	var errors: PackedStringArray = _validate_dict(data)
	if not errors.is_empty():
		for message: String in errors:
			push_warning("Beatmap.from_dict: %s" % message)
		return false

	var parsed_notes: Array[Dictionary] = []
	for raw: Variant in data["notes"]:
		var note: Dictionary = raw
		# Contract: note times are stored as integer milliseconds, never float
		# (the JSON parser hands back floats, so normalize here).
		parsed_notes.append({"time": int(note["time"]), "side": note["side"]})

	version = int(data["version"])
	id = data["id"]
	title = data["title"]
	artist = data["artist"]
	audio_path = data["audio_path"]
	bpm = float(data["bpm"])
	offset_ms = int(data["offset_ms"])
	difficulty = data["difficulty"]
	notes = parsed_notes
	return true


## Serialize to pretty-printed JSON (tab-indented, per task spec).
func to_json() -> String:
	return JSON.stringify(to_dict(), "\t")


## Parse JSON text and load it; false on parse errors, non-object roots,
## or schema violations. Never crashes on malformed input.
func from_json(text: String) -> bool:
	var json := JSON.new()
	var parse_error: Error = json.parse(text)
	if parse_error != OK:
		return false
	var data: Variant = json.data
	if not (data is Dictionary):
		return false
	return from_dict(data)


## Write this beatmap as JSON to path; returns OK or the FileAccess error.
func save_to_file(path: String) -> Error:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(to_json())
	file.close()
	return OK


## Read a beatmap JSON file and load it; errors when the file is missing,
## unreadable, or fails schema validation.
func load_from_file(path: String) -> Error:
	if not FileAccess.file_exists(path):
		return ERR_FILE_NOT_FOUND
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return FileAccess.get_open_error()
	var text: String = file.get_as_text()
	file.close()
	if not from_json(text):
		return ERR_INVALID_DATA
	return OK


## Human-readable validation errors for the current field values;
## empty means valid.
func validate() -> PackedStringArray:
	return _validate_dict(to_dict())


## Sort notes by time, then side ("left" before "right" at equal times).
func sort_notes() -> void:
	notes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["time"] != b["time"]:
			return a["time"] < b["time"]
		return a["side"] < b["side"])


## Time of the last note in milliseconds, or 0 when there are no notes.
func duration_ms() -> int:
	if notes.is_empty():
		return 0
	return notes[notes.size() - 1]["time"]


## Lowercase, replace non-alphanumerics with '_', collapse repeats, and
## trim leading/trailing '_'. Beatmap ids must match ^[a-z0-9_]+$.
## (Godot 4's RegEx has no replace(); a manual pass is clearer anyway.)
static func slugify(text: String) -> String:
	var slug: String = ""
	for ch: String in text.to_lower():
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			slug += ch
		elif not slug.is_empty() and not slug.ends_with("_"):
			slug += "_"
	while slug.ends_with("_"):
		slug = slug.substr(0, slug.length() - 1)
	return slug


## Shared validation for raw schema dictionaries (used by validate() and
## from_dict()). Returns human-readable errors; empty means valid.
static func _validate_dict(data: Dictionary) -> PackedStringArray:
	var errors: PackedStringArray = []

	for key: String in ["version", "id", "title", "artist", "audio_path",
			"bpm", "offset_ms", "difficulty", "notes"]:
		if not data.has(key):
			errors.append("missing required key '%s'" % key)
	if not errors.is_empty():
		return errors

	if not _is_int(data["version"]) or int(data["version"]) != SCHEMA_VERSION:
		errors.append("version must be %d" % SCHEMA_VERSION)

	if typeof(data["id"]) != TYPE_STRING:
		errors.append("id must be a string")
	elif not _is_valid_id(data["id"]):
		errors.append("id '%s' must match ^[a-z0-9_]+$" % data["id"])

	if typeof(data["title"]) != TYPE_STRING:
		errors.append("title must be a string")
	elif data["title"].is_empty():
		errors.append("title must be non-empty")

	if typeof(data["artist"]) != TYPE_STRING:
		errors.append("artist must be a string")

	if typeof(data["audio_path"]) != TYPE_STRING:
		errors.append("audio_path must be a string")
	else:
		var path: String = data["audio_path"]
		var has_prefix: bool = path.begins_with("res://") or path.begins_with("user://")
		var has_ext: bool = false
		for ext: String in VALID_AUDIO_EXTENSIONS:
			if path.ends_with(ext):
				has_ext = true
				break
		if not has_prefix:
			errors.append("audio_path must start with res:// or user://")
		if not has_ext:
			errors.append("audio_path must end in .wav, .ogg, or .mp3")

	if typeof(data["bpm"]) != TYPE_INT and typeof(data["bpm"]) != TYPE_FLOAT:
		errors.append("bpm must be a number")
	elif float(data["bpm"]) <= 0.0:
		errors.append("bpm must be greater than 0")

	if not _is_int(data["offset_ms"]):
		errors.append("offset_ms must be an integer")
	elif int(data["offset_ms"]) < 0:
		errors.append("offset_ms must be >= 0")

	if typeof(data["difficulty"]) != TYPE_STRING \
			or not VALID_DIFFICULTIES.has(data["difficulty"]):
		errors.append("difficulty must be one of Easy/Normal/Hard/Expert")

	if typeof(data["notes"]) != TYPE_ARRAY:
		errors.append("notes must be an array")
	else:
		var seen: Dictionary = {}
		var last_time: int = -1
		var index: int = 0
		for raw: Variant in data["notes"]:
			if not (raw is Dictionary):
				errors.append("note %d must be an object" % index)
				index += 1
				continue
			var note: Dictionary = raw
			if not note.has("time") or not note.has("side"):
				errors.append("note %d is missing 'time' or 'side'" % index)
			elif not _is_int(note["time"]):
				errors.append("note %d time must be an integer" % index)
			elif int(note["time"]) < 0:
				errors.append("note %d time must be >= 0" % index)
			elif typeof(note["side"]) != TYPE_STRING \
					or not VALID_SIDES.has(note["side"]):
				errors.append("note %d side must be 'left' or 'right'" % index)
			else:
				var note_time: int = int(note["time"])
				var key: String = "%d:%s" % [note_time, note["side"]]
				if seen.has(key):
					errors.append("duplicate (time, side) pair %s at note %d" % [key, index])
				seen[key] = true
				if note_time < last_time:
					errors.append("note %d breaks time ordering (%d after %d)" % [index, note_time, last_time])
				last_time = maxi(last_time, note_time)
			index += 1
		if data["notes"].is_empty():
			errors.append("notes must not be empty")

	return errors


## Godot's JSON parser hands back floats for every number, so integer fields
## (version, offset_ms, note time) must accept any number with an integral
## value to survive a JSON round trip. Rejects non-numbers and fractions.
static func _is_int(value: Variant) -> bool:
	if typeof(value) == TYPE_INT:
		return true
	if typeof(value) == TYPE_FLOAT:
		return value == floor(value)
	return false


## True only when text is non-empty and contains just [a-z0-9_].
static func _is_valid_id(text: String) -> bool:
	if text.is_empty():
		return false
	for ch: String in text:
		var is_alnum: bool = (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9")
		if not is_alnum and ch != "_":
			return false
	return true