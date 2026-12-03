# Task 3 — Settings Screen

> **Phase:** Phase 5 — Menu System & Persistence  
> **Status:** ⬜ TODO  
> **Issue:** #87  
> **Branch:** `feature/p5-task3-settings`  
> **Depends on:** Task 4  
> **Blocks:** Task 7

## Goal

Let the player rebind left/right keys, change scroll speed and volumes, toggle cat SFX, and persist the changes.

## Non-goals

- No graphics quality settings.
- No controller remapping.

## Preconditions

- `SaveManager` is an autoload with `settings` and `save_settings()`.
- `AudioManager` exposes `set_music_volume_db` and `set_sfx_volume_db`.

## Files and Contracts

- `scenes/settings.tscn` — built by `tools/builders/settings_builder.gd`.
- `scripts/ui/settings.gd` — `extends Control`.

Public API / data shape:

~~~
extends Control

var _capturing: String = ""   # "" | "left" | "right"

@onready var left_key_button: Button = $Grid/LeftKeyButton
@onready var right_key_button: Button = $Grid/RightKeyButton
@onready var scroll_slider: HSlider = $Grid/ScrollSpeedSlider
@onready var music_slider: HSlider = $Grid/MusicSlider
@onready var sfx_slider: HSlider = $Grid/SfxSlider
@onready var cat_sfx_check: CheckBox = $Grid/CatSfxCheck

func _ready() -> void
func _load_from_settings() -> void
func _apply_and_save() -> void
func _reset_defaults() -> void
func _input(event: InputEvent) -> void
~~~

## Implementation Steps

1. Build a two-column `GridContainer`: label + control for each setting.
2. Left/Right key buttons display the current key name via `OS.get_keycode_string(keycode)`.
3. Clicking a key button sets `_capturing`; the next `InputEventKey` with `pressed == true` and `echo == false` becomes the new `physical_keycode`.
4. Ignore modifier-only keys and `Escape` while capturing (Escape cancels capture).
5. Scroll speed slider range `0.5..2.0`, step `0.1`; volumes `-40..0` dB, step `1`.
6. Cat SFX checkbox toggles `cat_sfx_enabled`.
7. Save button writes through `SaveManager`, applies keybinds, applies audio volumes, and shows `Saved!`.
8. Reset button restores the contract defaults and updates the controls.
9. Back button returns to the previous screen (`GameSession.return_scene`, default `res://scenes/main_menu.tscn`).
10. Validate that left and right keys are different; if equal, show an error and do not save.

## Acceptance Criteria

- [ ] Changing a key and saving rebinds the action immediately.
- [ ] Scroll speed and volumes persist after a restart.
- [ ] Left and right cannot be bound to the same key.
- [ ] Escape cancels key capture without changing the binding.
- [ ] Reset restores D/K, 1.0, -10 dB, -6 dB, cat SFX on.

## Verification

~~~
godot --headless --path . -s res://tools/builders/settings_builder.gd
godot --headless --path . --check-only -s res://scripts/ui/settings.gd
godot --headless --path . --quit-after 180
~~~

## Pitfalls

- Do not accept `event.echo`; holding a key must not cycle bindings.
- Do not store key names; store `physical_keycode` integers.
- Do not apply settings only on restart; apply immediately and persist.
- Do not let the Back button save implicitly; only Save persists.

## Handoff

Task 7's pause menu reuses this scene or its save logic.
