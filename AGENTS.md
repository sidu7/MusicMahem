# Godot 4.x Engine & GDScript Directives

## CRITICAL: Scene File Generation (.tscn)
- NEVER attempt to hand-write or manually edit raw `.tscn` text files.
- To create scenes or build node hierarchies, generate a temporary `@tool extends SceneTree` GDScript inside `res://tools/builders/` that instantiates nodes programmatically and uses `ResourceSaver.save(packed_scene, path)`.
- Always assign `child.owner = root` for every node added via `add_child()`, or the node will fail to serialize into the `.tscn`.
- Execute the builder headlessly via Godot CLI:
  `godot --headless -s res://tools/builders/<builder_script>.gd`
- Clean up or retain the builder script once verified.

## GDScript 2.0 Syntax Rules (STRICT)
- Target: Godot 4.x ONLY. Do NOT emit deprecated Godot 3.x patterns.
- Node Types: Use `CharacterBody2D` / `CharacterBody3D` (never `KinematicBody`).
- Physics:
  - Assign `velocity` directly.
  - Call `move_and_slide()` with NO arguments (never pass velocity or floor vectors).
- Annotations:
  - Always use `@export`, `@onready`, `@rpc`, `@tool`.
  - Never use old keyword syntax (e.g., `export var`).
- Signals:
  - Modern callable syntax ONLY: `button.pressed.connect(_on_button_pressed)`.
  - Never use string-based connections: `connect("pressed", self, "_on_button_pressed")`.
- Instantiation:
  - Call `packed_scene.instantiate()`, never `.instance()`.
- Static Typing:
  - Enforce explicit typing on all variables, function parameters, and return types:
    `func take_damage(amount: float) -> void:`

## Verification & Error Correction Loop
- After writing or modifying scripts, run headless validation:
  `godot --headless --check-only -s <path_to_script>.gd`
- If syntax or runtime errors are reported, inspect the Godot engine error backtrace, locate the invalid method/property, and resolve it before proceeding.