# Task 8 — Save Beatmap

> **Phase:** Phase 4 — Beatmap Editor  
> **Status:** ⬜ TODO  
> **Issue:** #84  
> **Branch:** `feature/p4-task8-save-beatmap`  
> **Depends on:** Tasks 1–7  
> **Blocks:** Phase 5

## Goal

Save the edited chart to `user://beatmaps/` with validation, overwrite confirmation, and user feedback.

## Non-goals

- No export to `res://`.
- No cloud sync.

## Preconditions

- `Beatmap.save_to_file()` works.
- Editor owns the current `Beatmap`.

## Files and Contracts

- `scripts/ui/beatmap_editor.gd` — `save()`.
- `scripts/core/beatmap.gd` — validation messages.

Public API / data shape:

~~~
func beatmap_path() -> String:
    return "user://beatmaps/%s_%s.json" % [beatmap.id, beatmap.difficulty.to_lower()]

func save() -> void:
    if beatmap == null:
        save_failed.emit("No beatmap loaded")
        return
    var errors: PackedStringArray = beatmap.validate()
    if not errors.is_empty():
        save_failed.emit("; ".join(errors))
        return
    beatmap.sort_notes()
    var err: Error = beatmap.save_to_file(beatmap_path())
    if err != OK:
        save_failed.emit("Could not save: %s" % error_string(err))
        return
    GameSession.selected_beatmap = beatmap
    save_completed.emit(beatmap_path())
~~~

## Implementation Steps

1. Create `user://beatmaps/` with `DirAccess.make_dir_recursive_absolute` before writing.
2. Call `beatmap.validate()`; on errors, show them in `ErrorDialog` and do not write.
3. If the target file exists, show a confirmation dialog before overwriting.
4. Write via `Beatmap.save_to_file()`; never write partial JSON by hand.
5. On success, show a `Saved!` label for 1.5 s and update `GameSession.selected_beatmap`.
6. On failure, show the error string from `error_string(err)`.
7. Wire the Save button and `Ctrl+S` to `save()`.

## Acceptance Criteria

- [ ] Saving creates `user://beatmaps/<id>_<difficulty>.json`.
- [ ] Reloading the file restores identical notes and metadata.
- [ ] Invalid charts are rejected with a readable message.
- [ ] Overwrite requires confirmation.
- [ ] Success and failure both give visible feedback.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/beatmap_editor.gd
godot --headless --path . --quit-after 180
~~~

## Pitfalls

- Do not save to `res://beatmaps/`; exported builds are read-only.
- Do not use `to_lower()` on the whole path; only the difficulty segment is lowercased.
- Do not mark save as successful before checking the `Error` return.

## Handoff

Phase 5 song browser scans `user://beatmaps/`.
