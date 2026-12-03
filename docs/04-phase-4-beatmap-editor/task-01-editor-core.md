# Task 1 — Beatmap Editor Core

> **Phase:** Phase 4 — Beatmap Editor  
> **Status:** ⬜ TODO  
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

- [ ] Opening the editor with a pending beatmap shows its title, difficulty, and note count.
- [ ] Play/pause/stop/seek move the playhead and keep it within `0..duration_ms`.
- [ ] `add_note`, `delete_note`, and `move_note` return false on invalid input instead of crashing.
- [ ] Saving writes a valid JSON file that `Beatmap.load_from_file()` can read.
- [ ] No beatmap loaded → the editor shows an error and does not crash.

## Verification

~~~
godot --headless --path . -s res://tools/builders/beatmap_editor_builder.gd
godot --headless --path . --check-only -s res://scripts/ui/beatmap_editor.gd
godot --headless --path . --quit-after 180
~~~

## Pitfalls

- Do not call `beatmap.notes.sort_custom(func(a, b): return a.time < b.time)`; dictionaries need `a["time"]`.
- Do not mutate `beatmap.notes` from the timeline control; the editor owns all mutations.
- Do not load `user://` audio with `load()`; use the stream-specific `load_from_file`.
- Do not hand-edit the generated `.tscn`; change the builder and rebuild.

## Handoff

Tasks 2–9 add timeline drawing and editing operations on top of this controller.
