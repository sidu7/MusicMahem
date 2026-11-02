# 03 — Core Audio System

## 03a — Audio Manager (`audio_manager.gd`)

### Purpose
Central control for all audio playback in the game. Wraps Godot's `AudioStreamPlayer` and provides a clean API for gameplay scripts.

### Responsibilities
1. Load and play user-uploaded audio files.
2. Provide accurate playback position (`get_time()`).
3. Play, pause, stop, seek operations.
4. Volume mixing (master, music, SFX).
5. Notify beat detector when a new song starts.

### File Paths
- Script: `scripts/core/audio_manager.gd`
- Node: Used in `gameplay.tscn` and `beatmap_editor.tscn` as a singleton (AutoLoad) or scene child.

### API

```gdscript
class_name AudioManager extends Node

# Signals
signal song_started(song_path: String)
signal song_finished
signal paused(changed: bool)

# Playback
func play_song(file_path: String) -> void
func pause() -> void
func resume() -> void
func stop() -> void
func seek_to(time: float) -> void

# Position
func get_time() -> float          # Current playback time in seconds
func get_duration() -> float      # Total song duration in seconds
func is_playing() -> bool

# Volume
func set_master_volume(db: float) -> void
func set_music_volume(db: float) -> void
func set_sfx_volume(db: float) -> void
```

### Implementation Notes
- Use `AudioStreamPlayer` for music playback.
- Use `AudioStreamPlayer2D` or separate players for hit SFX (future).
- Store the `AudioStream` in a variable to avoid re-loading.
- Support formats: `.mp3`, `.ogg`, `.wav`, `.flac` (Godot 4.3+ supports all natively).
- For `.mp3` and `.flac`, Godot 4 needs the appropriate decoders — ensure the export preset includes them, or transcode to `.ogg` on upload.

---

## 03b — Beat Detector (`beat_detector.gd`)

### Purpose
Analyzes an uploaded audio file, detects beats, estimates BPM, and produces a list of beat timestamps for chart generation.

### File Paths
- Script: `scripts/core/beat_detector.gd`

### Algorithm: Spectral Flux Onset Detection

```
1. Decode audio to PCM samples (44100 Hz, mono mixdown).
2. Compute Short-Time Fourier Transform (STFT) in overlapping windows.
   - Window size: 1024 samples
   - Hop size: 512 samples
3. Compute spectral flux (difference between consecutive spectra).
4. Find peaks in the flux envelope → these are onset candidates.
5. Apply a minimum onset interval (derived from max reasonable BPM ~200).
6. Cluster onset intervals to estimate BPM.
7. Quantize onsets to the nearest beat grid position.
8. Return: { bpm: float, beat_times: Array[float] }
```

### API

```gdscript
class_name BeatDetector extends RefCounted

enum DetectionState { IDLE, DETECTING, DONE, ERROR }

var state: DetectionState = DetectionState.IDLE
var result: Dictionary = {}   # { bpm, beat_times, duration }
var error_message: String = ""

func analyze(audio_data: PackedFloat32Array, sample_rate: int) -> void
# Runs detection on the main thread. For long files, use WorkerThreadPool.

func start_background_analysis(file_path: String, callback: Callable) -> void
# Uses WorkerThreadPool to avoid freezing the UI.
```

### Threading Strategy
- Beat detection is CPU-intensive. Use `WorkerThreadPool.add_task()` to run it in a background thread.
- The upload wizard's `AnalyzeButton` triggers the background task.
- A `ProgressBar` updates as detection progresses (if we chunk the work).
- On completion, the result is passed to the beatmap generator and the editor opens.

### Fallback Behavior
- If detection fails (corrupted file, unsupported format), show an error and let the user retry.
- If BPM detection is unreliable, default to 120 BPM and let the user adjust in the editor.
- The beatmap editor allows manual beat adjustment.

---

## 03c — Audio Data Pipeline

```
User uploads file (.mp3/.ogg/.wav/.flac)
         │
         ▼
AudioServer decodes → AudioStream (runtime)
         │
         ▼
Read raw PCM samples via AudioServer buses
         │
         ▼
Pass samples to BeatDetector
         │
         ▼
BeatDetector returns { bpm, beat_times[] }
         │
         ▼
BeatmapGenerator creates chart based on difficulty
         │
         ▼
Chart saved as JSON in savegame/beatmaps/
```

### Reading PCM Samples
Godot doesn't expose raw PCM directly from `AudioStreamWav`. Two approaches:

1. **Use Godot's `AudioFrame` buffers** (preferred, but limited).
2. **Extract from file directly** using a lightweight decoder library or by converting on upload to `.ogg` and reading raw frames.

For Phase 1, a simpler approach is viable:
- Read the file using `FileAccess`.
- If it's a `.wav`, parse the header and extract samples directly.
- If it's `.mp3`/`.flac`, transcode to `.wav` using `ffmpeg` (optional dependency) or skip beat detection and rely on manual editing.

**Phase 2 recommendation**: Ship with a bundled `ffmpeg` binary and transcode uploaded files to `.wav` for analysis, keeping the result `.ogg` for playback.
