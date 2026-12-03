# Task 7 — Hit SFX

> **Phase:** Phase 6 — Cat Theme & Polish  
> **Status:** ⬜ TODO  
> **Issue:** #99  
> **Branch:** `feature/p6-task7-hit-sfx`  
> **Depends on:** Phase 5, Phase 1 Task 10  
> **Blocks:** Task 8

## Goal

Play short left/right hit sounds and Perfect/Good/Miss chimes on the `SFX` bus with independent volume.

## Non-goals

- No external copyrighted SFX.
- No positional audio.

## Preconditions

- `AudioManager` has an `SFX` bus and a `play_sfx()` path.
- `assets/sfx/` exists.

## Files and Contracts

- `tools/generate_placeholder_sfx.gd` — synthesize WAV files.
- `assets/sfx/hit_left.wav`, `hit_right.wav`, `perfect.wav`, `good.wav`, `miss.wav`.
- `scripts/core/audio_manager.gd` — name-based SFX playback with cache.
- `scripts/gameplay/gameplay.gd` — trigger SFX.

Public API / data shape:

~~~
# AudioManager
const SFX_DIR: String = "res://assets/sfx/"
var _sfx_cache: Dictionary = {}

func play_sfx_by_name(sfx_name: String, volume_db: float = 0.0, pitch_scale: float = 1.0) -> void:
    if not _sfx_cache.has(sfx_name):
        var path: String = SFX_DIR + sfx_name + ".wav"
        if not ResourceLoader.exists(path):
            push_warning("Missing SFX: " + path)
            return
        _sfx_cache[sfx_name] = load(path)
    play_sfx(_sfx_cache[sfx_name], volume_db, pitch_scale)
~~~

## Implementation Steps

1. Write `generate_placeholder_sfx.gd` as a `SceneTree` script.
2. Generate 44.1 kHz, 16-bit, mono WAVs with a short attack and exponential decay: `hit_left` 220 Hz / 80 ms, `hit_right` 330 Hz / 80 ms, `perfect` 880 Hz / 120 ms, `good` 660 Hz / 100 ms, `miss` 110 Hz / 150 ms.
3. Use `AudioStreamWAV.new()` with `FORMAT_16_BITS`, set `mix_rate`, `stereo = false`, `data`, and call `save_to_wav(path)`.
4. Run the generator headless and confirm all five files exist.
5. Add `play_sfx_by_name()` to `AudioManager` with the cache above; route through the `SFX` bus.
6. In gameplay, play `hit_left`/`hit_right` on a successful hit and `perfect`/`good`/`miss` on judgment.
7. Respect `SaveManager.get_setting("sfx_volume_db", -6.0)` through the bus volume; do not set per-player volume to 0.
8. If a file is missing, warn once and continue; never crash.

## Acceptance Criteria

- [ ] All five SFX play on hits and judgments.
- [ ] Left and right sounds are distinguishable.
- [ ] The SFX bus volume slider changes loudness without affecting music.
- [ ] Missing files log a warning and do not crash.
- [ ] No more than one SFX player is leaked per hit.

## Verification

~~~
godot --headless --path . -s res://tools/generate_placeholder_sfx.gd
godot --headless --path . --check-only -s res://scripts/core/audio_manager.gd
godot --headless --path . --quit-after 300
~~~

## Pitfalls

- Do not put SFX on the `Music` bus.
- Do not call `load()` on a missing path; check `ResourceLoader.exists()`.
- Do not create a new `AudioStreamPlayer` per frame; `play_sfx()` must free it on `finished`.

## Handoff

Task 8 adds cat-specific sounds through the same API.
