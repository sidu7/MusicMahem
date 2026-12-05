extends Node
## AudioManager — AutoLoad singleton for song playback control,
## volume management, and timing synchronization.
##
## Uses an internal AudioStreamPlayer for BGM playback.
## Registered as AutoLoad in project.godot.


## Emitted when a song finishes playing.
signal song_finished()


## Internal audio stream player.
var _audio_player: AudioStreamPlayer

## Elapsed playback time in milliseconds.
var _elapsed_ms: float = 0.0

## Whether a song is currently loaded and playing.
var is_playing: bool = false


func _ready() -> void:
	# Create the audio stream player at runtime (no scene file).
	_audio_player = AudioStreamPlayer.new()
	_audio_player.name = "AudioStreamPlayer"
	add_child(_audio_player)
	_audio_player.owner = self
	
	# Connect to the player's finished signal.
	_audio_player.finished.connect(_on_audio_player_finished)
	_elapsed_ms = 0.0


func _process(delta: float) -> void:
	# Track elapsed time from the player's stream position.
	if not is_playing or _audio_player == null:
		return
	# Paused: clock freezes at the current position (contract: pause() halts the song clock).
	if _audio_player.stream_paused:
		return
	if _audio_player.is_playing():
		var pos_ms: float = _audio_player.get_playback_position() * 1000.0
		if pos_ms > _elapsed_ms:
			_elapsed_ms = pos_ms
			return
	# Position not advancing (headless dummy audio driver, or stream startup):
	# fall back to delta accumulation so the song clock stays monotonic.
	_elapsed_ms += delta * 1000.0


## Play a song from the given resource path.
## Supports OGG and WAV formats (Godot 4 default).
func play_song(path: String) -> void:
	# Load the audio stream.
	var stream: AudioStream = load(path)
	if stream == null:
		push_error("[AudioManager] Failed to load audio stream: %s" % path)
		return

	# Stop any currently playing song.
	stop()

	# Assign and play.
	_audio_player.stream = stream
	_audio_player.play()
	is_playing = true


## Stop playback and reset elapsed time to 0.
func stop() -> void:
	_audio_player.stop()
	is_playing = false
	_elapsed_ms = 0.0


## Pause playback (song clock freezes at the current position).
## The player stays "playing" so resume() continues from the same spot.
func pause() -> void:
	if _audio_player != null and _audio_player.stream != null:
		_audio_player.stream_paused = true


## Resume playback after pause().
func resume() -> void:
	if _audio_player != null:
		_audio_player.stream_paused = false


## Seek to the given position in milliseconds.
func seek_ms(ms: float) -> void:
	if _audio_player != null and _audio_player.stream != null:
		_audio_player.seek(ms / 1000.0)
		_elapsed_ms = ms


## Get the total duration of the loaded song in milliseconds.
## Returns 0.0 if no song is loaded.
func get_duration_ms() -> float:
	if _audio_player != null and _audio_player.stream != null:
		return _audio_player.stream.get_length() * 1000.0
	return 0.0


## Stop playback and emit the song_finished signal.
func _on_audio_player_finished() -> void:
	is_playing = false
	_elapsed_ms = 0.0
	song_finished.emit()


## Get the current elapsed playback time in milliseconds.
func get_elapsed_ms() -> float:
	return _elapsed_ms


## Set the music (BGM) volume in decibels.
## Range: -80.0 (silent) to 0.0 (original volume).
func set_music_volume(db: float) -> void:
	_audio_player.volume_db = db


## Get the current music volume in decibels.
func get_music_volume() -> float:
	return _audio_player.volume_db


## Set the SFX volume in decibels.
## (Reserved for future use — SFX players will use this bus.)
func set_sfx_volume(db: float) -> void:
	var bus_index: int = AudioServer.get_bus_index("SFX")
	if bus_index >= 0:
		AudioServer.set_bus_volume_db(bus_index, db)


## Get the current SFX volume in decibels.
func get_sfx_volume() -> float:
	var bus_index: int = AudioServer.get_bus_index("SFX")
	if bus_index >= 0:
		return AudioServer.get_bus_volume_db(bus_index)
	return 0.0
