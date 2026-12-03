# Task 2 — Song Browser

> **Phase:** Phase 5 — Menu System & Persistence  
> **Status:** ⬜ TODO  
> **Issue:** none (tracked under #86)  
> **Branch:** `feature/p5-task2-song-browser`  
> **Depends on:** Tasks 1, 4  
> **Blocks:** Task 6

## Goal

List every valid beatmap in `user://beatmaps/` with title, artist, difficulty, and best score; selecting one starts gameplay.

## Non-goals

- No editing; Phase 4 editor.
- No deletion UI.

## Preconditions

- `Beatmap` can load JSON files.
- `SaveManager` provides best scores.
- `GameSession.selected_beatmap` exists.

## Files and Contracts

- `scenes/song_browser.tscn` — built by `tools/builders/song_browser_builder.gd`.
- `scripts/ui/song_browser.gd` — `extends Control`.
- `scenes/song_row.tscn` — one row per chart (optional; a Button with a label is enough).

Public API / data shape:

~~~
extends Control

signal song_selected(beatmap: Beatmap)

@onready var song_list: VBoxContainer = $ScrollContainer/SongList
@onready var empty_label: Label = $EmptyLabel

func refresh() -> void
func _load_beatmaps() -> Array[Beatmap]
func _add_row(beatmap: Beatmap) -> void
func _on_row_pressed(beatmap: Beatmap) -> void
~~~

## Implementation Steps

1. Create `user://beatmaps/` if missing.
2. Scan `DirAccess.open("user://beatmaps")`; accept only `*.json`; load each with `Beatmap.load_from_file()`.
3. Skip invalid files with `push_warning` and continue; never abort the whole list.
4. Sort entries by title, then difficulty order Easy < Normal < Hard < Expert.
5. For each entry, create a `Button` row with text `"<title> — <artist> [<difficulty>]  Best: <score>"`.
6. If the score is missing, show `Best: —`.
7. On press, set `GameSession.selected_beatmap = beatmap` and change to `res://scenes/gameplay.tscn`.
8. Show `EmptyLabel` (`No charts yet. Upload a song to get started.`) when the list is empty.
9. Wire `BackButton` to `res://scenes/main_menu.tscn`.

## Acceptance Criteria

- [ ] All valid JSON charts appear once.
- [ ] Invalid JSON files are skipped with a warning, not a crash.
- [ ] Rows show title, artist, difficulty, and best score.
- [ ] Selecting a row loads that beatmap in gameplay.
- [ ] Empty folder shows the empty state and a working Back button.

## Verification

~~~
godot --headless --path . -s res://tools/builders/song_browser_builder.gd
godot --headless --path . --check-only -s res://scripts/ui/song_browser.gd
godot --headless --path . --quit-after 180
~~~

## Pitfalls

- Do not scan `res://beatmaps/`; user charts live in `user://beatmaps/`.
- Do not free and rebuild rows without clearing the container first; use `queue_free()` on old children and clear immediately.
- Do not assume every JSON file is a valid v1 beatmap.

## Handoff

Task 6 shows the saved best score and highlights new records.
