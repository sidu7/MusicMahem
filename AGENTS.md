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

### 5.1 GitHub Infrastructure

#### Labels (12 total)
Six **phase labels** identify which development phase an issue/PR belongs to:

| Label | Color | Description |
|-------|-------|-------------|
| `phase-1` | `#2DD4BF` | Phase 1: Core Gameplay |
| `phase-2` | `#38BDF8` | Phase 2: Two-Zone Polish |
| `phase-3` | `#818CF8` | Phase 3: Audio Upload & Auto-Charting |
| `phase-4` | `#A78BFA` | Phase 4: Beatmap Editor |
| `phase-5` | `#F472B6` | Phase 5: Menu System & Persistence |
| `phase-6` | `#FB923C` | Phase 6: Cat Theme & Polish |

Six **category labels** describe the nature of the work:

| Label | Color | Description |
|-------|-------|-------------|
| `core` | `#EF4444` | Core gameplay systems |
| `gameplay` | `#F97316` | Gameplay logic |
| `audio` | `#22C55E` | Audio & beat detection |
| `ui` | `#EAB308` | UI / menus / HUD |
| `polish` | `#EC4899` | Art, SFX, visual polish |
| `bug` | `#DC2626` | Bug fix |

#### Milestones (6 total)
One milestone per phase with a target due date:

| Milestone | Due Date |
|-----------|----------|
| Phase 1: Core Gameplay | 2026-12-07 |
| Phase 2: Two-Zone Polish | 2026-12-14 |
| Phase 3: Audio Upload & Auto-Charting | 2026-12-28 |
| Phase 4: Beatmap Editor | 2027-01-04 |
| Phase 5: Menu System & Persistence | 2027-01-11 |
| Phase 6: Cat Theme & Polish | 2027-01-25 |

#### Templates
| File | Purpose |
|------|---------|
| `.github/ISSUE_TEMPLATE/new-task.md` | Create new implementation tasks |
| `.github/ISSUE_TEMPLATE/bug-report.md` | Report bugs |
| `.github/pull_request_template.md` | PR review checklist |

---

### 5.2 Issue Mapping

Every task doc in `docs/<phase-folder>/task-NN-<slug>.md` has a corresponding GitHub Issue:

- **Issue title format**: `[<phase-folder>] <Task Title>` (e.g., `[01-phase-1-core-gameplay] Input Manager`)
- **Issue body**: Auto-populated from the task doc with Summary, Acceptance Criteria, Dependencies, and a source link back to the task file.
- **Labels**: Each issue receives its phase label (`phase-1` … `phase-6`) and an appropriate category label (`core`, `gameplay`, `audio`, `ui`, `polish`, `bug`).
- **Milestone**: Assigned to the matching phase milestone.

When a new task needs to be tracked, create a GitHub Issue using the `new-task.md` template and link it to the corresponding task doc in `docs/`.

---

### 5.3 Per-Task Branching Strategy

- **Never commit directly to `main`.** Always work on a feature branch.
- **Branch naming convention**: `feature/pN-taskM-short-title`
  - Example: `feature/p1-task4-input-manager`
  - Example: `feature/p3-task3-beatmap-generator`
- Always branch off the latest `main` before starting work.

---

### 5.4 Per-Task Implementation Cycle

Follow this cycle for every task:

1. **Find the existing issue** — issues are pre-created for all tasks. Use `gh issue list --label "phase-N" --limit 50` (or `--search "task-slug"`) to locate the matching issue. Read both the GitHub Issue and the corresponding task doc in `docs/<phase-folder>/task-NN-<slug>.md`. Note the issue number for linking in the PR.
2. **Branch**:
   ```powershell
   git checkout main
   git pull origin main
   git checkout -b feature/pN-taskM-short-title
   ```
3. **Implement** — follow AGENTS.md sections 2–4 (scene architecture, GDScript idioms, MCP verification loop).
4. **Self-test**:
   - Run Godot headless syntax check: `godot --headless --check-only -s <path_to_script>.gd`
   - Run the project headlessly to catch null references or scene root crashes.
5. **Commit** (use conventional commits format):
   ```powershell
   git add .
   git commit -m "feat: brief description of change"
   ```
6. **Push & create PR**:
   ```powershell
   git push origin feature/pN-taskM-short-title
   gh pr create --title "feat: brief description" --body-file <temp-file> --label phase-N
   ```
   The PR body must include a proper summary with these sections:
    - **Summary**: One-line description of what the PR does.
    - **Changes**: Bullet list of all files/directories created or modified.
    - **Acceptance Criteria**: Checklist of all acceptance criteria from the task doc with `[x]` marks.
    - **Source**: Link back to the task doc file path.
    - **Closing reference**: End the body with `Closes #<issue-number>` to link the PR to the existing GitHub issue and trigger auto-close on merge.
    
    Write the PR body to a temporary file before creating the PR. Delete it after the PR is merged.
    
    The PR auto-populates the review checklist from `.github/pull_request_template.md`.
7. **Squash-merge** to `main` after confirming all acceptance criteria are met.
8. **Cleanup**:
   ```powershell
   git checkout main
   git branch -d feature/pN-taskM-short-title
   ```

---

### 5.5 Pull Request & Code Review

All PRs must pass the checklist in `.github/pull_request_template.md`:

- [ ] All acceptance criteria from the linked task doc are met
- [ ] No Godot headless syntax errors (`godot --headless --check-only`)
- [ ] Scene runs without null reference crashes (tested headlessly)
- [ ] Changes are consistent with AGENTS.md directives (Godot 4.x idioms)

**Review expectations:**
- Every PR closes a specific issue (`Closes #<number>`).
- The PR description must reference the task doc path.
- No regression: existing features should continue to work.
- If a PR touches multiple phases, tag all relevant `phase-N` labels.
- Squash-merge to keep `main` clean; each merge corresponds to one completed task.

---

### 5.6 Bug Report Workflow

Bugs are tracked using the `bug-report.md` template:

1. **Create issue** — use the Bug Report template with clear reproduction steps, expected vs. actual behavior, and environment details.
2. **Label**: Apply the `bug` label and the relevant `phase-N` label if the bug is in known code.
3. **Branch & fix**: Follow the per-task implementation cycle (Section 5.4), but use `fix:` instead of `feat:` in the commit message:
   ```powershell
   git commit -m "fix: resolve crash when player hits note off-screen"
   ```
4. **PR**: Close the bug issue with `Closes #<number>`.

---

### 5.7 `gh` CLI PATH (Windows)

`gh` is installed at `C:\Program Files\GitHub CLI\gh.exe` but may not be on PATH.
Prepend it at the start of any session:
```powershell
$env:Path += ";C:\Program Files\GitHub CLI"
```

---

### 5.8 Human Approval Gates

**Always consult the user before performing any of the following actions.** Do not proceed until the user explicitly approves.

| Action | Where it happens |
|--------|-----------------|
| **Create a Git branch** | Section 5.4, step 2 |
| **Create a GitHub Issue** | Section 5.4, step 1 (via `gh issue create`) or Section 5.6, step 1 |
| **Create a Pull Request** | Section 5.4, step 6 |
| **Merge a Pull Request** | Section 5.4, step 7 |

**Consultation process:**
1. Present a summary of what you plan to do (e.g., branch name, issue title/labels, PR title/body).
2. Wait for the user's explicit approval (`yes`, `approved`, etc.).
3. If approved, proceed with the action. If not, follow the user's direction.

This applies to both feature tasks (Section 5.4) and bug fixes (Section 5.6).
