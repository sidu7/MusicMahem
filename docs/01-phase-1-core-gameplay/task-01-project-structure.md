# Task 1 — Project Structure

## Summary
Create the Godot project scaffold with `project.godot` and a clean folder layout for all source code, scenes, assets, and resources.

## Description
Set up the foundational directory structure so that all subsequent Phase 1 tasks have consistent, well-organized locations for their files.

## Acceptance Criteria
- [ ] `project.godot` exists with Godot 4.3+ settings, app name "MusicMahem", and a custom icon placeholder.
- [ ] `scenes/` — contains all `.tscn` files.
- [ ] `scripts/` — contains all `.gd` scripts organized by feature.
- [ ] `assets/` — contains placeholder images, sounds, and fonts (can be empty for now).
- [ ] `beatmaps/` — stores JSON beatmap data files.
- [ ] `resources/` — stores shared `.tres` resources.
- [ ] Folder structure is committed to version control.

## Implementation Notes
- Flat top-level structure for Phase 1:
  ```
  ├── project.godot
  ├── scenes/
  │   ├── gameplay.tscn
  │   └── drum.tscn
  ├── scripts/
  │   ├── core/
  │   │   ├── note_base.gd
  │   │   ├── gameplay.gd
  │   │   ├── input_manager.gd
  │   │   ├── scoring_system.gd
  │   │   ├── judgment.gd
  │   │   └── hud.gd
  │   └── audio/
  │       └── audio_manager.gd
  ├── assets/
  ├── beatmaps/
  └── resources/
  ```
- Set main scene in `project.godot` to `scenes/gameplay.tscn`.
- Enable D and K keys in the Input Map.

## Dependencies
None — this is the first task.
