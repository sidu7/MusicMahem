# Task 2 — Paw-Pad Note Art

> **Phase:** Phase 6 — Cat Theme & Polish  
> **Status:** ⬜ TODO  
> **Issue:** #94  
> **Branch:** `feature/p6-task2-paw-pad-notes`  
> **Depends on:** Phase 2 Task 1  
> **Blocks:** Task 3

## Goal

Replace the plain note rectangle with a procedural paw-pad print: red for left, blue for right, with a readable silhouette at speed.

## Non-goals

- No sprite assets.
- No per-note animation beyond the existing movement.

## Preconditions

- `scenes/note.tscn` has a `Body` node and `NoteBase._apply_side_visual()`.
- Phase 2 colors are red left / blue right.

## Files and Contracts

- `scripts/gameplay/note_visual.gd` — `class_name NoteVisual extends Node2D`.
- `scenes/note.tscn` — replace `Body` with a `Node2D` carrying `note_visual.gd`.
- `scripts/gameplay/note_base.gd` — update `_apply_side_visual()`.

Public API / data shape:

~~~
class_name NoteVisual
extends Node2D

const LEFT_COLOR: Color = Color(0.90, 0.20, 0.20)
const RIGHT_COLOR: Color = Color(0.20, 0.40, 0.90)
const OUTLINE_COLOR: Color = Color(0.12, 0.08, 0.08)

var side: String = "left"

func set_side(value: String) -> void
func _draw() -> void
~~~

## Implementation Steps

1. Create `note_visual.gd` and draw a main pad as a rounded polygon centered at `(0, 4)`, roughly 22×18 px.
2. Draw four toe pads above the main pad as circles of radius 4–5 px.
3. Fill with `LEFT_COLOR` or `RIGHT_COLOR` based on `side`; add a 2 px outline.
4. Keep the total silhouette within a 40×40 box centered on the node.
5. In `note.tscn`, replace the `Body` `ColorRect` with a `Node2D` named `Body` and attach `note_visual.gd`.
6. Update `NoteBase._apply_side_visual()`: if `Body` is a `ColorRect`, set `color`; if it has `set_side`, call it. Do not assume one type.
7. Rebuild `scenes/note.tscn` with `tools/builders/note_base_builder.gd`; do not hand-edit it.
8. Verify notes remain readable at `NOTE_SPEED` on a 1280×720 screen.

## Acceptance Criteria

- [ ] Left notes are red paw prints; right notes are blue paw prints.
- [ ] The silhouette is recognizable at gameplay speed.
- [ ] No external texture is required.
- [ ] The note still reaches the hit line at `chart_time_ms`.
- [ ] `NoteBase` works with both `ColorRect` and `NoteVisual` bodies.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/gameplay/note_visual.gd
godot --headless --path . -s res://tools/builders/note_base_builder.gd
godot --headless --path . --quit-after 300
~~~

## Pitfalls

- Do not change the collision shape or note size; only the visual changes.
- Do not use `modulate` on the root; it double-tints the paw.
- Do not leave the old `Body.color` code path broken; handle both node types.

## Handoff

Task 3 uses the same side colors for sparkles.
