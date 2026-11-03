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

---

## 5. GitHub Workflow & Task Management

### Issue Mapping
- Each `docs/<phase-folder>/task-NN-<slug>.md` has a corresponding GitHub Issue.
- Issues are labeled with the phase tag (`phase-1` … `phase-6`) and category (`core`, `gameplay`, `audio`, `ui`, `polish`, `bug`).
- Issues are assigned to milestones matching their phase (6 milestones total).

### Per-Task Branching Strategy
- **Never commit directly to `main`.** Always work on a feature branch.
- Branch naming convention: `feature/pN-taskM-short-title`
  - Example: `feature/p1-task1-project-structure`
  - Example: `feature/p3-task2-auto-chart`
- Branch off the latest `main` before starting any task.

### Per-Task Implementation Cycle
1. **Open the issue** — read the task doc referenced in the issue body.
2. **Branch**: `git checkout main && git pull origin main && git checkout -b feature/pN-taskM-title`
3. **Implement** — follow AGENTS.md sections 2–4 (scene architecture, GDScript idioms, verification loop).
4. **Self-test** — run Godot headless syntax check and a brief test run.
5. **Commit**: `git add . && git commit -m "feat: brief description"` (use conventional commits format).
6. **Push & PR**: `git push origin feature/pN-taskM-title && gh pr create --title "feat: brief description" --body "Closes #<issue-number>" --label phase-N`
   - The PR template (`.github/pull_request_template.md`) provides a review checklist.
7. **Merge** — squash-merge to `main` after the PR is approved or self-merged.
8. **Cleanup**: `git checkout main && git branch -d feature/pN-taskM-title`

### `gh` CLI PATH (Windows)
`gh` is installed at `C:\Program Files\GitHub CLI\gh.exe` but may not be on PATH.
Prepend it at the start of any session:
```powershell
$env:Path += ";C:\Program Files\GitHub CLI"
```