# Task 10 — AudioManager

> **Phase:** Phase 1 — Core Gameplay  
> **Status:** 🟡 PARTIAL — playback integration and API gaps (R5)  
> **Issue:** #61  
> **Branch:** `feature/p1-task10-audio-manager`  
> **Depends on:** Task 1  
> **Blocks:** Task 3, Phase 3

## Goal

Provide a single autoload for song playback, pause/resume/seek, accurate elapsed time, volume control, and SFX playback.

## Non-goals

- No beat detection.
- No upload UI.

## Preconditions

- Task 1 buses exist.
- Read the audio section of `docs/00-project-contracts.md`.

## Files and Contracts

- `scripts/core/audio_manager.gd` — autoload `AudioManager`.
- `tools/generate_test_audio.gd` — optional test click track generator.

Public API / data shape:

~~~
extends Node

signal song_finished()
signal song_loaded(duration_ms: float)
signal playback_failed(message: String)

func play_song(path: String) -> bool
func stop() -> void
func pause() -> void
func resume() -> void
func seek_ms(ms: float) -> void
func get_elapsed_ms() -> float
func get_duration_ms() -> float
func is_playing() -> bool
func set_music_volume_db(db: float) -> void
func set_sfx_volume_db(db: float) -> void
func play_sfx(stream: AudioStream, volume_db: float = 0.0, pitch_scale: float = 1.0) -> void
~~~

## Implementation Steps

1. Create an internal `AudioStreamPlayer` on the `Music` bus in `_ready()`.
2. `play_song(path)`: choose loader by extension: `.wav` → `AudioStreamWAV.load_from_file`, `.ogg` → `AudioStreamOggVorbis.load_from_file`, `.mp3` → `AudioStreamMP3.load_from_file`; fall back to `load(path)`.
3. On failure, emit `playback_failed` and return false.
4. Track `_elapsed_ms` with playback position + `AudioServer.get_time_since_last_mix()` - `AudioServer.get_output_latency()`; clamp to ≥ 0.
5. Implement `pause()` / `resume()` with `stream_paused`; `seek_ms()` sets `_player.seek(ms/1000.0)`.
6. `get_duration_ms()` returns `_player.stream.get_length() * 1000.0`.
7. `play_sfx()` creates a temporary `AudioStreamPlayer` on `SFX`, plays, and frees on `finished`.
8. Wire `gameplay.gd` to call `play_song(audio_path)` and `stop()`; verify with a generated 120 BPM WAV.

## Acceptance Criteria

- [ ] WAV, OGG, and MP3 files load and play.
- [ ] `get_elapsed_ms()` advances smoothly and resets on stop.
- [ ] Pause/resume/seek work without desync.
- [ ] Music and SFX volumes are independent.
- [ ] Missing/invalid file emits `playback_failed` and does not crash.
- [ ] Gameplay uses AudioManager as the song clock.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/core/audio_manager.gd
godot --headless --path . -s res://tools/generate_test_audio.gd
godot --headless --path . --quit-after 600
~~~

## Pitfalls

- Do not use `load()` for `user://` WAV/OGG/MP3 files; use the stream-specific `load_from_file`.
- Do not use `get_playback_position()` alone; it lags the mix.
- Do not put SFX on the Music bus.

## Handoff

Phase 3 uses `play_song` for preview and `get_duration_ms` for chart length; Phase 5 adds pause menu wiring.
