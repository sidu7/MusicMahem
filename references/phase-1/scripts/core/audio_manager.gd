extends Node
"""Central audio playback control. Used as an AutoLoad singleton."""

# Signals
signal song_started(song_path: String)
signal song_finished
signal paused(changed: bool)

var _stream_player: AudioStreamPlayer
var _stream: AudioStream


func _ready() -> void:
	_stream_player = AudioStreamPlayer.new()
	add_child(_stream_player)
	_stream_player.bus = "Music"


# ΓöÇΓöÇ Playback ΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇ

func play_song(file_path: String) -> void:
	var stream = load(file_path) as AudioStream
	if stream == null:
		push_error("[AudioManager] Failed to load audio: " + file_path)
		return

	_stream = stream
	_stream_player.stream = _stream
	_stream_player.play()
	song_started.emit(file_path)


func pause() -> void:
	if _stream_player and _stream_player.playing:
		_stream_player.stream_paused = true
		paused.emit(true)


func resume() -> void:
	if _stream_player and _stream_player.stream_paused:
		_stream_player.stream_paused = false
		paused.emit(false)


func stop() -> void:
	_stream_player.stop()
	_stream = null
	song_finished.emit()


func seek_to(time: float) -> void:
	if _stream_player:
		_stream_player.seek(time)


# ΓöÇΓöÇ Position ΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇ

func get_time() -> float:
	if not _stream_player or not _stream_player.stream:
		return 0.0
	var pos_ms = _stream_player.get_playback_position()
	return pos_ms / 1000.0


func get_duration() -> float:
	if not _stream or not _stream is AudioStream:
		return 0.0
	return _stream.get_length()


func is_playing() -> bool:
	return _stream_player and _stream_player.playing


# ΓöÇΓöÇ Volume (dB) ΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇ

func set_master_volume(db: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), db)


func set_music_volume(db: float) -> void:
	var idx := AudioServer.get_bus_index("Music")
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, db)


func set_sfx_volume(db: float) -> void:
	var idx := AudioServer.get_bus_index("SFX")
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, db)
