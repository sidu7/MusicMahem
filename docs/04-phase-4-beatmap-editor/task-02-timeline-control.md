# Task 2 — Timeline Control

## Summary
Create a `TimelineControl` — a scrollable timeline widget that displays beat markers, note positions, and allows visual navigation.

## Description
The timeline is the central visual element of the editor. It shows a horizontal bar representing the song duration, with beat markers at detected beat times and note indicators at their positions. The user can scroll, zoom, and click to reposition the playhead.

## Acceptance Criteria
- [ ] `TimelineControl.gd` extends `Control` and draws a horizontal timeline.
- [ ] Displays beat markers as vertical lines across the timeline height.
- [ ] Displays notes as colored rectangles (red for LEFT, blue for RIGHT).
- [ ] Horizontal scrolling enabled for long songs (scroll bar or drag).
- [ ] Click on timeline seeks the playhead to that timestamp.
- [ ] Time axis labeled at regular intervals (e.g., every 10 seconds).
- [ ] Current time displayed as a label above the timeline.

## Implementation Notes
- Override `_draw()` to paint beat markers and note rects.
- Map time → pixel position: `x = (time_ms / total_duration_ms) * visible_width + scroll_offset`.
- Scroll offset managed via `HScrollBar` or mouse drag.
- Beat markers: thin gray lines, full timeline height.
- Note rects: wider, colored, positioned at their time offset.
- Use `CanvasItem.draw_line()` and `CanvasItem.draw_rect()` for drawing.
- Double-click to snap playhead to nearest beat.

## Dependencies
- Phase 4: Task 1 (Beatmap Editor Core)
