# 00 — Project Contracts (Single Source of Truth)

This document defines the interfaces, file paths, data formats, and timing rules that every task plan depends on. If a task doc conflicts with this file, **this file wins**. If the code conflicts with this file, the code is wrong until a human approves a contract change.

Read this file before starting any task. Do not invent alternate names, paths, or formats.

---

## 1. Engine and Tooling

| Item | Value |
|------|-------|
| Engine | Godot **4.7.2 stable** (GDScript 2.0) |
| Project root | `D:\Projects\MusicMahem` |
| Main scene (Phase 1–4) | `res://scenes/gameplay.tscn` |
| Main scene (Phase 5+) | `res://scenes/main_menu.tscn` |
| Base resolution | `1280 × 720` |
| Stretch mode | `canvas_items`, aspect `keep` |
| Renderer (desktop) | Forward+ |
| Renderer (Android) | Mobile or Compatibility (decide in Phase 6) |

### Required commands

Run from the project root:

~~~powershell
# Parse-check one script
godot --headless --path . --check-only -s res://scripts/core/scoring_system.gd

# Run the project for a bounded number of frames
godot --headless --path . --quit-after 180

# Rebuild a scene from its builder (never hand-edit complex .tscn files)
godot --headless --path . -s res://tools/builders/gameplay_builder.gd
~~~

A task is not complete until the relevant commands run with **no parse errors and no runtime errors** in the output.

---

## 2. Directory Layout

~~~
res://
├── assets/
│   ├── audio/                 # test songs and generated click tracks
│   ├── fonts/
│   ├── images/
│   └── sfx/
├── beatmaps/                  # committed example beatmaps (optional)
├── docs/
│   ├── 00-project-contracts.md
│   ├── implementation-phases.md
│   ├── 01-phase-1-core-gameplay/
│   ├── 02-phase-2-two-zone-polish/
│   ├── 03-phase-3-audio-upload-autcharting/
│   ├── 04-phase-4-beatmap-editor/
│   ├── 05-phase-5-menu-system-persistence/
│   └── 06-phase-6-cat-theme-polish/
├── scenes/
├── scripts/
│   ├── core/                  # autoloads and shared classes
│   ├── gameplay/              # gameplay-only scripts
│   ├── audio/                 # beat detection and chart generation
│   └── ui/                    # HUD, menus, editor UI
├── tools/
│   ├── builders/              # programmatic .tscn builders
│   ├── generate_test_audio.gd
│   └── validate_project.gd
└── project.godot
~~~

**Rule:** game code goes under `scripts/`; editor/build tools go under `tools/`. Do not put runtime scripts in `tools/`.

---

## 3. Autoloads (order matters)

| Name | Path | Added in | Responsibility |
|------|------|----------|----------------|
| `AudioManager` | `res://scripts/core/audio_manager.gd` | Phase 1 | Song playback, pause/seek, elapsed time, volumes, SFX |
| `InputManager` | `res://scripts/core/input_manager.gd` | Phase 1 | Keyboard/touch hit requests |
| `ScoringSystem` | `res://scripts/core/scoring_system.gd` | Phase 1 | Score, combo, accuracy, judgments |
| `GameSession` | `res://scripts/core/game_session.gd` | Phase 3 | Selected/pending beatmap and last results |
| `SaveManager` | `res://scripts/core/save_manager.gd` | Phase 5 | Settings and high-score persistence |

Autoload names are **exact**. Access them as `AudioManager`, `InputManager`, `ScoringSystem`, `GameSession`, `SaveManager`. Do not use `get_node("/root/...")` when the autoload name is available.

---

## 4. Shared Constants

Create `res://scripts/core/game_constants.gd`:

~~~gdscript
class_name GameConstants
extends RefCounted

const VIEWPORT_SIZE: Vector2 = Vector2(1280.0, 720.0)

# Gameplay layout (world coordinates, not screen-relative).
const HIT_ZONE_X: float = 280.0
const HIT_ZONE_Y: float = 360.0
const HIT_ZONE_POSITION: Vector2 = Vector2(HIT_ZONE_X, HIT_ZONE_Y)
const NOTE_SPAWN_X: float = 1100.0
const NOTE_LANE_Y: float = 360.0
const NOTE_SPEED: float = 420.0

# Timing windows in milliseconds.
const PERFECT_WINDOW_MS: float = 45.0
const GOOD_WINDOW_MS: float = 120.0
const MISS_WINDOW_MS: float = 180.0

# Score values.
const PERFECT_SCORE: int = 300
const GOOD_SCORE: int = 100

# Song start grace period before the first note can be judged.
const SONG_START_DELAY_MS: float = 1000.0
~~~

Rules:
- All timing values are **milliseconds** unless a name ends in `_px` or `_seconds`.
- All chart times are **integer milliseconds from the start of the audio**.
- All note positions are computed from chart time, never accumulated with `delta`.
- Do not duplicate these constants in other scripts; import `GameConstants`.

---

## 5. Timing Model (critical)

The song clock is the only clock:

~~~gdscript
func get_song_time_ms() -> float:
    if AudioManager.is_playing():
        return AudioManager.get_elapsed_ms()
    return float(Time.get_ticks_msec()) - _fallback_start_ms
~~~

### Note position

~~~gdscript
func update_position(song_time_ms: float) -> void:
    var delta_ms: float = chart_time_ms - song_time_ms
    position.x = GameConstants.HIT_ZONE_X + (delta_ms / 1000.0) * note_speed
    position.y = GameConstants.NOTE_LANE_Y
~~~

- `chart_time_ms` is when the note must reach the hit zone.
- Spawn when `position.x <= GameConstants.NOTE_SPAWN_X`.
- Auto-miss when `song_time_ms > chart_time_ms + GameConstants.MISS_WINDOW_MS`.
- Never move notes with `position.x -= speed * delta`; that drifts against audio.

### Hit evaluation

On a hit request for `side`:

1. Find all active notes with `note.side == side` and `not note.is_hit` and `not note.is_missed`.
2. Compute `abs(note.chart_time_ms - song_time_ms)`.
3. Keep the note with the **smallest** delta.
4. If the smallest delta is `<= GameConstants.GOOD_WINDOW_MS`, hit that note.
5. Otherwise ignore the input (no penalty, no combo break).
6. Quality: `delta <= PERFECT_WINDOW_MS` → `"perfect"`, else `"good"`.

Wrong-side input must never consume or block a correct-side note.

---

## 6. Note Lifecycle

`res://scripts/gameplay/note_base.gd`:

~~~gdscript
class_name NoteBase
extends Node2D

signal hit_emitted(note: NoteBase)
signal miss_emitted(note: NoteBase)

@export var side: String = "left"          # "left" | "right"
@export var chart_time_ms: float = 0.0
@export var note_speed: float = GameConstants.NOTE_SPEED

var is_hit: bool = false
var is_missed: bool = false

func setup(p_side: String, p_time_ms: float, p_speed: float) -> void
func update_position(song_time_ms: float) -> void
func timing_delta_ms(song_time_ms: float) -> float
func mark_hit() -> void      # sets is_hit, emits hit_emitted(self), queue_free()
func mark_miss() -> void     # sets is_missed, emits miss_emitted(self), queue_free()
~~~

- `mark_hit()` and `mark_miss()` must be idempotent.
- The gameplay controller owns scoring; the note only reports what happened.
- Do not put input handling inside the note.

---

## 7. Judgments and Scoring

`res://scripts/core/scoring_system.gd`:

~~~gdscript
signal score_changed(new_score: int)
signal combo_changed(new_combo: int)
signal max_combo_reached(max_combo: int)
signal judgment_emitted(kind: String)   # "perfect" | "good" | "miss"

var score: int = 0
var combo: int = 0
var max_combo: int = 0

func reset() -> void
func perfect_hit() -> void
func good_hit() -> void
func miss() -> void
func get_accuracy() -> float
func get_results() -> Dictionary
func get_rank() -> String
~~~

Rules:
- First successful hit sets `combo = 1`. Never use `if combo > 0` before incrementing.
- Any successful hit increments combo and updates `max_combo`.
- A miss sets `combo = 0`.
- `perfect_hit()` / `good_hit()` / `miss()` emit `judgment_emitted(...)`.
- Accuracy = `(perfects * 300 + goods * 100) / ((perfects + goods + misses) * 300)`, clamped to `0.0..1.0`.
- `get_results()` returns:
  ~~~gdscript
  {
      "score": int,
      "combo": int,
      "max_combo": int,
      "perfects": int,
      "goods": int,
      "misses": int,
      "accuracy": float,   # 0.0..1.0
      "rank": String,      # "S" | "A" | "B" | "C" | "D"
  }
  ~~~
- Rank thresholds: S ≥ 0.95, A ≥ 0.80, B ≥ 0.65, C ≥ 0.50, D < 0.50.

`judgment.gd` must connect to `ScoringSystem.judgment_emitted`. Do **not** try to connect to `ScoringSystem.perfect_hit`; that is a method, not a signal.

---

## 8. Beatmap JSON Schema (v1)

Every saved chart is one JSON object:

~~~json
{
  "version": 1,
  "id": "song_slug",
  "title": "Song Name",
  "artist": "Unknown",
  "audio_path": "user://songs/song_slug.wav",
  "bpm": 120.0,
  "offset_ms": 0,
  "difficulty": "Normal",
  "notes": [
    {"time": 1000, "side": "left"},
    {"time": 1500, "side": "right"}
  ]
}
~~~

Validation rules:
- `version == 1`.
- `id` matches `^[a-z0-9_]+$` and is non-empty.
- `title` is non-empty.
- `audio_path` starts with `res://` or `user://` and ends in `.wav`, `.ogg`, or `.mp3`.
- `bpm > 0`.
- `offset_ms >= 0`.
- `difficulty` is exactly `"Easy"`, `"Normal"`, `"Hard"`, or `"Expert"`.
- `notes` is a non-empty array, sorted by `time`.
- Each note has integer `time >= 0` and `side` in `{"left", "right"}`.
- Duplicate `(time, side)` pairs are invalid. Same `time` with different sides is a valid double note.

File path: `user://beatmaps/<id>_<difficulty_lowercase>.json`.

---

## 9. Save Data Schemas

### Settings: `user://settings.json`

~~~json
{
  "version": 1,
  "left_keycode": 68,
  "right_keycode": 75,
  "scroll_speed": 1.0,
  "music_volume_db": -10.0,
  "sfx_volume_db": -6.0,
  "cat_sfx_enabled": true
}
~~~

- Keycodes are `InputEventKey.physical_keycode` values.
- Defaults: D = 68, K = 75, scroll 1.0, music -10 dB, SFX -6 dB, cat SFX on.

### Scores: `user://scores.json`

~~~json
{
  "version": 1,
  "scores": {
    "song_slug_normal": {
      "score": 12340,
      "max_combo": 42,
      "accuracy": 0.923,
      "perfects": 30,
      "goods": 5,
      "misses": 2,
      "date_unix": 1760000000
    }
  }
}
~~~

Score key: `<beatmap.id>_<difficulty_lowercase>`.

---

## 10. Scene Layout

### Gameplay: `res://scenes/gameplay.tscn`

~~~
Gameplay (Node2D, gameplay.gd, group "gameplay")
├── Background (ColorRect, full viewport)
├── LaneContainer (Node2D)
│   ├── LaneBackground (ColorRect)
│   ├── LaneTopBorder (ColorRect)
│   ├── LaneBottomBorder (ColorRect)
│   └── LaneRightBorder (ColorRect)
├── CaptureWindow (Node2D) at (280, 360)
│   ├── CaptureFrame (ColorRect)
│   └── CaptureInner (ColorRect)
├── Drum (drum.tscn) at (280, 360)
├── NoteContainer (Node2D)
├── Effects (Node2D)
└── UILayer (CanvasLayer)
    ├── HUD (hud.tscn)
    └── Judgment (judgment.tscn)
~~~

- The root must have `gameplay.gd` attached and be in the `"gameplay"` group.
- `Drum`, `NoteContainer`, and `Effects` must be direct children of the root.
- HUD and Judgment are instanced scenes inside `UILayer`.
- The hit zone is `(280, 360)`. Do not hardcode a different drum or hit-zone position.
- Notes render above the lane and drum; HUD renders above everything.

### HUD: `res://scenes/hud.tscn`

~~~
HUD (CanvasLayer, hud.gd)
├── ScoreLabel (Label, top-right, font size 24)
├── ComboLabel (Label, center, font size 48, hidden at 0)
└── AccuracyLabel (Label, top-left, font size 20)
~~~

### Judgment: `res://scenes/judgment.tscn`

~~~
Judgment (CanvasLayer, judgment.gd)
└── JudgmentLabel (Label, anchored center, offset around (0, -100), font size 36)
~~~

---

## 11. Scene Builder Rules

Complex `.tscn` files are generated, not hand-written.

1. Builder lives at `res://tools/builders/<scene_name>_builder.gd`.
2. It extends `SceneTree`.
3. Build nodes in code.
4. For **every** node added to the packed scene, set `node.owner = root` (the scene root being packed). For instanced scenes, set `instance.owner = root`.
5. `var packed := PackedScene.new(); packed.pack(root); ResourceSaver.save(packed, "res://scenes/<scene_name>.tscn")`.
6. Run headless and verify the saved scene contains the script, children, and instanced scenes.

Do not set `owner` to an intermediate `CanvasLayer` or container; those nodes will not be serialized.

Small, one-line property edits to an existing `.tscn` are allowed only if UIDs and parent paths stay unchanged.

---

## 12. Input Actions

Use InputMap actions, not raw keycodes, in gameplay code:

| Action | Default keys | Used by |
|--------|--------------|---------|
| `left_action` | D, Left arrow | InputManager |
| `right_action` | K, Right arrow | InputManager |
| `pause_action` | Escape | Gameplay / PauseMenu |
| `ui_accept` | Enter, Space | Menus |
| `ui_cancel` | Escape | Menus |

- `InputManager` listens to `left_action` / `right_action`.
- Settings changes replace the events on these actions.
- Never hardcode `KEY_D` / `KEY_K` outside the default action setup.

---

## 13. Audio

### Buses

`default_bus_layout.tres` must contain:

| Bus | Purpose |
|-----|---------|
| `Master` | Final output |
| `Music` | Song playback |
| `SFX` | Hit sounds, UI sounds, cat sounds |

`AudioManager` uses the `Music` bus. SFX players use the `SFX` bus.

### Supported formats

| Format | Playback | Beat analysis |
|--------|----------|---------------|
| WAV | Yes (`AudioStreamWAV.load_from_file`) | Yes (required baseline) |
| OGG | Yes (`AudioStreamOggVorbis.load_from_file`) | Only after conversion to WAV |
| MP3 | Yes (`AudioStreamMP3.load_from_file`) | Only after conversion to WAV |

Do not claim runtime OGG/MP3 sample decoding. Godot 4.7 does not expose PCM samples for those streams. For uploads, WAV is the required analysis format; OGG/MP3 may be converted with `ffmpeg` when available.

### Elapsed time

~~~gdscript
func get_elapsed_ms() -> float:
    if not _player.playing:
        return _elapsed_ms
    var pos: float = _player.get_playback_position()
    pos += AudioServer.get_time_since_last_mix()
    pos -= AudioServer.get_output_latency()
    return maxf(0.0, pos * 1000.0)
~~~

---

## 14. Verification Checklist

Every task must run:

~~~powershell
godot --headless --path . --check-only -s <each changed .gd file>
godot --headless --path . --quit-after 180
~~~

For scene tasks, also run the builder and confirm the saved scene:

~~~powershell
godot --headless --path . -s res://tools/builders/<scene>_builder.gd
~~~

Expected output: no `SCRIPT ERROR`, no `ERROR:`, no `Parse Error`, no null-instance messages. A clean engine banner alone is not proof that gameplay ran; verify that expected `print()` lines appear or add a headless smoke test.

---

## 15. Known Deviations & Resolution Log

### Phase 1 audit (2026-11-28): all 10 defects FIXED — verified 2026-12-05

Evidence: `godot --headless --path . -s res://tools/validate_project.gd` → **PASS, 53/53 checks**; full headless playthrough → 30/30 notes spawned, 30 auto-misses, `[Gameplay] Game finished. Results: {...}` printed, zero `SCRIPT ERROR` / `ERROR:` / warnings; windowed MCP run identical.

1. ~~`scenes/gameplay.tscn` root has no `gameplay.gd`; HUD/Judgment not instanced~~ → rebuilt from `tools/builders/gameplay_builder.gd` (root script, `Drum` at `(280, 360)`, `NoteContainer`, `Effects`, `UILayer/HUD`, `UILayer/Judgment`; `owner = root` everywhere; `"gameplay"` group added at runtime in `_ready()`).
2. ~~`gameplay.gd` never calls `AudioManager.play_song()`~~ → `play_song()` on start, `stop()` on finish, `pause()`/`resume()` via `pause_action`.
3. ~~`_determine_hit_quality()` indexes `_active_notes` with a chart index~~ → quality computed from the actual timing delta.
4. ~~`evaluate_hit()` breaks on the first in-range note even if the side is wrong~~ → filters by side first, then smallest timing delta.
5. ~~First hit leaves combo at 0~~ → first hit sets `combo = 1`; misses reset to 0.
6. ~~`judgment.gd` connects to methods as signals~~ → connects only to `judgment_emitted`.
7. ~~Drum colors reversed~~ → left = red `Color(0.90, 0.20, 0.20)`, right = blue `Color(0.20, 0.40, 0.90)`.
8. ~~Drum at `(640, 600)`~~ → `(280, 360)` = `GameConstants.HIT_ZONE_POSITION`.
9. ~~`_active_notes` never pruned~~ → freed/processed notes removed safely.
10. ~~HUD combo label / judgment label not centered~~ → anchored center.

### Implementation notes (added 2026-12-05)

1. **Headless song clock:** the headless dummy audio driver can keep `is_playing()` true while `get_playback_position()` freezes. `AudioManager._process()` freezes the clock only when `stream_paused`, adopts the playback position whenever it advances, and otherwise falls back to delta accumulation (`_elapsed_ms += delta * 1000.0`) so the clock stays monotonic. The §13 `get_elapsed_ms()` reference remains the authoritative formula for real-audio playback.
2. **WAV import:** freshly written `.wav` files are invisible to `ResourceLoader.load()` in headless mode until imported. Run `godot --headless --path . --import` after generating new audio assets (e.g. `tools/generate_test_audio.gd`).
3. **Scene naming:** the note scene is `scenes/note_base.tscn`; the contract pins only the script path `res://scripts/gameplay/note_base.gd`, so this is not a contract deviation.
