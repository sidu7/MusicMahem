# Task 1 — Beatmap Editor Core

> **Phase:** Phase 4 — Beatmap Editor  
> **Status:** ✅ DONE  
> **Issue:** #77  
> **Branch:** `feature/p4-task1-editor-core`  
> **Depends on:** Phase 3 complete  
> **Blocks:** Tasks 2–9

## Goal

Create the editor scene and controller that owns the `Beatmap`, plays its audio, tracks the playhead, and exposes add/delete/move/save/undo operations to the UI.

## Non-goals

- No timeline drawing in this task; Task 2.
- No beat detection; reuse the cached beats from Phase 3.
- No multi-chart tabs; one beatmap per editor session.

## Preconditions

- `scripts/core/beatmap.gd` exists and passes its tests.
- `GameSession.pending_beatmap` is set by the upload wizard.
- Read the Phase 4 README data flow and timeline math.

## Files and Contracts

- `scenes/beatmap_editor.tscn` — built by `tools/builders/beatmap_editor_builder.gd`.
- `scripts/ui/beatmap_editor.gd` — `extends Control`.
- `tools/builders/beatmap_editor_builder.gd` — `extends SceneTree`.

Public API / data shape:

~~~
extends Control

signal beatmap_changed()
signal playhead_changed(time_ms: float)
signal save_completed(path: String)
signal save_failed(message: String)

var beatmap: Beatmap = null
var beats_ms: Array[int] = []
var playhead_ms: float = 0.0

@onready var audio_player: AudioStreamPlayer = $AudioPlayer
@onready var timeline: Control = $TimelinePanel/TimelineControl

func load_beatmap(p_beatmap: Beatmap, p_beats: Array) -> void
func play() -> void
func pause() -> void
func stop() -> void
func seek_ms(time_ms: float) -> void
func add_note(side: String, time_ms: float) -> bool
func delete_note(index: int) -> bool
func move_note(index: int, new_time_ms: float) -> bool
func undo() -> void
func save() -> void
~~~

## Implementation Steps

1. Build the scene with `tools/builders/beatmap_editor_builder.gd` using the node tree below; set `owner = root` for every node.
2. Add an `AudioStreamPlayer` named `AudioPlayer`; set its `bus` to `Music`.
3. In `_ready()`, read `GameSession.pending_beatmap`. If it is null, load `GameSession.selected_beatmap`. If both are null, show an error dialog and disable editing controls.
4. `load_beatmap()` stores the beatmap, calls `beatmap.sort_notes()`, and loads `beatmap.audio_path` by extension: `.wav` → `AudioStreamWAV.load_from_file()`, `.ogg` → `AudioStreamOggVorbis.load_from_file()`, `.mp3` → `AudioStreamMP3.load_from_file()`. Assign the result to `audio_player.stream`. If loading fails, show an error and keep the timeline editable without audio. Then call `timeline.set_data(beatmap.notes, beats_ms, beatmap.duration_ms())`.
5. Track the playhead from `audio_player.get_playback_position() * 1000.0` while playing; when stopped, keep the last seek value.
6. Every mutation calls `push_undo()` first, then updates `beatmap.notes`, re-sorts, refreshes the timeline, and emits `beatmap_changed`.
7. `save()` calls `beatmap.save_to_file("user://beatmaps/%s_%s.json" % [beatmap.id, beatmap.difficulty.to_lower()])` and emits `save_completed` or `save_failed`.
8. Free the audio stream and disconnect signals in `_exit_tree()`.

## Acceptance Criteria

- [x] Opening the editor with a pending beatmap shows its title, difficulty, and note count. *(Suite case (a): `InfoLabel` reads "Editor Test — Normal — 3 notes" after adoption; `GameSession.pending_beatmap` is consumed exactly once; `beatmap_changed` fires once; the beat grid spans duration + 5 s tail (17 beats at 120 bpm) and the seek slider max equals `duration_ms`.)*
- [x] Play/pause/stop/seek move the playhead and keep it within `0..duration_ms`. *(Suite case (b): playhead advances while playing, freezes on pause, resumes on play, `stop()` keeps the last value, `seek_ms(-100)` clamps to 0 and `seek_ms(999999)` clamps to `duration_ms` (3000.0); `playhead_changed` fires throughout.)*
- [x] `add_note`, `delete_note`, and `move_note` return false on invalid input instead of crashing. *(Suite case (c): unknown side, negative/NaN time, out-of-range index, duplicate `(time, side)`, and move-onto-another-note collisions all return false with the notes array unchanged; valid operations keep the array sorted and emit `beatmap_changed` exactly once each; moving onto a note's own position is not a collision.)*
- [x] Saving writes a valid JSON file that `Beatmap.load_from_file()` can read. *(Suite case (e): the round-trip writes `user://beatmaps/editor_test_normal.json`, emits `save_completed` with the path, points `GameSession.selected_beatmap` at the chart, and the file reloads via `Beatmap.load_from_file()` with error 0, passing validation with matching data; an invalid chart (`bpm = 0`) emits `save_failed` explaining the validation problem and writes no file.)*
- [x] No beatmap loaded → the editor shows an error and does not crash. *(Suite case (f): with no pending/selected beatmap the error dialog explains the missing beatmap, `is_editing` stays false, every editing control is disabled, and every mutation/transport call is a safe no-op; `save()` with a null beatmap emits `save_failed` without crashing.)*

## Completion Notes (2026-12-31)

- **Implementation:** `scripts/ui/beatmap_editor.gd` (`extends Control`) with exactly the task doc's API: signals `beatmap_changed()`, `playhead_changed(time_ms)`, `save_completed(path)`, `save_failed(message)`; vars `beatmap`, `beats_ms: Array[int]`, `playhead_ms`; methods `load_beatmap()`, `play()`, `pause()`, `stop()`, `seek_ms()`, `add_note()`, `delete_note()`, `move_note()`, `push_undo()`, `undo()`, `save()`. `Beatmap` is referenced through `const BeatmapScript := preload("res://scripts/core/beatmap.gd")` because the global class cache only registers `GameConstants`/`NoteBase`. The scene `scenes/beatmap_editor.tscn` is built by `tools/builders/beatmap_editor_builder.gd`: root `BeatmapEditor (Control)` with `Background`, `AudioPlayer` (bus `Music`), `InfoLabel`, `TimelinePanel/TimelineControl` (script-less until Task 2), `TransportBar` (Play/Pause/Stop + `SeekSlider` with a `_syncing_slider` guard), `BottomBar` (Save/Cancel), `ErrorDialog` — 14 descendant nodes, every one with `owner = root`.
- **Beat source:** `GameSession.last_results` is never populated in Phase 3, so `beats_ms` is derived as the grid `offset_ms + n * 60000.0/bpm` over `duration_ms()` plus a 5 s scroll tail (120 bpm / 3 s fixture → 17 beats, asserted in case (a)); `bpm <= 0` falls back to 120.0 and the loop is capped at 100000 iterations.
- **Adoption & error state:** `_ready()` consumes `GameSession.pending_beatmap`, falling back to `selected_beatmap`; when both are null the error dialog explains the missing beatmap, editing controls are disabled, and every mutation/transport call is a safe no-op (case (f)). `Cancel` returns to the upload wizard when the editor is the current scene — guarded with a `current_scene == self and ResourceLoader.exists(...)` check so frozen headless suites that instantiate the editor without a scene transition stay green.
- **Mutations:** every mutation calls `push_undo()` first (snapshot stack per the Phase 4 README: deep-copied notes, capped at 50), validates (unknown side via `BeatmapScript.VALID_SIDES`, negative/non-finite time, out-of-range index, duplicate `(time, side)`; `move_note` compares against *other* notes so moving onto its own position is not a collision), re-sorts via `beatmap.sort_notes()`, refreshes the info label and timeline, and emits `beatmap_changed` exactly once (cases (c)–(d)). `load_beatmap()` clears the undo stack.
- **Transport details:** `seek_ms()` clamps to `0..duration_ms` and uses the single-argument `AudioStreamPlayer.seek()` plus explicit re-pause pattern from `audio_manager.gd:93` — Godot 4.7.2's `seek()` accepts at most one argument, so the two-arg `keep_paused` form is a parse error. `play()` resumes from the paused position, restarts at 0 when the playhead sits at the end, and falls back to the `_process` delta when no stream is loaded (editing without audio stays possible). Natural stream end clamps the playhead to `duration_ms`.
- **Save:** validates first, then writes `user://beatmaps/<id>_<difficulty_lowercase>.json`, sets `GameSession.selected_beatmap = beatmap`, and emits `save_completed`/`save_failed` (case (e) round-trips through `Beatmap.load_from_file()`). An invalid chart never writes a file and never emits `save_completed`.
- **Teardown:** `_exit_tree()` stops the player, nulls the stream, disconnects signals, and frees it — the editor never leaks audio resources it created.
- **Intentional ERROR lines in the suite (3, all documented):** the invalid-save case, the no-beatmap dialog case, and `save()` with a null beatmap log through `_show_error()`'s `push_error` (`beatmap_editor.gd:471`) — the same convention as the wizard's error dialog. No other `ERROR:`/`SCRIPT ERROR`/`Parse Error` lines appear.
- **Headless leak warning = dummy-driver artifact (investigated with 6 probes, no code change):** the `ObjectDB instances were leaked at exit` warning is caused by the headless dummy audio driver, not game code. The dummy mixer only removes *naturally finished* playbacks; a stopped player's playback is never reclaimed even after `stop()` + frames + `queue_free()`, and players explicitly freed before shutdown leave dangling mixer references, while players alive at exit teardown are flushed correctly (this is why the gameplay `test_real_audio` run is clean, and why `stop()`-then-quit in a probe was clean while `queue_free()`-then-quit leaked). The editor's release path is provably correct, and the identical `WARNING: 2 ObjectDB instances were leaked at exit` + `ERROR: 1 resources still in use at exit` pair reproduces on the `origin/main` baseline `--quit-after 180` run (documented in the Phase 3 Task 6/7 completion notes).
- **Runtime verification (all runs clean of `SCRIPT ERROR`/`Parse Error`):**
  - `godot --headless --path . -s res://tools/builders/beatmap_editor_builder.gd` → builds `scenes/beatmap_editor.tscn`; the saved file contains the root script, all 14 descendant nodes, and the `owner` chain.
  - `godot --headless --path . res://tools/tests/test_beatmap_editor_logic.tscn` → **72/72 checks, ALL TESTS PASSED** (cases (a)–(f) plus helpers), with exactly the 3 documented intentional ERROR lines.
  - `godot --headless --path . res://tools/tests/test_upload_wizard_logic.tscn` → 75/75 (regression; the wizard's editor hand-off now opens the built scene).
  - `godot --headless --path . res://tools/tests/test_upload_wizard.tscn` → 54/54 (frozen wizard scene suite re-run green, zero ObjectDB warnings).
  - `godot --headless --path . --quit-after 180` → gameplay proof prints (`[Gameplay] Starting song...`, `chart_size=118`, notes spawned); exit diagnostics identical to the `origin/main` baseline.
  - `--check-only -s` is clean for the suite and its builder; `beatmap_editor.gd`, `beatmap_editor_builder.gd` (via its preload chain) and `upload_wizard.gd` hit the documented `-s` autoload limitation (`Compile Error: Identifier not found: GameSession`) — runtime compilation is proven by the green suites above.

## Verification

~~~
godot --headless --path . -s res://tools/builders/beatmap_editor_builder.gd
godot --headless --path . --check-only -s res://scripts/ui/beatmap_editor.gd
godot --headless --path . res://tools/tests/test_beatmap_editor_logic.tscn
godot --headless --path . res://tools/tests/test_upload_wizard_logic.tscn
godot --headless --path . res://tools/tests/test_upload_wizard.tscn
godot --headless --path . --quit-after 180
~~~

## Pitfalls

- Do not call `beatmap.notes.sort_custom(func(a, b): return a.time < b.time)`; dictionaries need `a["time"]`.
- Do not mutate `beatmap.notes` from the timeline control; the editor owns all mutations.
- Do not load `user://` audio with `load()`; use the stream-specific `load_from_file`.
- Do not hand-edit the generated `.tscn`; change the builder and rebuild.

## Handoff

Tasks 2–9 add timeline drawing and editing operations on top of this controller.
