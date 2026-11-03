# Task 5 — Menu Navigation

## Summary
Wire up navigation between all menus — ensure seamless transitions between main menu, song browser, gameplay, rank screen, settings, upload wizard, and beatmap editor.

## Description
This task connects all the individual menu scenes into a coherent flow. Each screen knows how to get to the next and previous screens, with consistent back-button behavior.

## Acceptance Criteria
- [ ] Main Menu → Play → Song Browser.
- [ ] Main Menu → Upload → Upload Wizard → (optional) Beatmap Editor → Song Browser.
- [ ] Song Browser → Select Song → Gameplay → Rank Screen → Song Browser.
- [ ] Main Menu → Settings → Main Menu.
- [ ] Every screen has a "Back" button (except main menu).
- [ ] Gameplay can be exited to main menu via pause menu.
- [ ] Beatmap editor save → returns to Song Browser.
- [ ] No navigation dead-ends or circular loops.

## Implementation Notes
Use `SceneTree.change_scene_to_file()` for full scene switches.
For passing data between scenes (e.g., selected beatmap), use a shared singleton or global variable:
```gdscript
# In song browser:
Global.selected_beatmap = current_beatmap
get_tree().change_scene_to_file("res://scenes/gameplay.tscn")

# In gameplay.gd:
var chart: Array = Global.selected_beatmap.notes
```
Consider creating a `NavigationManager` singleton for complex navigation logic.
Back buttons always use `get_tree().change_scene_to_file("res://scenes/main_menu.tscn")` or pop from a navigation stack.

## Dependencies
- Phase 5: Task 1 (Main Menu)
- Phase 5: Task 2 (Song Browser)
- Phase 5: Task 3 (Settings)
- Phase 3: Task 3 (Upload Wizard)
- Phase 4: Task 1 (Beatmap Editor)
