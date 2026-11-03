# Task 6 — Snap-to-Beat Toggle

## Summary
Add a snap-to-beat toggle that forces note positioning to align with detected beat times.

## Description
When snap-to-beat is enabled, notes will "magnetize" to the nearest beat when added, dragged, or dropped. This helps users place notes accurately on the rhythm of the music.

## Acceptance Criteria
- [ ] A toggle button/checkbox labeled "Snap to Beat" in the transport bar.
- [ ] When enabled: new notes snap to the nearest detected beat.
- [ ] When enabled: dragging a note snaps to nearest beat on release.
- [ ] When disabled: notes can be placed at any millisecond position.
- [ ] Snap range: notes within 30px (configurable) of a beat snap to it.
- [ ] Snap target is visually indicated with a subtle snap line.
- [ ] Toggle state persists during the editor session.

## Implementation Notes
- Snap logic in `_get_nearest_beat(time_ms: float) -> float`:
  ```gdscript
  var nearest: float = beats[0]
  var min_diff: float = abs(time_ms - beats[0])
  for beat in beats:
      var diff: float = abs(time_ms - beat)
      if diff < min_diff:
          min_diff = diff
          nearest = beat
  return nearest if min_diff < snap_threshold else time_ms
  ```
- Snap threshold: 30 pixels, convertible to ms based on current zoom and scroll.
- Draw a faint vertical snap line at the snap target position during drag.
- Store snap state as a boolean property: `snap_to_beat: bool = true` (default on).

## Dependencies
- Phase 4: Task 2 (Timeline Control)
- Phase 3: Task 1 (Beat Detector)
