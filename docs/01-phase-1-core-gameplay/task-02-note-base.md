# Task 2 — Note Base Class

> **Phase:** Phase 1 — Core Gameplay  
> **Status:** ✅ DONE  
> **Issue:** #54  
> **Branch:** `feature/p1-phase1-stabilization` (merged via PR #115)  
> **Depends on:** Task 1  
> **Blocks:** Tasks 3–5, 8

## Goal

Implement `NoteBase`: the data and visual node for one note. It computes its position from song time, reports timing delta, and emits hit/miss signals. It never handles input or scoring.

## Non-goals

- No scoring logic.
- No input handling.
- No side-specific subclasses; `side` is a property.

## Preconditions

- Task 1 complete.
- `scripts/core/game_constants.gd` exists with the contract values.
- Read the note lifecycle and timing sections of `docs/00-project-contracts.md`.

## Files and Contracts

- `scripts/gameplay/note_base.gd` — `class_name NoteBase extends Node2D`.
- `scenes/note.tscn` — root `NoteBase` with a `Body` `ColorRect` (40×40 centered) and a `CollisionShape2D` (40×40 rectangle).

Public API / data shape:

~~~
class_name NoteBase
extends Node2D

signal hit_emitted(note: NoteBase)
signal miss_emitted(note: NoteBase)

@export var side: String = "left"
@export var chart_time_ms: float = 0.0
@export var note_speed: float = GameConstants.NOTE_SPEED

var is_hit: bool = false
var is_missed: bool = false
var chart_index: int = -1

func setup(p_side: String, p_time_ms: float, p_speed: float) -> void
func update_position(song_time_ms: float) -> void
func timing_delta_ms(song_time_ms: float) -> float
func mark_hit() -> void
func mark_miss() -> void
~~~

## Implementation Steps

1. Create `note_base.gd` with the exact API above.
2. In `setup()`, validate `side` is `left` or `right`, store the values, and set `position.y = GameConstants.NOTE_LANE_Y`.
3. In `update_position()`, compute `position.x = GameConstants.HIT_ZONE_X + ((chart_time_ms - song_time_ms) / 1000.0) * note_speed`. Do not use `delta`.
4. In `timing_delta_ms()`, return `absf(chart_time_ms - song_time_ms)`.
5. In `mark_hit()`, return early if already hit/missed; set `is_hit = true`; emit `hit_emitted(self)`; call `queue_free()`.
6. In `mark_miss()`, return early if already hit/missed; set `is_missed = true`; emit `miss_emitted(self)`; call `queue_free()`.
7. Create `scenes/note.tscn` via `tools/builders/note_builder.gd`; set `owner = root` for `Body` and `CollisionShape2D`.
8. Set the default `Body` color to red; the gameplay controller overrides it per side.

## Acceptance Criteria

- [x] `note_base.gd` parses with no errors.
- [x] A note at `chart_time_ms = 1000` and `song_time_ms = 0` is to the right of the hit zone.
- [x] At `song_time_ms = 1000`, `position.x == GameConstants.HIT_ZONE_X`.
- [x] `mark_hit()` and `mark_miss()` are idempotent and emit exactly once.
- [x] `scenes/note.tscn` contains `Body` and `CollisionShape2D` with the root as owner.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/gameplay/note_base.gd
godot --headless --path . -s res://tools/builders/note_builder.gd
godot --headless --path . --scene res://scenes/gameplay.tscn
# All 30 notes spawn and auto-miss; misses: 30 in results.
~~~

## Pitfalls

- Do not move notes with `position.x -= note_speed * delta`; that drifts against audio.
- Do not call `queue_free()` before emitting the signal.
- Do not put `Input` or `ScoringSystem` references in this class.

## Handoff

Gameplay uses `timing_delta_ms()` to choose the closest note and `mark_hit()`/`mark_miss()` to finalize it.
