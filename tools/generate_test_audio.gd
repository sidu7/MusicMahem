## Test audio generator: 120 BPM click track (Phase 2 Task 8).
## Synthesizes a 60-second, 44.1 kHz mono 16-bit WAV with a click on every
## beat (0.5 s interval). The first click lands at 1000 ms so the song clock
## has a clean lead-in before the first beat; clicks span 1000–59500 ms
## (118 clicks total, the last one 500 ms before the file ends). Downbeats
## (every 4th click) are louder and higher pitched so chart alignment can be
## verified by ear and by eye.
##
## Writes the RIFF/WAVE container manually because ResourceSaver cannot
## serialize AudioStreamWAV to .wav outside the export pipeline.
##
## Usage: godot --headless --path . -s res://tools/generate_test_audio.gd

extends SceneTree

const BPM: int = 120
const SAMPLE_RATE: int = 44100
const DURATION_S: float = 60.0
const CLICK_S: float = 0.04
## First click offset (ms). Beats run from here to just before the end.
const FIRST_CLICK_MS: int = 1000
const OUTPUT_PATH: String = "res://assets/audio/test_120bpm.wav"


func _init() -> void:
	print("[generate_test_audio] Synthesizing %d BPM click track..." % BPM)
	var pcm: PackedByteArray = _synthesize_pcm()
	var err: int = _write_wav(OUTPUT_PATH, pcm)
	if err != OK:
		push_error("[generate_test_audio] Failed to write %s (error %d)" % [OUTPUT_PATH, err])
		quit(1)
		return

	# Read-back verification: the file must load as valid audio.
	var stream: AudioStreamWAV = AudioStreamWAV.load_from_file(OUTPUT_PATH)
	if stream == null:
		push_error("[generate_test_audio] Written file failed to load back as AudioStreamWAV")
		quit(1)
		return
	# Clicks strictly inside the file: the synth loop stops at total_samples,
	# so a click landing exactly at DURATION is never written.
	var beats: int = int((DURATION_S * 1000.0 - FIRST_CLICK_MS) / (60000.0 / BPM))
	print("[generate_test_audio] Wrote %s (%.1fs, %d Hz, mono 16-bit, %d clicks at %d–%d ms)" % [
		OUTPUT_PATH, stream.get_length(), SAMPLE_RATE, beats,
		FIRST_CLICK_MS, FIRST_CLICK_MS + (beats - 1) * int(60000 / BPM)])
	quit(0)


func _synthesize_pcm() -> PackedByteArray:
	var beat_interval_s: float = 60.0 / BPM  # 0.5 s at 120 BPM
	var total_samples: int = int(DURATION_S * float(SAMPLE_RATE))
	var click_samples: int = int(CLICK_S * float(SAMPLE_RATE))
	var beat_samples: int = int(beat_interval_s * float(SAMPLE_RATE))
	var first_click_samples: int = int(FIRST_CLICK_MS / 1000.0 * float(SAMPLE_RATE))

	# PackedByteArray.resize() zero-fills, so everything before the first
	# click and between clicks is silence.
	var data: PackedByteArray = PackedByteArray()
	data.resize(total_samples * 2)

	var pos: int = first_click_samples
	var beat_index: int = 0
	while pos < total_samples:
		var is_downbeat: bool = beat_index % 4 == 0
		var freq: float = 1200.0 if is_downbeat else 800.0
		var amp: float = 0.9 if is_downbeat else 0.5
		for i in click_samples:
			var target: int = pos + i
			if target >= total_samples:
				break
			var t: float = float(i) / float(SAMPLE_RATE)
			# Exponential decay envelope so each click has a sharp attack.
			var env: float = exp(-t * 60.0)
			var s: float = sin(TAU * freq * t) * amp * env
			var v: int = clampi(int(s * 32767.0), -32768, 32767)
			# Little-endian int16 PCM.
			data[target * 2] = v & 0xFF
			data[target * 2 + 1] = (v >> 8) & 0xFF
		pos += beat_samples
		beat_index += 1
	return data


func _write_wav(path: String, pcm: PackedByteArray) -> int:
	DirAccess.make_dir_recursive_absolute("res://assets/audio")
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()

	var data_len: int = pcm.size()
	var byte_rate: int = SAMPLE_RATE * 2  # mono, 16-bit

	# RIFF container header.
	file.store_buffer("RIFF".to_ascii_buffer())
	file.store_32(36 + data_len)
	file.store_buffer("WAVE".to_ascii_buffer())

	# fmt chunk: PCM, mono, 44100 Hz, 16-bit.
	file.store_buffer("fmt ".to_ascii_buffer())
	file.store_32(16)  # chunk size
	file.store_16(1)  # audio format: PCM
	file.store_16(1)  # channels: mono
	file.store_32(SAMPLE_RATE)
	file.store_32(byte_rate)
	file.store_16(2)  # block align
	file.store_16(16)  # bits per sample

	# data chunk.
	file.store_buffer("data".to_ascii_buffer())
	file.store_32(data_len)
	file.store_buffer(pcm)

	file.flush()
	file.close()
	return OK