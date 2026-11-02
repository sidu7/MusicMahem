## Song Browser — Lists all available songs (beatmaps).
## Player selects a song to play.
class_name SongBrowser extends Control

@onready var song_list: ItemList = $VBoxContainer/SongList
@onready var status_label: Label = $VBoxContainer/StatusLabel


var songs: Array[Dictionary] = []


func _ready() -> void:
	load_song_list()


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _on_upload_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/upload_wizard.tscn")


func _on_refresh_pressed() -> void:
	load_song_list()


func _on_song_selected(index: int) -> void:
	if index < 0 or index >= songs.size():
		return

	var beatmap_data = songs[index]
	var beatmap := Beatmap.from_json(beatmap_data["json"])
	if beatmap == null:
		push_error("[SongBrowser] Failed to load beatmap: " + beatmap_data["path"])
		return

	# Start gameplay with this beatmap
	var gameplay_scene := preload("res://scenes/gameplay.tscn")
	var gameplay = gameplay_scene.instantiate()
	gameplay.set_beatmap(beatmap)
	get_tree().root.add_child(gameplay)


# ── Song Loading ─────────────────────────────────────────

func load_song_list() -> void:
	songs.clear()
	song_list.clear()

	var beatmap_dir: String = "user://savegame/beatmaps/"
	if not DirAccess.dir_exists_absolute(beatmap_dir):
		DirAccess.make_dir_absolute(beatmap_dir)
		status_label.text = "No songs yet. Upload one!"
		return

	var dir = DirAccess.open(beatmap_dir)
	if dir == null:
		status_label.text = "Error reading beatmap directory."
		return

	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if file_name.ends_with(".json"):
			var beatmap_path: String = beatmap_dir + file_name
			var json_str: String = FileAccess.get_file_as_string(beatmap_path)
			if json_str != "":
				var beatmap := Beatmap.from_json(json_str)
				if beatmap != null:
					var diff_text: String = ["Easy", "Normal", "Hard", "Expert"][beatmap.difficulty]
					var display_text: String = "🎵 %s\n   %s — %d BPM — %s" % [
						beatmap.song_title,
						beatmap.artist,
						int(beatmap.bpm),
						diff_text,
					]
					songs.append({
						"path": beatmap_path,
						"json": beatmap.to_json(),
					})
					song_list.add_item(display_text)
		file_name = dir.get_next()

	status_label.text = "%d song(s) loaded" % songs.size()
