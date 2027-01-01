# Phase 4 — Beatmap Editor

> **Status:** 🟡 In progress. Phase 3 complete. Task 1 (Editor core, #77) ✅ DONE — Task 2 (Timeline control, #78) ✅ DONE — Task 3 (Add notes, #79) ✅ DONE — Task 4 (Delete notes, #80) ✅ DONE — Task 5 (Move notes, #81) ✅ DONE — Task 6 (Snap to beat, #82) ✅ DONE — Task 7 (Zoom controls, #83) ✅ DONE — Task 8 (Save beatmap, #84) ✅ DONE — Task 9 remains.

Read `docs/00-project-contracts.md` first.

**Goal:** A functional editor for generated charts: play, seek, add, delete, move, snap, zoom, save, and regenerate.

---

## Data Flow

~~~
GameSession.pending_beatmap
  → BeatmapEditor.beatmap
  → TimelineControl draws beatmap.notes
  → user edits notes (add/delete/move)
  → BeatmapEditor commits changes + undo snapshot
  → Beatmap.save_to_file(user://beatmaps/<id>_<difficulty>.json)
  → GameSession.selected_beatmap = beatmap
  → change_scene_to_file("res://scenes/song_browser.tscn")
~~~

The editor owns the `Beatmap`. The timeline only draws and emits input; it must not mutate `beatmap.notes` directly.

---

## Task Order

| # | Task | Primary files | Depends on |
|---|------|---------------|------------|
| 1 | Editor core | `scenes/beatmap_editor.tscn`, `scripts/ui/beatmap_editor.gd` | Phase 3 |
| 2 | Timeline control | `scripts/ui/timeline_control.gd` | 1 |
| 3 | Add notes | editor + timeline | 2 |
| 4 | Delete notes | editor + timeline | 2 |
| 5 | Move notes | editor + timeline | 2 |
| 6 | Snap to beat | editor + timeline | 2 |
| 7 | Zoom | editor + timeline | 2 |
| 8 | Save | editor + `Beatmap` | 1 |
| 9 | Regenerate | editor + `BeatDetector` + `BeatmapGenerator` | 1 |

Canonical issues: **#77–#85**.

---

## Timeline Math (use these exact formulas)

~~~gdscript
# State
var px_per_ms: float = 0.1       # zoom-dependent
var scroll_ms: float = 0.0       # time at the left edge of the viewport

func time_to_x(time_ms: float) -> float:
    return (time_ms - scroll_ms) * px_per_ms

func x_to_time(x: float) -> float:
    return scroll_ms + x / px_per_ms

func visible_duration_ms() -> float:
    return size.x / px_per_ms
~~~

- `HScrollBar.max_value = beatmap.duration_ms()`
- `HScrollBar.page = visible_duration_ms()`
- `HScrollBar.value = scroll_ms`
- Playhead x = `time_to_x(audio_player.get_playback_position() * 1000.0)`
- Zoom keeps the time under the cursor stable:
  ~~~gdscript
  var t: float = x_to_time(mouse_x)
  px_per_ms = clampf(px_per_ms * factor, 0.01, 2.0)
  scroll_ms = t - mouse_x / px_per_ms
  ~~~
- Clamp `scroll_ms` to `0..max(0, duration_ms - visible_duration_ms())`.

Do not mix pixel scroll offsets with millisecond offsets.

---

## Undo Model

Use a simple snapshot stack; do not use Godot's `UndoRedo` for Phase 4.

~~~gdscript
var _undo: Array[Dictionary] = []

func push_undo() -> void:
    _undo.push_back({"notes": beatmap.notes.duplicate(true)})
    if _undo.size() > 50:
        _undo.pop_front()

func undo() -> void:
    if _undo.is_empty():
        return
    var snapshot: Dictionary = _undo.pop_back()
    beatmap.notes = snapshot["notes"]
    timeline.queue_redraw()
~~~

Call `push_undo()` before every mutation (add, delete, move).

---

## Integration Test (Phase 4 exit)

1. Open a generated beatmap; confirm notes and beats draw.
2. Play/pause/seek; confirm the playhead follows audio.
3. Add left and right notes; confirm they appear at the playhead and stay sorted.
4. Delete a note; undo; confirm it returns.
5. Drag a note; confirm it snaps when enabled and the time updates.
6. Zoom with buttons and wheel; confirm the cursor time stays stable.
7. Save; reload the JSON; confirm notes match.
8. Regenerate with a different difficulty; confirm the chart is replaced and undo is cleared.
9. Cancel regeneration; confirm the old chart remains.

**Exit:** all Phase 4 exit criteria in `docs/implementation-phases.md` pass.

---

## Common Pitfalls

- The timeline must not call `beatmap.notes.remove_at()` directly; the editor owns mutations and undo.
- Note hit-testing uses a `Rect2` around the note marker; do not rely on `mouse_entered` for moving notes.
- `AudioStreamPlayer.get_playback_position()` is in seconds; multiply by 1000 for ms.
- Save to `user://beatmaps/`, not `res://beatmaps/` (exported builds cannot write to `res://`).
- After saving, update `GameSession.selected_beatmap` so the browser/gameplay sees the edits.
