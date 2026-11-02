# 07 — Input System

## 07a — Input Actions (project.godot)

All gameplay keys are defined as InputActions in `project.godot` so they can be rebound from the settings menu.

```ini
[input]
left_action={
 "deadzone":0.5,
 "events":[
  Object(InputEventKey, ... "keycode":45, "pressed":true, "device":-1),
  Object(InputEventKey, ... "keycode":41, "pressed":true, "device":-1)
 ]
}
right_action={
 "deadzone":0.5,
 "events":[
  Object(InputEventKey, ... "keycode":38, "pressed":true, "device":-1),
  Object(InputEventKey, ... "keycode":42, "pressed":true, "device":-1)
 ]
}
ui_cancel={
 "deadzone":0.5,
 "events":[
  Object(InputEventKey, ... "keycode":4162271, "pressed":true, "device":-1)
 ]
}
ui_select={
 "deadzone":0.5,
 "events":[
  Object(InputEventKey, ... "keycode":32, "pressed":true, "device":-1)
 ]
}
```

**Keycodes reference:**
- `45` = D key (ASCII)
- `38` = K key (ASCII)
- `41` = Left Arrow
- `42` = Right Arrow
- `4162271` = Escape (KEY_ESCAPE)
- `32` = Spacebar

---

## 07b — Keybind Settings (`settings.gd`)

### Purpose
Allows the user to rebind LEFT and RIGHT keys. Settings are persisted in `user://savegame/settings.cfg`.

### File Paths
- Script: `scripts/menus/settings.gd`

### Settings Configuration

```ini
[controls]
left_key=45
right_key=38

[gameplay]
scroll_speed_multiplier=1.0
master_volume_db=0.0
music_volume_db=0.0
sfx_volume_db=0.0

[display]
viewport_width=1280
viewport_height=720
```

### Rebinding Logic

```gdscript
func _on_left_keybind_pressed() -> void:
    waiting_for_input = true
    input_action_to_bind = "left_action"
    keybind_button_text = "Press key for LEFT..."

func _unhandled_input(event: InputEvent) -> void:
    if waiting_for_input and event is InputEventKey and event.pressed:
        # Create new InputEventKey with the pressed key
        var new_event = InputEventKey.new()
        new_event.keycode = event.keycode
        new_event.pressed = true

        # Replace the action's events
        var action_events = InputMap.action_get_events(input_action_to_bind)
        action_events.clear()
        action_events.append(new_event)
        InputMap.action_add_event(input_action_to_bind, new_event)

        waiting_for_input = false
        keybind_button_text = OS.keycode_to_string(event.keycode)
        save_settings()
```

### Saving Settings

```gdscript
func save_settings() -> void:
    var config = ConfigFile.new()
    config.set_value("controls", "left_key", InputMap.action_get_events("left_action")[0].keycode)
    config.set_value("controls", "right_key", InputMap.action_get_events("right_action")[0].keycode)
    config.set_value("gameplay", "scroll_speed_multiplier", scroll_speed_slider.value)
    config.set_value("audio", "master_volume_db", audio_bus_volumes[0])
    config.save("user://savegame/settings.cfg")
```

### Loading Settings

```gdscript
func load_settings() -> void:
    var config = ConfigFile.new()
    var err = config.load("user://savegame/settings.cfg")
    if err != OK:
        return  # Use defaults

    # Apply saved values
    scroll_speed_slider.value = config.get_value("gameplay", "scroll_speed_multiplier", 1.0)
    # ... load volumes
```

---

## 07c — Mobile Input (Future — Android)

When targeting Android, input will switch to touch-based:

```gdscript
func _input(event: InputEvent) -> void:
    if OS.has_feature("android"):
        if event is InputEventScreenTouch:
            var touch_x = event.position.x
            var screen_half = get_viewport_rect().size.x / 2.0

            if touch_x < screen_half:
                process_hit(NoteBase.NoteType.LEFT)
            else:
                process_hit(NoteBase.NoteType.RIGHT)
```

- **Left half of screen** → LEFT
- **Right half of screen** → RIGHT
- Touch areas should be generous (at least 60px tall) for accuracy.

---

## 07d — Pause & Menu Shortcuts

| Key | Action | Scenes |
|-----|--------|--------|
| Escape | Pause / Resume / Open pause menu | Gameplay |
| Tab | Return to song browser | Gameplay, Editor |
| Space | Play / Pause | Editor |
| D | Hit LEFT note | Gameplay |
| K | Hit RIGHT note | Gameplay |

Pause menu (future addition) overlays the gameplay scene:
```
CanvasLayer — PauseMenu
├── "PAUSED" title
├── ResumeButton
├── RetryButton
└── BackToMenuButton
```
