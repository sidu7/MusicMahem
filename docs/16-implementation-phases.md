# 16 — Implementation Phases

## Phase 1: Core Gameplay
**Goal**: Playable rhythm game with one note type, scrolling, hit detection, and scoring.

### Tasks
1. Create project structure (`project.godot`, folder layout).
2. Implement `note_base.gd` — note class with positioning and hit/miss.
3. Implement `gameplay.gd` — main game loop, note spawning from a hardcoded chart.
4. Implement `input_manager.gd` — LEFT/RIGHT key detection, hit evaluation.
5. Implement `scoring_system.gd` — score, combo, accuracy tracking.
6. Implement basic `hud.gd` — score label, combo label.
7. Implement basic `judgment.gd` — "Perfect!", "Good!", "Miss!" display.
8. Create `gameplay.tscn` scene with note container, hit zone, drum visual.
9. Create placeholder drum (`drum.tscn`) — red/blue half circles.
10. Add `AudioManager` for song playback.

### Deliverables
- A playable scene with hardcoded notes scrolling toward a drum.
- D and K keys hit notes with Perfect/Good/Miss judgments.
- Score and combo tracking in the HUD.

### Estimated Effort: 1 week

---

## Phase 2: Two-Zone + Polish
**Goal**: Full Left/Right distinction, drum feedback, combo animations, rank screen.

### Tasks
1. Create `left_note.tscn` and `right_note.tscn` — separate note types.
2. Update `input_manager.gd` — route LEFT key to left notes, RIGHT key to right notes.
3. Implement drum hit animation (`drum.gd`).
4. Implement hit effect (`hit_effect.gd`) — expanding circle on hit.
5. Add combo pulse/shake animations to `hud.gd`.
6. Implement `rank_screen.gd` — S/A/B/C/D rank display with stats.
7. Add hard-coded beatmap with mixed LEFT/RIGHT notes for testing.
8. Test with a real audio file (manually charted notes).

### Deliverables
- Full two-zone gameplay with visual and audio feedback.
- Combo animations and rank screen at song end.

### Estimated Effort: 1 week

---

## Phase 3: Audio Upload & Auto-Charting
**Goal**: Users can upload music files and get auto-generated charts.

### Tasks
1. Implement `beat_detector.gd` — spectral flux onset detection.
2. Implement threading support via `WorkerThreadPool`.
3. Create `upload_wizard.tscn` — file picker, difficulty selector, progress bar.
4. Implement `beatmap_generator.gd` — difficulty-based note chart generation.
5. Implement `beatmap.gd` — data model with JSON serialization.
6. Update `upload_wizard.gd` — orchestrate upload → detect → generate → jump to editor.
7. Handle file copying and format conversion.
8. Error handling and edge cases.

### Deliverables
- Upload wizard that accepts music files, detects beats, and generates charts.
- Four difficulty levels (Easy, Normal, Hard, Expert).

### Estimated Effort: 1–2 weeks

---

## Phase 4: Beatmap Editor
**Goal**: Users can review and manually edit generated charts.

### Tasks
1. Implement `beatmap_editor.gd` — full editor scene.
2. Create `TimelineControl` — scrollable timeline with beat/note markers.
3. Implement note addition (LEFT/RIGHT) at playhead position.
4. Implement note deletion (click to remove).
5. Implement note repositioning (click and drag).
6. Add snap-to-beat toggle.
7. Add zoom controls for timeline.
8. Implement save button — write beatmap JSON to disk.
9. Implement regenerate button — re-run beat detection.

### Deliverables
- Functional beatmap editor with play, add, delete, move, snap, zoom, and save.

### Estimated Effort: 1 week

---

## Phase 5: Menu System & Persistence
**Goal**: Complete user-facing flow from menu to saved scores.

### Tasks
1. Implement `main_menu.gd` — title, play, upload, settings, quit.
2. Implement `song_browser.gd` — list all beatmaps, show best scores.
3. Implement `settings.gd` — keybinds, scroll speed, volume sliders.
4. Implement `save_manager.gd` — scores, beatmaps, settings persistence.
5. Wire up navigation between all menus.
6. Implement high score comparison and display in song browser.
7. Add pause menu during gameplay.
8. Polish UI: hover/press animations, consistent spacing.

### Deliverables
- Complete game flow: Main Menu → Browser → Gameplay → Rank → Browser.
- Persistent high scores and settings.
- Upload flow: Main Menu → Upload → Editor → Browser → Gameplay.

### Estimated Effort: 1 week

---

## Phase 6: Cat Theme & Polish
**Goal**: Cat-themed anime art, SFX, visual effects, Android preparation.

### Tasks
1. Replace all placeholder shapes with cat-themed art (per art guide).
2. Add drum cat face (ears, eyes, mouth expressions).
3. Replace notes with paw pad prints.
4. Add hit sparkle effects.
5. Add judgment text with kanji/stylized fonts.
6. Animate combo milestones (cat jumps at 10/25/50/100).
7. Add background (room with cat posters).
8. Add SFX: left/right hits, chimes, cat meows.
9. Test on Android — touch input, viewport scaling.
10. Create export preset for Windows and Android.
11. Bug fix pass and performance profiling.

### Deliverables
- Polished, cat-themed rhythm game ready for distribution.
- Windows and Android export builds.

### Estimated Effort: 1–2 weeks

---

## Total Estimated Timeline

| Phase | Duration |
|-------|----------|
| Phase 1 | 1 week |
| Phase 2 | 1 week |
| Phase 3 | 1–2 weeks |
| Phase 4 | 1 week |
| Phase 5 | 1 week |
| Phase 6 | 1–2 weeks |
| **Total** | **6–9 weeks** |
