# Task 1 — Main Menu

> **Phase:** Phase 5 — Menu System & Persistence  
> **Status:** ⬜ TODO  
> **Issue:** #86  
> **Branch:** `feature/p5-task1-main-menu`  
> **Depends on:** Phase 4 complete  
> **Blocks:** Tasks 2, 5

## Goal

Create the title screen with Play, Upload, Settings, and Quit, full keyboard focus, and correct scene transitions.

## Non-goals

- No song list; Task 2.
- No settings UI; Task 3.
- No animations; Task 8.

## Preconditions

- `docs/00-project-contracts.md` read.
- All target scenes exist or are stubbed: `song_browser.tscn`, `upload_wizard.tscn`, `settings.tscn`.

## Files and Contracts

- `scenes/main_menu.tscn` — built by `tools/builders/main_menu_builder.gd`.
- `scripts/ui/main_menu.gd` — `extends Control`.
- `project.godot` — set `run/main_scene` to `res://scenes/main_menu.tscn`.

Public API / data shape:

~~~
extends Control

@onready var play_button: Button = $ButtonBox/PlayButton
@onready var upload_button: Button = $ButtonBox/UploadButton
@onready var settings_button: Button = $ButtonBox/SettingsButton
@onready var quit_button: Button = $ButtonBox/QuitButton

func _ready() -> void
func _on_play_pressed() -> void
func _on_upload_pressed() -> void
func _on_settings_pressed() -> void
func _on_quit_pressed() -> void
~~~

## Implementation Steps

1. Build the scene with the node tree below; set `owner = root` for every node.
2. Anchor the root to full rect; use a dark background `ColorRect` and a centered `VBoxContainer`.
3. Set the title label to `MusicMahem` with font size 64.
4. In `_ready()`, call `play_button.grab_focus()` so keyboard/gamepad navigation works out of the box.
5. Play → `get_tree().change_scene_to_file("res://scenes/song_browser.tscn")`.
6. Upload → `get_tree().change_scene_to_file("res://scenes/upload_wizard.tscn")`.
7. Settings → `get_tree().change_scene_to_file("res://scenes/settings.tscn")`.
8. Quit → `get_tree().quit()`.
9. Set `run/main_scene` to `res://scenes/main_menu.tscn` in `project.godot`.
10. Add a `VersionLabel` showing `ProjectSettings.get_setting("application/config/version")`.

## Acceptance Criteria

- [ ] Launching the project opens the main menu, not gameplay.
- [ ] All four buttons navigate or quit.
- [ ] Keyboard focus starts on Play; arrow keys and Enter work.
- [ ] No scene transition produces a missing-scene error.
- [ ] The version label matches `project.godot`.

## Verification

~~~
godot --headless --path . -s res://tools/builders/main_menu_builder.gd
godot --headless --path . --check-only -s res://scripts/ui/main_menu.gd
godot --headless --path . --quit-after 180
~~~

## Pitfalls

- Do not connect buttons in the `.tscn`; connect in `_ready()` or use builder-time connections.
- Do not call `change_scene_to_file` with a path that does not exist; create stubs first.
- Do not leave `run/main_scene` pointing at gameplay after this task.

## Handoff

Task 5 wires the full navigation graph.
