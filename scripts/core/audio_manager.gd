## AudioManager — Singleton for all audio playback.
## Wraps an AudioStreamPlayer and exposes a clean API for gameplay scripts.
class_name AudioManager extends Node

signal song_started(song_path: String)
signal song_finished
signal paused(changed: bool)

var _player: AudioStreamPlayer
var _current_stream: AudioStream
var _is_playing: bool = false

func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.bus = "Master"
	add_child(_player)
	_player.finished.connect(_on_player_finished)


# ── Playback ─────────────────────────────────────────────

func play_song(file_path: String) -> void:
	var stream = load(file_path) as AudioStream
	if stream == null:
		push_error("[AudioManager] Failed to load audio: " + file_path)
		return

	_current_stream = stream
	_player.stream = stream
	_player.play()
	_is_playing = true
	song_started.emit(file_path)


func pause() -> void:
	if _player and _player.playing:
		_player.stop()
		_is_playing = false
		paused.emit(false)


func resume() -> void:
	if _player and _current_stream:
		_player.play()
		_is_playing = true
		paused.emit(true)


func stop() -> void:
	if _player:
		_player.stop()
		_is_playing = false
	song_finished.emit()


func seek_to(time: float) -> void:
	if _player and _current_stream:
		var pos: float = time
		_player.play(pos)


# ── Position / State ─────────────────────────────────────

func get_time() -> float:
	if _player and _current_stream:
		return _player.get_playback_position()
	return 0.0


func get_duration() -> float:
	if _current_stream is AudioStreamOggVorbis:
		return _current_stream.length_sec
	elif _current_stream is AudioStreamWav:
		return _current_stream.length_sec
	return 0.0


func is_playing() -> bool:
	return _is_playing


# ── Volume ───────────────────────────────────────────────

func set_master_volume(db: float) -> void:
	_player.bus = "Master"
	_player.volume_db = db


func set_music_volume(db: float) -> void:
	_player.bus = "Music"
	_player.volume_db = db


func set_sfx_volume(db: float) -> void:
	# Reserved for future SFX players
	pass


# ── Internal ─────────────────────────────────────────────

func _on_player_finished() -> void:
	_is_playing = false
	song_finished.emit()
