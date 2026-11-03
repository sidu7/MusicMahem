# Task 10 — Export Presets

## Summary
Create export presets for Windows and Android builds, including project configuration and build verification.

## Description
Set up Godot's export presets so the game can be built as a standalone Windows executable (.exe) and an Android APK. Verify that both builds launch and play correctly.

## Acceptance Criteria
- [ ] Windows export preset configured: target platform "Windows Desktop", architecture x86_64.
- [ ] Android export preset configured: target platform "Android", both arm64 and x86_64.
- [ ] Windows build produces a standalone `.exe` with all resources bundled.
- [ ] Android build produces an `.apk` that installs and runs on a test device.
- [ ] App icon set for both platforms (cat-themed placeholder for Phase 6).
- [ ] `project.godot` settings: window size 1920×1080, borderless window on Windows.
- [ ] Android manifest: required permissions (none extra), orientation locked to landscape.
- [ ] Build completes without errors or missing resource warnings.

## Implementation Notes
Windows preset:
- In Godot editor: Project → Export → Add → Windows Desktop.
- Enable both "Debug" and "Release" build templates.
- App name: "MusicMahem".
- Icon: 256×256 PNG.
- Forward compatibility: enabled.

Android preset:
- In Godot editor: Project → Export → Add → Android.
- Enable both "Debug" and "Release" build templates.
- Package name: `com.musicmahem.game`.
- Orientation: landscape only.
- Custom template: use the Godot Android export template.
- Sign APK with a debug keystore for testing.

Build verification:
1. Export Windows → run `.exe` → play a song → verify all features work.
2. Export Android → install APK → play a song → verify touch input works.

## Dependencies
- All previous phases (gameplay must be functional for export testing)
