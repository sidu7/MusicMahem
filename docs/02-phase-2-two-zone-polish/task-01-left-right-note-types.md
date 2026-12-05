# Task 1 — Left/Right Note Visuals

> **Phase:** Phase 2 — Two-Zone Polish  
> **Status:** ✅ DONE (2026-12-05)  
> **Issue:** #62  
> **Branch:** `feature/p2-task1-note-visuals`  
> **Depends on:** Phase 1 stabilization (R4)  
> **Blocks:** Tasks 2, 4, 7

## Goal

Give LEFT and RIGHT notes distinct, consistent visuals using one note scene and one note script.

## Non-goals

- Do not create `left_note.gd` or `right_note.gd`.
- Do not create separate `left_note.tscn` / `right_note.tscn`; configure the existing scene at spawn.

## Preconditions

- Phase 1 stabilization gate passed.
- `NoteBase` has a `side` property and `scenes/note.tscn` exists.

## Files and Contracts

- `scripts/gameplay/note_base.gd` — add a `set_side_visual()` helper or set color in `setup()`.
- `scenes/note.tscn` — keep one `Body` ColorRect.
- `scripts/gameplay/gameplay.gd` — set `Body.color` at spawn.

Public API / data shape:

~~~
# In NoteBase
func setup(p_side: String, p_time_ms: float, p_speed: float) -> void:
    side = p_side
    chart_time_ms = p_time_ms
    note_speed = p_speed
    _apply_side_visual()

func _apply_side_visual() -> void:
    var body: ColorRect = get_node_or_null("Body")
    if body == null:
        return
    body.color = Color(0.90, 0.20, 0.20) if side == "left" else Color(0.20, 0.40, 0.90)
~~~

## Implementation Steps

1. Add `_apply_side_visual()` to `NoteBase` and call it from `setup()`.
2. Use red `Color(0.90, 0.20, 0.20)` for left and blue `Color(0.20, 0.40, 0.90)` for right.
3. Keep the body size 40×40 and the collision shape 40×40.
4. Remove any color logic from `gameplay.gd` that duplicates this; one source of truth.
5. Optional: add a small white outline to both sides for readability on dark backgrounds.

## Acceptance Criteria

- [x] Left notes are red; right notes are blue.
- [x] The color is set from `side`, not from the chart dictionary.
- [x] Only one note scene and one note script exist.
- [x] Notes still reach the hit line at `chart_time_ms`.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/gameplay/note_base.gd
godot --headless --path . --quit-after 300
~~~

### Evidence (2026-12-05, branch `feature/p2-task1-note-visuals`)

- `godot --headless --path . --check-only -s res://scripts/gameplay/note_base.gd` — clean, no errors.
- Runtime color test (throwaway script, deleted after run): `left=(0.9, 0.2, 0.2, 1.0) right=(0.2, 0.4, 0.9, 1.0)` → **PASS**.
- `godot --headless --path . -s res://tools/validate_project.gd` — **PASS 53/53**.
- Full headless playthrough `godot --headless --path .` — 30/30 notes spawned (left/right alternating), 30 auto-misses, results printed (`rank: D`), clean auto-quit, zero `SCRIPT ERROR`/`ERROR:`/`Parse Error`.

## Implementation Notes

- `NoteBase._apply_side_visual()` is the single source of truth for note colors; it is called from `setup()`.
- The duplicated color block in `gameplay.gd::_spawn_note()` was removed so the controller never sets `Body.color` itself.
- Optional white outline skipped (not required by contracts; keeps the Body a single ColorRect).

## Pitfalls

- Do not duplicate the note script to change one color.
- Do not use `modulate` on the root if the body color is already set; it double-tints.

## Handoff

Phase 6 Task 2 replaces the body visual with a paw-pad drawing but keeps `side` and the red/blue contract.
