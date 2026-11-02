# 14 — Project Configuration

## 14a — `project.godot`

This is the core project configuration file. All settings below should be written to `project.godot` when the project is initialized.

```ini
; project.godot — MusicMahem
; Generated for Godot 4.3+

[application]

config/name="MusicMahem"
config/version="1.0.0"
run/main_scene="res://scenes/main_menu.tscn"
config/features=PackedStringArray("4.3", "Forward Plus")

[display]

window/size/viewport_width=1280
window/size/viewport_height=720
window/stretch/mode="canvas_items"
window/stretch/aspect="keep"
window/handheld/orientation=1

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

[autoload]

AudioManager="*res://scripts/core/audio_manager.gd"
SaveManager="*res://scripts/data/save_manager.gd"

[rendering]

renderer/rendering_method="forward_plus"
```

### Notes
- **`config/features`**: Includes "4.3" and "Forward Plus" to ensure the engine version check passes.
- **`window/stretch/mode`**: `canvas_items` for UI scaling without distortion.
- **`window/stretch/aspect`**: `keep` to maintain the 16:9 aspect ratio.
- **`autoload`**: `AudioManager` and `SaveManager` are auto-loaded singletons accessible from any scene.

---

## 14b — Export Presets

### Windows Desktop (Primary)

```ini
; Export Preset: Windows Desktop
platform/windows/architecture="x86_64"
application/name="MusicMahem"
application/icon="res://icon.svg"
application/version="1.0.0"
customization/main_icon=""
customization/minimal_build=false
customization/standalone=true
customization/embed_pck=true
```

### Android (Secondary)

```ini
; Export Preset: Android
platform/android/dpi_sparse_array=PackedStringArray("ldpi", "mdpi", "hdpi", "xhdpi", "xxhdpi", "xxxhdpi")
platform/android/architectures=156
platform/android/one_file_apk=true
platform/android/apk_name_base="musicmahem"
platform/android/icon=42
platform/android/use_custom_apk_name=false
platform/android/expansion_enabled=false
platform/android/expansion_salt=0
platform/android/expansion_skey=""
platform/android/application/use_app_bundle=true
```

---

## 14c — Audio Bus Layout

Set up in the Audio Bus Layout (Project → Project Settings → Audio):

| Bus | Purpose | Default Volume |
|-----|---------|---------------|
| Master | All audio mixed here | 0 dB |
| Music | AudioStreamPlayer (songs) | 0 dB |
| SFX | Hit sounds, button clicks | 0 dB |
| UI | Menu navigation sounds | -6 dB |

---

## 14d — Theme (Placeholder)

Use the default Godot theme for Phase 1. Override with custom fonts/colors in Phase 6.

```gdscript
# In project.godot or theme override
[theme]

Theme/theme_items_override="res://themes/default_theme.tres"
```

### Default Theme (Placeholder)

| Property | Value |
|----------|-------|
| Font | Default Godot Font |
| Font Size | 16 (normal), 24 (large), 32 (title) |
| Button BG | `#E0E0E0` |
| Button FG | `#1A1A2E` |
| Button Hover BG | `#F0F0F0` |
| Label FG | `#FFFFFF` |
| Panel BG | `#2A2A3E` |
| Progress Bar FG | `#5B9BD5` |
| Progress Bar BG | `#404060` |

---

## 14e — Icons

Place a placeholder icon at `res://icon.svg` for the Windows executable.

```xml
<!-- icon.svg — Placeholder cat paw -->
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128">
  <rect width="128" height="128" fill="#1A1A2E"/>
  <circle cx="64" cy="70" r="35" fill="#FF3B3B"/>
  <circle cx="35" cy="40" r="12" fill="#FF3B3B"/>
  <circle cx="93" cy="40" r="12" fill="#FF3B3B"/>
  <circle cx="45" cy="30" r="8" fill="#3B8BFF"/>
  <circle cx="83" cy="30" r="8" fill="#3B8BFF"/>
</svg>
```
