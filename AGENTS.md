# Godot 4.x & OpenCode Agent Directives

## 1. Engine & Environment Target
- Engine: Godot 4.x (GDScript 2.0). Never produce Godot 3.x syntax.
- Execution Environment: Local `llama-server` + `@coding-solo/godot-mcp` + headless Godot CLI.

---

## 2. Scene Architecture & .tscn Integrity (STRICT)
- Hand-editing raw `.tscn` files is prohibited: Do not write complex multi-node `.tscn` files directly in text diffs; missing UIDs, corrupted sub-resource IDs, and incorrect parent paths break Godot parsing.
- Scene Generation Pattern:
  1. Author a dedicated programmatic builder script extending `SceneTree` at `res://tools/builders/<scene_name>_builder.gd`.
  2. Instantiate nodes, set properties, assign scripts, and construct hierarchies via code.
  3. Set Ownership: For every child node added, explicitly assign `node.owner = root` (nodes lacking `owner` will not be serialized).
  4. Pack & Save: Use `var scene = PackedScene.new(); scene.pack(root); ResourceSaver.save(scene, "res://scenes/<scene_name>.tscn")`.
  5. Build Headless: Run `godot --headless -s res://tools/builders/<scene_name>_builder.gd`.
- Small Diffs: Only edit existing `.tscn` files directly for trivial 1-line property adjustments where internal UIDs and parent paths remain untouched.

---

## 3. GDScript 2.0 Idioms & Best Practices
- Strict Static Typing: Add type hints to all variables, constants, parameters, and function return values:
  `var speed: float = 250.0`
  `func take_damage(amount: int) -> bool:`
- Node References & Coupling:
  - Architecture: Follow "Signal up, call down" (parents call child methods; children emit signals to notify parents).
  - References: Prefer typed `@onready var bar: ProgressBar = $UI/Bar` or `%UniqueName` syntax for critical nodes.
  - Avoid Fragile Paths: Never use deep relative paths like `get_parent().get_parent()`.
- Signals:
  - Declaration: Typed signals only: `signal health_changed(new_health: int)`.
  - Connection: Use `signal_name.connect(_on_handler)`. Never use string-based connections (`connect("signal", ...)`).
  - Emission: Use `signal_name.emit(...)`. Never use `emit_signal(...)`.
- Physics & Character Movement:
  - Nodes: `CharacterBody2D` or `CharacterBody3D` (never `KinematicBody`).
  - Movement: Modify `velocity` vector directly; call `move_and_slide()` with NO arguments.
- Instantiation & Memory:
  - Instantiation: Use `PackedScene.instantiate()`, never `.instance()`.
  - Null Checking: Use `is_instance_valid(node)` when checking potentially freed objects, never `node != null`.
  - Coroutines: Use `await object.signal_name`, never `yield()`.
  - Loading: Use `preload()` for compile-time constants and resources; avoid calling `load()` inside `_process` or `_physics_process`.

---

## 4. MCP Tools & Verification Loop
- Autonomous Validation: Never conclude a response without verifying generated scripts.
  1. Syntax Check: Execute headless validation using the MCP server or terminal:
     `godot --headless --check-only -s <path_to_script>.gd`
  2. Parse Errors: If the engine reports script compilation errors or unknown identifiers, read the stderr backtrace, inspect the offending lines, and resolve them immediately.
  3. Project Test Run: When creating game logic, invoke the MCP `run_project` tool for a brief execution run to ensure no null references or missing scene roots trigger a crash on launch.
- Error Handling: If an MCP tool returns an error code or stack trace, treat the traceback as ground-truth engine diagnostics and patch the code before requesting user review.