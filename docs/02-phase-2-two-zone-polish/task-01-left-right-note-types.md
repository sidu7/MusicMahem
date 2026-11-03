# Task 1 — Left/Right Note Types

## Summary
Create `left_note.tscn` and `right_note.tscn` — separate scene variants of notes for LEFT (red) and RIGHT (blue) hit zones.

## Description
Phase 1 used a single note type. Phase 2 introduces visual distinction: LEFT notes are red (matching D key / left drum zone) and RIGHT notes are blue (matching K key / right drum zone). This allows the input manager to enforce side-specific hits.

## Acceptance Criteria
- [ ] `left_note.tscn` is a `PackedScene` extending `note_base.gd`, colored red.
- [ ] `right_note.tscn` is a `PackedScene` extending `note_base.gd`, colored blue.
- [ ] Each note has a `side` property set to `"left"` or `"right"`.
- [ ] Visual appearance: red circle for left, blue circle for right (or distinct shapes).
- [ ] Both scenes are saved as `PackedScene` resources for runtime instantiation.
- [ ] Notes still scroll right-to-left at the same speed as Phase 1.

## Implementation Notes
- Both scenes use the same `note_base.gd` script but with different visual children.
- The note body can be a `ColorRect` or `CircleShape2D`-based node, colored accordingly.
- Set `side = "left"` in the left note scene and `side = "right"` in the right note scene.
- Keep size consistent with Phase 1 for uniform scrolling feel.
- Consider slight size difference (e.g., left slightly larger) for visual distinction.

## Dependencies
- Task 2 (Project Structure — from Phase 1)
- Task 2 (Note Base Class — from Phase 1)
