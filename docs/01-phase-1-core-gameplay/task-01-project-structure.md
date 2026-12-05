# Task 1 — Project Structure

> **Phase:** Phase 1 — Core Gameplay  
> **Status:** ✅ DONE (verified scaffold)  
> **Issue:** #53  
> **Branch:** `feature/p1-task1-project-structure`  
> **Depends on:** None  
> **Blocks:** All Phase 1 tasks

## Goal

Create the Godot 4.7 project scaffold, folder layout, autoload registration, input actions, and audio buses that every later task depends on.

## Non-goals

- No gameplay code in this task.
- Do not set the main scene to a menu yet; menus are Phase 5.

## Preconditions

- Godot 4.7.2 stable is installed and `godot` is on PATH.
- You are on a feature branch, not `main` (AGENTS.md §5.3–5.4).
- Read `docs/00-project-contracts.md`.

## Files and Contracts

- `project.godot` — app name, version, main scene, viewport, autoloads, input actions.
- `scenes/`, `scripts/core/`, `scripts/gameplay/`, `scripts/audio/`, `scripts/ui/`, `assets/audio/`, `assets/sfx/`, `assets/fonts/`, `assets/images/`, `beatmaps/`, `resources/`, `tools/builders/` — keep empty folders with `.gitkeep` only if needed.
- `default_bus_layout.tres` — Master, Music, SFX buses.

Public API / data shape:

~~~
[application]
config/name="MusicMahem"
config/version="0.1.0"
run/main_scene="res://scenes/gameplay.tscn"

[display]
window/size/viewport_width=1280
window/size/viewport_height=720
window/stretch/mode="canvas_items"
window/stretch/aspect="keep"

[autoload]
AudioManager="*res://scripts/core/audio_manager.gd"
InputManager="*res://scripts/core/input_manager.gd"
ScoringSystem="*res://scripts/core/scoring_system.gd"

[input]
left_action  = D + Left arrow
right_action = K + Right arrow
pause_action = Escape
~~~

## Implementation Steps

1. Confirm the project opens in Godot 4.7.2 and `config/features` contains `4.7`.
2. Create the folder layout listed above. Do not commit `.godot/`.
3. Add the three autoloads in this exact order: AudioManager, InputManager, ScoringSystem.
4. Add `left_action`, `right_action`, and `pause_action` to the Input Map. Use physical keycodes for D/K and Escape.
5. Set the base resolution to 1280×720, stretch mode `canvas_items`, aspect `keep`.
6. Add `Music` and `SFX` buses to `default_bus_layout.tres`; both send to `Master`.
7. Set `run/main_scene` to `res://scenes/gameplay.tscn` for Phase 1–4.
8. Run the parse check and launch the project once to confirm no missing autoload errors.

## Acceptance Criteria

- [ ] `project.godot` opens without errors in Godot 4.7.2.
- [ ] All three autoloads appear under Project Settings → Autoload with the exact names.
- [ ] `left_action`, `right_action`, and `pause_action` exist in the Input Map.
- [ ] `default_bus_layout.tres` contains Master, Music, and SFX buses.
- [ ] The folder layout matches `docs/00-project-contracts.md`.
- [ ] `.godot/` is ignored by git.

## Verification

~~~
godot --headless --path . --quit-after 5
git status --short
~~~

## Pitfalls

- Do not register autoloads with different names; the contracts use the names directly.
- Do not use `res://` for user data; saves go to `user://`.
- Do not commit the `.godot/` cache.

## Handoff

All later tasks may assume `GameConstants`, autoload names, input actions, and audio buses exist.
