# Task 7 — Zoom Controls

## Summary
Add zoom controls for the timeline to allow users to view notes at different granularities.

## Description
Users need to zoom in for fine-tuning individual notes and zoom out for getting an overview of the chart. Zoom changes the pixel-to-millisecond ratio on the timeline.

## Acceptance Criteria
- [ ] Zoom in / out buttons (+ and -) in the transport bar.
- [ ] Mouse scroll wheel zooms in/out centered on the cursor position.
- [ ] Zoom range: 0.5x to 10x (or equivalent pixel-per-millisecond range).
- [ ] Zooming adjusts the scroll offset to keep the cursor's time position stable.
- [ ] Current zoom level displayed as a percentage label (e.g., "200%").
- [ ] Notes remain readable at all zoom levels (minimum note width of 4px).
- [ ] Zoom does not affect audio playback speed.

## Implementation Notes
- Zoom level stored as `zoom_level: float = 1.0` (1.0 = 100%).
- Pixel-to-ms ratio: `px_per_ms = base_px_per_ms * zoom_level`.
- Scroll offset correction on zoom:
  ```gdscript
  var mouse_time: float = ((mouse_x - scroll_offset) / visible_width) * total_duration_ms
  scroll_offset = mouse_x - (mouse_time / total_duration_ms) * visible_width / zoom_level
  ```
- Use `HScrollBar` for smooth scrolling, or implement manual scroll offset tracking.
- Reset zoom button: zoom back to 100%.
- Clamp zoom level: `zoom_level = clamp(zoom_level, 0.5, 10.0)`.

## Dependencies
- Phase 4: Task 2 (Timeline Control)
