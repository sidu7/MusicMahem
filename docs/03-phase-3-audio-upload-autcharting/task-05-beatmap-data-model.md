# Task 5 — Beatmap Data Model

> **Phase:** Phase 3 — Audio Upload & Auto-Charting  
> **Status:** ✅ DONE  
> **Issue:** #74  
> **Branch:** `feature/p3-task5-beatmap-data-model`  
> **Depends on:** None  
> **Blocks:** Tasks 6–8, Phase 4

## Goal

Implement the `Beatmap` data class with validation, JSON serialization, and file I/O.

## Non-goals

- No UI.
- No audio playback.

## Preconditions

- Read the Beatmap JSON schema in `docs/00-project-contracts.md`.

## Files and Contracts

- `scripts/core/beatmap.gd` — `class_name Beatmap extends RefCounted`.
- `tools/tests/test_beatmap.gd` — round-trip and validation test.

Public API / data shape:

~~~
class_name Beatmap
extends RefCounted

var version: int = 1
var id: String = ""
var title: String = ""
var artist: String = "Unknown"
var audio_path: String = ""
var bpm: float = 120.0
var offset_ms: int = 0
var difficulty: String = "Normal"
var notes: Array[Dictionary] = []

func to_dict() -> Dictionary
func from_dict(data: Dictionary) -> bool
func to_json() -> String
func from_json(text: String) -> bool
func save_to_file(path: String) -> Error
func load_from_file(path: String) -> Error
func validate() -> PackedStringArray   # empty = valid
func sort_notes() -> void
func duration_ms() -> int
static func slugify(text: String) -> String
~~~

## Implementation Steps

1. Implement fields and `to_dict()` with exactly the schema keys.
2. `from_dict()` must check types, required keys, allowed difficulties/sides, non-negative times, and sorted notes; return false on any failure.
3. `to_json()` uses `JSON.stringify(to_dict(), "\t")`; `from_json()` uses `JSON.parse()` and checks the result is a Dictionary.
4. `save_to_file()` opens with `FileAccess.open(path, WRITE)`, writes JSON, and returns `OK`/error.
5. `load_from_file()` checks `FileAccess.file_exists`, reads, and calls `from_json`.
6. `validate()` returns human-readable errors; `from_dict()` uses it.
7. `duration_ms()` returns the last note time, or 0 for empty.
8. `slugify()` lowercases, replaces non-alphanumerics with `_`, collapses repeats, and trims `_`.

## Acceptance Criteria

- [x] A valid v1 dictionary round-trips through JSON unchanged.
- [x] Invalid JSON returns false and does not crash.
- [x] Missing `time`/`side`, wrong side, negative time, and duplicate `(time, side)` are rejected.
- [x] `save_to_file()` creates a readable file under `user://beatmaps/`.
- [x] `load_from_file()` restores all fields.
- [x] `slugify("My Song!") == "my_song"`.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/core/beatmap.gd
godot --headless --path . -s res://tools/tests/test_beatmap.gd
~~~

**Record (2026-12-07):** Both syntax checks clean. `test_beatmap.gd` reports
`48/48 checks passed` / `ALL TESTS PASSED`, exit code 0 (round trip incl.
`to_dict() == original`, 4 invalid-JSON inputs, 17 schema rejections, file
I/O under `user://beatmaps/` with cleanup, 5 slugify cases, validate /
duration_ms / sort_notes). Bounded runtime `godot --headless --path .
--quit-after 60` shows normal `[Gameplay] Spawned note...` output; only the
known baseline exit-time leak warnings remain.

**Notes:** Godot 4.7's JSON parser returns floats for every number, so
`_is_int()` accepts integral-valued floats and `from_dict()` normalizes
`version` / `offset_ms` / note `time` to int on load (contract: times are
never stored as float). `slugify()` is a manual pass because Godot 4's
`RegEx` has no `replace()`.

## Pitfalls

- Do not use `JSON.parse()` without checking `error`.
- Do not store `time` as a float.
- Do not allow duplicate `(time, side)` pairs; doubles use different sides.

## Handoff

All later phases pass `Beatmap` objects, not raw dictionaries.
