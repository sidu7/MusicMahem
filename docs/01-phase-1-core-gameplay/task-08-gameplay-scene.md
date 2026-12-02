# Task 8 — Gameplay Scene

> **Phase:** Phase 1 — Core Gameplay  
> **Status:** 🟡 PARTIAL — scene must be rebuilt (R4)  
> **Issue:** #59  
> **Branch:** `feature/p1-task8-gameplay-scene`  
> **Depends on:** Tasks 2–7, 9  
> **Blocks:** Phase 2

## Goal

Build `scenes/gameplay.tscn` from a builder so the root script, note container, drum, hit zone, HUD, and judgment are all present and serialized.

## Non-goals

- No menus.
- No hand-editing the scene file.

## Preconditions

- Tasks 2–7 and 9 complete.
- Read the scene builder rules in `docs/00-project-contracts.md`.

## Files and Contracts

- `tools/builders/gameplay_builder.gd` — `extends SceneTree`.
- `scenes/gameplay.tscn` — generated output.

Public API / data shape:

~~~
Gameplay (Node2D, gameplay.gd, group "gameplay")
├── Background (ColorRect)
├── LaneContainer (Node2D)
│   ├── LaneBackground
│   ├── LaneTopBorder
│   ├── LaneBottomBorder
│   └── LaneRightBorder
├── CaptureWindow (Node2D) at (280, 360)
│   ├── CaptureFrame
│   └── CaptureInner
├── Drum (drum.tscn) at (280, 360)
├── NoteContainer (Node2D)
├── Effects (Node2D)
└── UILayer (CanvasLayer)
    ├── HUD (hud.tscn)
    └── Judgment (judgment.tscn)
~~~

## Implementation Steps

1. Create `gameplay_builder.gd`; instantiate the root, set its script to `gameplay.gd`, and add it to group `"gameplay"`.
2. Add the background, lane, capture window, drum, note container, effects, and UI layer in that order.
3. Set `owner = root` for every direct/indirect node you create. For instanced HUD/Judgment, set `instance.owner = root`.
4. Place the drum at `(280, 360)`; place the capture window at `(280, 360)`.
5. Pack and save to `res://scenes/gameplay.tscn`.
6. Run the builder headless and inspect the saved scene for the root script and both UI instances.
7. Run the project headless for 600 frames; confirm note spawn prints and no errors.

## Acceptance Criteria

- [ ] Saved scene root has `gameplay.gd`.
- [ ] Saved scene contains `Drum`, `NoteContainer`, `Effects`, `UILayer/HUD`, and `UILayer/Judgment`.
- [ ] Drum position is `(280, 360)`.
- [ ] The scene runs and spawns notes.
- [ ] No `owner` warnings and no missing instanced scenes.

## Verification

~~~
godot --headless --path . -s res://tools/builders/gameplay_builder.gd
godot --headless --path . --quit-after 600
~~~

## Pitfalls

- Setting `owner` to an intermediate CanvasLayer prevents serialization.
- Do not hand-edit the generated `.tscn`; change the builder and rebuild.
- Do not leave the old drum at `(640, 600)`.

## Handoff

This scene is the base for Phase 2 effects and Phase 5 pause/rank overlays.
