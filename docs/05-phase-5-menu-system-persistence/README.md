# Phase 5 — Menu System & Persistence

> **Status:** ⬜ Not started. **Blocked by Phase 4.**

Read `docs/00-project-contracts.md` first.

**Goal:** Complete the user flow from main menu to saved scores, with persistent settings and high scores.

---

## Navigation Map

~~~
MainMenu
├── Play → SongBrowser → Gameplay → RankScreen → SongBrowser
├── Upload → UploadWizard → BeatmapEditor → SongBrowser
├── Settings → MainMenu
└── Quit → exit

Gameplay
└── Escape → PauseMenu → Resume / Settings / Quit to Menu
~~~

Scene paths:
- `res://scenes/main_menu.tscn`
- `res://scenes/song_browser.tscn`
- `res://scenes/settings.tscn`
- `res://scenes/upload_wizard.tscn`
- `res://scenes/beatmap_editor.tscn`
- `res://scenes/gameplay.tscn`
- `res://scenes/rank_screen.tscn`
- `res://scenes/pause_menu.tscn`

Use `get_tree().change_scene_to_file(path)`. Do not build a custom navigation stack for Phase 5.

---

## Task Order

| # | Task | Primary files | Depends on |
|---|------|---------------|------------|
| 1 | Main menu | `scenes/main_menu.tscn`, `scripts/ui/main_menu.gd` | Phase 4 |
| 2 | Song browser | `scenes/song_browser.tscn`, `scripts/ui/song_browser.gd` | 4 |
| 3 | Settings | `scenes/settings.tscn`, `scripts/ui/settings.gd` | 4 |
| 4 | Save manager | `scripts/core/save_manager.gd` | — |
| 5 | Navigation | all scenes + `GameSession` | 1–4 |
| 6 | High scores | rank screen + browser + save manager | 2, 4 |
| 7 | Pause menu | `scenes/pause_menu.tscn`, `scripts/ui/pause_menu.gd` | 3 |
| 8 | Menu polish | `scripts/ui/ui_button_anim.gd` | 1–7 |

Canonical issues: **#86–#92**. The canonical set has 7 issues for 8 tasks; Song Browser (Task 2) has no dedicated issue — track it under #86 (main menu) or #90 (high scores).

---

## Persistence Rules

- `SaveManager` is an autoload; it loads settings on `_ready()`.
- Settings: `user://settings.json`; scores: `user://scores.json`.
- Writes are atomic: write `<file>.tmp`, then `DirAccess.rename_absolute(tmp, final)`.
- On parse/read failure, log a warning and use defaults; never crash.
- Scores are keyed by `<beatmap.id>_<difficulty_lowercase>`.
- Save a score only when the new score is **strictly greater** than the stored best.
- `GameSession.last_results` carries results from gameplay to rank screen.

---

## Integration Test (Phase 5 exit)

1. Launch into Main Menu.
2. Play → Browser → select a song → Gameplay → Rank → Browser.
3. Confirm the score is saved and shown as best in the browser.
4. Beat the score; confirm “NEW HIGH SCORE!”.
5. Upload → Editor → Save → Browser → play the new chart.
6. Change keybinds, scroll speed, and volumes; restart; confirm they persist.
7. Press Escape in gameplay; confirm pause, resume, settings, and quit-to-menu.
8. Confirm no dead ends: every screen except Main Menu has Back.

**Exit:** all Phase 5 exit criteria in `docs/implementation-phases.md` pass.

---

## Common Pitfalls

- Do not use `res://` for user data; exported builds are read-only.
- `get_tree().paused = true` pauses nodes with `PROCESS_MODE_PAUSABLE` (default). Set the pause menu to `PROCESS_MODE_WHEN_PAUSED`.
- Pause the audio explicitly; `get_tree().paused` does not pause `AudioStreamPlayer` unless its process mode is pausable.
- When resuming, reset the gameplay delta/timing reference to avoid a jump.
- Keybind capture must ignore `event.echo` and only accept `InputEventKey` with `pressed == true`.
- Do not connect button signals multiple times on scene reload; use `_ready()` once per scene.
