# Task 5 — Menu Navigation

> **Phase:** Phase 5 — Menu System & Persistence  
> **Status:** ⬜ TODO  
> **Issue:** #89  
> **Branch:** `feature/p5-task5-menu-navigation`  
> **Depends on:** Tasks 1–4  
> **Blocks:** Tasks 6, 7

## Goal

Wire every scene into one coherent flow with `GameSession` carrying the selected chart and results, and no dead ends.

## Non-goals

- No custom navigation stack.
- No transitions/animations; Task 8.

## Preconditions

- All menu scenes exist.
- `GameSession` autoload is registered (added in Phase 3).

## Files and Contracts

- `scripts/core/game_session.gd` — add navigation fields and helpers.
- `scripts/ui/*.gd` — Back/Continue handlers.
- `project.godot` — autoload order.

Public API / data shape:

~~~
extends Node

var selected_beatmap: Beatmap = null
var pending_beatmap: Beatmap = null
var last_results: Dictionary = {}
var last_beatmap_key: String = ""
var return_scene: String = "res://scenes/main_menu.tscn"
var editor_snap_enabled: bool = true

func consume_pending() -> Beatmap
func clear_pending() -> void
func go_to(path: String) -> void
func go_back() -> void
~~~

## Implementation Steps

1. Add the fields above to `GameSession`; register it in `project.godot` before `SaveManager`.
2. `go_to(path)` calls `get_tree().change_scene_to_file(path)` and records the current scene in `return_scene`.
3. `go_back()` returns to `return_scene` if it exists, otherwise the main menu.
4. Every screen except Main Menu has a Back button wired to `go_back()` or an explicit parent path.
5. Gameplay reads `GameSession.selected_beatmap`; if null, fall back to a built-in test chart and log a warning.
6. Rank screen Back → song browser.
7. Upload wizard completion → editor; editor Back → song browser.
8. Settings Back → previous screen.
9. Pause menu Quit → song browser, and always unpauses before changing scenes.

## Acceptance Criteria

- [ ] Main Menu → Browser → Gameplay → Rank → Browser works.
- [ ] Upload → Editor → Browser → Gameplay works.
- [ ] Every screen except Main Menu has a working Back path.
- [ ] No transition leaves `get_tree().paused == true`.
- [ ] Missing `selected_beatmap` does not crash gameplay.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/core/game_session.gd
godot --headless --path . --quit-after 300
~~~

## Pitfalls

- Do not keep a stack of scene paths; one `return_scene` is enough for this game.
- Do not change scenes while paused without setting `paused = false` first.
- Do not rely on autoload initialization order; `SaveManager` may be ready after `GameSession`.

## Handoff

Tasks 6 and 7 add score display and pause on top of this flow.
