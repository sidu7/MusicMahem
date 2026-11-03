extends Node
## AudioManager autoload — handles song playback for the game.


## Play a song from the given resource path.
func play_song(path: String) -> void:
	print("[AudioManager] Playing: %s" % path)


## Stop all audio.
func stop() -> void:
	print("[AudioManager] Stopped.")


## Check if a song is currently playing.
func is_playing() -> bool:
	return false
