# Task 10 — Export Presets

> **Phase:** Phase 6 — Cat Theme & Polish  
> **Status:** ⬜ TODO  
> **Issue:** #102  
> **Branch:** `feature/p6-task10-export-presets`  
> **Depends on:** Tasks 1–9  
> **Blocks:** Task 11

## Goal

Add Windows x86_64 and Android arm64 export presets, verify builds launch, and document any missing SDK/template blocker.

## Non-goals

- No code signing or store publishing.
- No iOS export.

## Preconditions

- Godot export templates for 4.7.2 are installed, or the task will be marked blocked with the exact error.
- Android SDK/JDK are configured for Android export, or the task will be marked blocked.

## Files and Contracts

- `export_presets.cfg` — Windows Desktop and Android presets.
- `build/` — output directory, gitignored.
- `icon.svg` — project icon, referenced by both presets.
- `.gitignore` — add `build/`.

Public API / data shape:

~~~
# Required export commands
godot --headless --path . --export-release "Windows Desktop" build/MusicMahem.exe
godot --headless --path . --export-debug "Android" build/MusicMahem.apk
~~~

## Implementation Steps

1. Add `build/` to `.gitignore`.
2. Create `export_presets.cfg` with two presets named exactly `Windows Desktop` and `Android`.
3. Windows: `binary_format/architecture="x86_64"`, embed PCK off, console wrapper off.
4. Android: `architectures/arm64-v8a=true`, `architectures/armeabi-v7a=false`, package name `com.musicmahem.game`, orientation `landscape`, min SDK 24.
5. Set the app icon and the 1280×720 landscape orientation.
6. Run both export commands from the project root.
7. Launch the Windows build and play one song.
8. Install the APK on a device or emulator and verify touch input.
9. If templates or the Android SDK are missing, record the exact command output in the task report and set status `BLOCKED`; do not claim success.

## Acceptance Criteria

- [ ] `build/MusicMahem.exe` exists and launches.
- [ ] `build/MusicMahem.apk` exists and installs.
- [ ] Windows build plays a song with keyboard input.
- [ ] Android build plays a song with touch input.
- [ ] No missing-resource errors at launch.
- [ ] Any environment blocker is documented with the exact error.

## Verification

~~~
godot --headless --path . --export-release "Windows Desktop" build/MusicMahem.exe
godot --headless --path . --export-debug "Android" build/MusicMahem.apk
Get-ChildItem build
~~~

## Pitfalls

- Do not commit `build/`.
- Do not invent export preset keys; generate them once from the editor if unsure, then copy the structure.
- Do not mark the task done if the APK was not installed and launched.

## Handoff

Task 11 runs the release builds through the full flow.
