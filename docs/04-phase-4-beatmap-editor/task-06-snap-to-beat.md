# Task 6 — Snap to Beat

> **Phase:** Phase 4 — Beatmap Editor  
> **Status:** ✅ DONE  
> **Issue:** #82  
> **Branch:** `feature/p4-task6-snap-to-beat`  
> **Depends on:** Task 2  
> **Blocks:** Tasks 3, 5, 8

## Goal

Add a snap toggle that magnetizes note times to the nearest detected beat within a millisecond threshold.

## Non-goals

- No sub-beat subdivisions; snap to detected beats only.
- No tempo map editing.

## Preconditions

- Editor has `beats_ms`.
- Timeline can draw a snap guide.

## Files and Contracts

- `scripts/ui/beatmap_editor.gd` — `snap_enabled`, `_snap_time()`.
- `scripts/ui/timeline_control.gd` — snap guide drawing.

Public API / data shape:

~~~
const SNAP_THRESHOLD_MS: float = 80.0

var snap_enabled: bool = true

func _snap_time(time_ms: int) -> int:
    if not snap_enabled or beats_ms.is_empty():
        return time_ms
    var best: int = time_ms
    var best_delta: float = INF
    for beat in beats_ms:
        var d: float = absf(float(beat) - float(time_ms))
        if d < best_delta:
            best_delta = d
            best = int(beat)
    if best_delta <= SNAP_THRESHOLD_MS:
        return best
    return time_ms
~~~

## Implementation Steps

1. Add a `SnapCheck` CheckBox to the editor's playback bar; bind `toggled` to `snap_enabled`.
2. Default `snap_enabled = true`.
3. Implement `_snap_time()` exactly as above; it is the only snap function.
4. Call `_snap_time()` from `add_note()` and `move_note()`.
5. While dragging with snap on, draw a vertical guide at the nearest beat if within the threshold.
6. Persist the toggle for the session in `GameSession.editor_snap_enabled` (add the field in Task 1).
7. If `beats_ms` is empty, snapping is a no-op and the checkbox is disabled with a tooltip.

## Acceptance Criteria

- [x] Snap on: a note at 1040 ms with a beat at 1000 ms is stored at 1000 ms.
- [x] Snap on: a note at 1120 ms with a beat at 1000 ms stays at 1120 ms (outside 80 ms).
- [x] Snap off: times are unchanged.
- [x] The toggle survives a scene reload within the session.
- [x] No beats → no crash and no snapping.

All five are proven by `tools/tests/test_snap_to_beat.gd` (77/77 checks,
exit 0), which also pins the inclusive threshold boundary (80 ms snaps,
81 ms does not), the SnapCheck default/disabled/tooltip treatment, the
editor↔timeline mirror sync, and the drag snap-guide.

## Verification

Executed 2027-01-01 from the project root; all commands exit 0.

~~~
# New suite (main-scene run; -s mode cannot resolve the GameSession autoload)
godot --headless --path . res://tools/tests/test_snap_to_beat.tscn
  → [test_snap_to_beat] === Results: 77/77 checks passed ===
  → [test_snap_to_beat] ALL TESTS PASSED

# Regressions — unchanged pass counts, zero fixture changes
godot --headless --path . res://tools/tests/test_add_notes.tscn        → 33/33
godot --headless --path . res://tools/tests/test_move_notes.tscn       → 52/52
godot --headless --path . res://tools/tests/test_delete_notes.tscn     → 50/50
godot --headless --path . res://tools/tests/test_beatmap_editor_logic.tscn → 72/72
godot --headless --path . res://tools/tests/test_timeline_control.tscn → 30/30

# Scene rebuild (SnapCheck added via the builder, never hand-edited)
godot --headless --path . -s res://tools/builders/beatmap_editor_builder.gd
godot --headless --path . -s res://tools/builders/test_snap_to_beat_builder.gd

# Bounded runtime test — gameplay runs (spawn log present), exit 0,
# no SCRIPT ERROR / Parse Error / null-instance errors. The two exit-time
# leak lines ("2 ObjectDB instances leaked", "1 resource still in use")
# reproduce identically on a clean stash of this branch's changes →
# pre-existing, not a Task 6 regression.
godot --headless --path . --quit-after 180
~~~

Note: the doc's original `--check-only -s res://scripts/ui/beatmap_editor.gd`
command fails with `Identifier not found: GameSession` — a KNOWN documented
limitation of `-s` mode (autoload globals do not resolve under `-s`, see the
test-suite headers). Validation therefore ran the editor through main-scene
runtime runs instead, which is strictly stronger.

## Deviations

1. **`GameSession.editor_snap_enabled` added in this task** (step 6 said "add
   the field in Task 1"; Task 1 shipped without it). The field is exactly the
   one specified: a session-scope `bool`, default `true`, read on editor
   ready, written on every toggle.
2. **Threshold ownership:** `SNAP_THRESHOLD_MS` is declared in exactly one
   place (`beatmap_editor.gd`) and pushed to the timeline through the new
   `snap_threshold_ms` property, so the drag guide can never diverge from
   the commit-time magnet. The timeline's guide math lives in a pure,
   testable helper `snap_guide_time_ms(preview_ms) -> int` (-1 = no guide).
3. **Snap runs before the duplicate check** in `add_note()`/`move_note()`
   (doc: "snap before storing"), so two raw times that snap onto the same
   beat are correctly rejected as duplicates. In `move_note()` the snap runs
   before `push_undo()`, so undo restores the original unsnapped time.
4. **Empty-grid treatment extends to the error state:** when no beatmap is
   loaded at all (Phase 3 exit path), the beat grid is empty too, so the
   SnapCheck disabled + tooltip treatment applies there as well.
5. **Comment-only cleanup** in `test_add_notes.gd` / `test_move_notes.gd`:
   their "identity placeholder until Task 6" notes are now false. No check
   was weakened or changed — those suites' drag targets land on beats or
   outside the 80 ms threshold, so their expectations hold with the real
   magnet in place (verified: 33/33 and 52/52 unchanged).

## Pitfalls

- Do not compare pixels to a millisecond threshold.
- Do not snap to the playhead; snap to `beats_ms`.
- Do not snap after the note is already committed; snap before storing.

## Handoff

Task 8 saves snapped times; Task 9 regenerates using the same beats.
