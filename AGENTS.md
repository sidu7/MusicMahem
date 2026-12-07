# Godot 4.7 & OpenCode Agent Directives

## 1. Engine & Environment
- **Engine:** Godot 4.7.2 stable (GDScript 2.0 only; never Godot 3.x syntax).
- **Project Root:** `D:\Projects\MusicMahem`
- **Main Scene:** `res://scenes/gameplay.tscn` (Phases 1–4); `res://scenes/main_menu.tscn` (Phase 5+).
- **Toolchain:** OpenCode (`llama-server` / free-tier models) + `@coding-solo/godot-mcp` + `opencode-context-mcp` (`context-optimizer`) + headless Godot CLI.
- **Authoritative Spec:** Always read `docs/00-project-contracts.md` before modifying gameplay code. It overrides any conflicting task doc.

---

## 2. Token Budget & Session Handoff (OCCE)
- **Session Start:** Check if `docs/session-handoff.md` exists. If it has active state, resume from it and clear/archive it once the task finishes.
- **Budget Check:** Call `token_ledger` before starting any major refactor, multi-file edit, or new subtask.
- **Wrap-Up Trigger (`YELLOW` or `RED`):**
  1. Do **not** start new subtasks or speculative refactors.
  2. Finish or safely checkpoint the current atomic edit (leave the tree in a parseable state if possible).
  3. Write/update `docs/session-handoff.md` with:
     - Active branch, task doc path, and GitHub issue `#`.
     - Completed items vs. remaining acceptance criteria.
     - Modified files and current headless verification status (pass/fail + exact error if failing).
     - Exact next step for the incoming session.
  4. Stop and notify the user that progress is saved to `docs/session-handoff.md`.

---

## 3. Scene Architecture & `.tscn` Integrity (STRICT)
- **No hand-editing complex `.tscn` files:** Missing UIDs, sub-resource IDs, and parent paths break Godot parsing. Direct edits are allowed **only** for trivial 1-line property tweaks where UIDs and paths stay untouched.
- **Builder scripts are the source of truth:** If a `.tscn` and its builder disagree, rebuild from the builder—never patch the `.tscn` by hand.
- **Programmatic Scene Pattern:**
  1. Create a `SceneTree` script at `res://tools/builders/<scene_name>_builder.gd`.
  2. Instantiate nodes, configure properties, attach scripts, and build the hierarchy in code.
  3. **Ownership:** Set `node.owner = root` (the packed scene root) on every child node and instanced sub-scene (HUD, Judgment, Drum). **Never** set `owner` to an intermediate `CanvasLayer`, `Node2D`, or container.
  4. Pack & save: `var scene := PackedScene.new(); scene.pack(root); ResourceSaver.save(scene, "res://scenes/<scene_name>.tscn")`.
  5. Build headless: `godot --headless --path . -s res://tools/builders/<scene_name>_builder.gd`.
  6. Verify the saved `.tscn` actually contains the root script, children, and instanced scenes.

---

## 4. GDScript 2.0 Rules & Project Contracts

### 4.1 GDScript 2.0 Idioms
- **Strict Static Typing:** Type all variables, constants, parameters, and return values (`var speed: float = 250.0`, `func take_damage(amount: int) -> bool:`).
- **Coupling & Refs:** Signal up, call down. Use typed `@onready var ...` or `%UniqueName`. Never use deep relative paths (`get_parent().get_parent()`).
- **Signals:** Typed declarations only (`signal health_changed(new_health: int)`). Use `sig.connect(_handler)` and `sig.emit(...)`—never string-based `connect()` or `emit_signal()`.
- **4.x APIs Only:** `CharacterBody2D/3D` with direct `velocity` + `move_and_slide()` (no args), `.instantiate()` (not `.instance()`), `await obj.sig` (not `yield()`), `is_instance_valid(node)` (not `node != null`), and `preload()` for compile-time resources (never `load()` in `_process`/`_physics_process`).

### 4.2 Non-Negotiable Project Contracts
- **Timing:** Song clock is the sole clock (`AudioManager.get_elapsed_ms()`). Chart times are integer ms. Position formula:
  `position.x = GameConstants.HIT_ZONE_X + ((chart_time_ms - song_time_ms) / 1000.0) * note_speed`
  Never move notes with `position.x -= speed * delta`.
- **Hit Evaluation:** Filter active notes by `side` first, then pick the smallest timing delta. Wrong-side presses never consume/block correct-side notes; ignored input never breaks combo.
- **Hit Zone:** `(280, 360)` world coords via `GameConstants.HIT_ZONE_POSITION` (shared by drum, capture window, hit effects, sparkles).
- **Side Colors:** LEFT = red `Color(0.90, 0.20, 0.20)`; RIGHT = blue `Color(0.20, 0.40, 0.90)` (notes, drum halves, effects).
- **Note Lifecycle:** `NoteBase.setup()`, `update_position()`, `timing_delta_ms()`, `mark_hit()`, `mark_miss()`. `mark_hit()`/`mark_miss()` are idempotent, emit once, then `queue_free()`. Notes never handle input or scoring.
- **Scoring:** First hit sets `combo = 1`; subsequent hits increment; miss resets to `0`. `ScoringSystem.perfect_hit` / `good_hit` / `miss` are **methods**, not signals. UI listens to `judgment_emitted(kind)`.
- **Input:** Use `left_action`, `right_action`, `pause_action`. Never hardcode `KEY_D`/`KEY_K` outside default InputMap setup.
- **Audio:** Only `AudioStreamWAV` exposes raw PCM for beat analysis; OGG/MP3 are playback-only unless converted to WAV.
- **Storage:** Write user data strictly to `user://` (`user://songs/`, `user://beatmaps/`, `user://settings.json`, `user://scores.json`), never `res://`.
- **Node Names:** Preserve contract names (`Drum`, `NoteContainer`, `Effects`, `UILayer/HUD`, `UILayer/Judgment`) unless updating `docs/00-project-contracts.md` and all dependents.

---

## 5. Verification Loop (Mandatory Before Concluding)
Run from the project root and treat stderr/MCP tracebacks as ground truth—fix all errors before reporting back:

1. **Syntax check (every changed script):**
   `godot --headless --path . --check-only -s res://scripts/<path>.gd`
2. **Scene rebuild (if any `.tscn` changed):**
   `godot --headless --path . -s res://tools/builders/<scene>_builder.gd`
3. **Bounded runtime test:**
   `godot --headless --path . --quit-after 180`
   Confirm zero `SCRIPT ERROR`, `ERROR:`, `Parse Error`, or null-instance errors.
4. **Behavioral tests:** Run matching headless tests in `res://tools/tests/` for timing, scoring, persistence, or data-model changes.
5. **Proof of execution:** A clean version banner alone is **not** proof gameplay ran. Confirm expected `print()` output or smoke-test assertions.

---

## 6. Documentation Hierarchy & Task Rules
Resolve doc conflicts in this order (highest first):
1. `docs/00-project-contracts.md`
2. `docs/implementation-phases.md`
3. `docs/<NN>-<phase-slug>/README.md`
4. `docs/<NN>-<phase-slug>/task-NN-<slug>.md`
5. Code comments & commit messages

**Rules:**
- Read contracts, phase README, full task doc, and current working files before editing.
- Status markers: `⬜ TODO`, `🟡 IN PROGRESS` / `PARTIAL`, `✅ DONE`, `⛔ BLOCKED`.
- Mark `✅ DONE` only when all acceptance criteria pass, Section 5 verification succeeds, and both the phase `README.md` and GitHub issue are updated. No stubs or "wire later" TODOs.
- If a Godot 4.7.2 API doesn't exist or the plan conflicts with contracts, stop and document the blocker—never invent APIs or silently alter `docs/00-project-contracts.md`.
- Leave unrelated uncommitted working-tree changes untouched and note them in your report.

---

## 7. GitHub & Branching Workflow

### 7.1 Labels, Issues & CLI
- **Windows `gh` PATH:** If `gh` isn't found, run `$env:Path += ";C:\Program Files\GitHub CLI"`.
- **Labels:** One phase (`phase-1`..`phase-6`) + one category (`core`, `gameplay`, `audio`, `ui`, `polish`, `bug`).
- **Canonical Issues (`#53–#103`):**
  - P1 `#53–#61` | P2 `#62–#69` | P3 `#70–#76` | P4 `#77–#85` | P5 `#86–#92` | P6 `#93–#103`
  - Format: `[<phase-folder>] <Task Title>`. **Never create duplicate task issues** — before opening any issue, search first (`gh issue list --search "<keywords>"`); if a canonical issue (or any open issue) already covers the work, use it instead of creating a new one. Track all Phase 1–6 task work against the canonical ranges above only.
  - **Known gaps (no standalone issue):** P1 Input Manager (track under P1 gate / mention `#56`), P3 Upload Wizard Logic (`#75` or `#72`), P5 Song Browser (`#86` or `#90`).
  - **Legacy:** `#1–#10` are closed P1 originals; `#11–#52` are duplicates — `#11–#18` (Phase 2 tasks) were closed as duplicates 2026-12-07 during the Phase 2 close-out; close any remaining only with human approval. Do not re-open or re-create legacy issues.
- **Templates:** `.github/ISSUE_TEMPLATE/new-task.md`, `bug-report.md`, `.github/pull_request_template.md`.

### 7.2 Per-Task Implementation Cycle
> **Full autonomy:** The agent runs the entire cycle — branch, implement, verify, commit, push, PR, squash-merge, cleanup — without pausing for human approval.

1. **Locate issue:** `gh issue list --label "phase-N" --limit 50` and read both the issue and task doc.
2. **Branch** — never commit to `main`:
   `git checkout main && git pull origin main && git checkout -b feature/pN-taskM-short-title`
3. **Implement:** Follow Sections 2–4 and `docs/00-project-contracts.md`.
4. **Verify:** Run the full Section 5 Verification Loop.
5. **Update status:** Check off task doc criteria, update phase `README.md`, and post verification output to the GitHub issue (keep `IN PROGRESS` if verification fails).
6. **Commit:** Conventional commits (`feat: ...` for tasks, `fix: ...` for bugs).
7. **Push & PR**:
   Write PR body to a temp file (delete after merge) with: **Summary**, **Changes**, **Acceptance Criteria** (`[x]`), **Verification** (exact commands + output), **Source** (task doc path), and `Closes #<issue-number>`.
   `git push origin <branch> && gh pr create --title "<type>: <desc>" --body-file <temp-file> --label phase-N`
   *(Tag all relevant `phase-N` labels if spanning phases; ensure `.github/pull_request_template.md` checks pass.)*
8. **Squash-merge** to `main`.
9. **Cleanup:** `git checkout main && git branch -d <branch>`.