# GitHub Workflow

This document describes the GitHub workflow used by the **MusicMahem** project for issue tracking, branching, implementation, code review, and bug fixes.

---

## Table of Contents

1. [GitHub Infrastructure](#github-infrastructure)
   - [Labels](#labels-12-total)
   - [Milestones](#milestones-6-total)
   - [Templates](#templates)
2. [Issue Mapping](#issue-mapping)
3. [Per-Task Branching Strategy](#per-task-branching-strategy)
4. [Per-Task Implementation Cycle](#per-task-implementation-cycle)
5. [Pull Request & Code Review](#pull-request--code-review)
6. [Bug Report Workflow](#bug-report-workflow)
7. [Tooling Setup](#tooling-setup)

---

## GitHub Infrastructure

### Labels (12 total)

Six **phase labels** identify which development phase an issue or PR belongs to:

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

### Milestones (6 total)

One milestone per phase with a target due date:

| Milestone | Due Date |
|-----------|----------|
| Phase 1: Core Gameplay | 2026-12-07 |
| Phase 2: Two-Zone Polish | 2026-12-14 |
| Phase 3: Audio Upload & Auto-Charting | 2026-12-28 |
| Phase 4: Beatmap Editor | 2027-01-04 |
| Phase 5: Menu System & Persistence | 2027-01-11 |
| Phase 6: Cat Theme & Polish | 2027-01-25 |

### Templates

| File | Purpose |
|------|---------|
| `.github/ISSUE_TEMPLATE/new-task.md` | Create new implementation tasks |
| `.github/ISSUE_TEMPLATE/bug-report.md` | Report bugs |
| `.github/pull_request_template.md` | PR review checklist |

---

## Issue Mapping

Every task doc in `docs/<phase-folder>/task-NN-<slug>.md` has a corresponding GitHub Issue:

- **Issue title format**: `[<phase-folder>] <Task Title>` (e.g., `[01-phase-1-core-gameplay] Input Manager`)
- **Issue body**: Auto-populated from the task doc with Summary, Acceptance Criteria, Dependencies, and a source link back to the task file.
- **Labels**: Each issue receives its phase label (`phase-1` … `phase-6`) and an appropriate category label (`core`, `gameplay`, `audio`, `ui`, `polish`, `bug`).
- **Milestone**: Assigned to the matching phase milestone.

When a new task needs to be tracked, create a GitHub Issue using the `new-task.md` template and link it to the corresponding task doc in `docs/`.

---

## Per-Task Branching Strategy

- **Never commit directly to `main`.** Always work on a feature branch.
- **Branch naming convention**: `feature/pN-taskM-short-title`
  - Example: `feature/p1-task4-input-manager`
  - Example: `feature/p3-task3-beatmap-generator`
- Always branch off the latest `main` before starting work.

---

## Per-Task Implementation Cycle

Follow this cycle for every task:

1. **Open the issue** — read the GitHub Issue and the corresponding task doc in `docs/<phase-folder>/task-NN-<slug>.md`.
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
   gh pr create --title "feat: brief description" --body "Closes #<issue-number>" --label phase-N
   ```
   The PR auto-populates the review checklist from `.github/pull_request_template.md`.
7. **Squash-merge** to `main` after confirming all acceptance criteria are met.
8. **Cleanup**:
   ```powershell
   git checkout main
   git branch -d feature/pN-taskM-short-title
   ```

---

## Pull Request & Code Review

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

## Bug Report Workflow

Bugs are tracked using the `bug-report.md` template:

1. **Create issue** — use the Bug Report template with clear reproduction steps, expected vs. actual behavior, and environment details.
2. **Label**: Apply the `bug` label and the relevant `phase-N` label if the bug is in known code.
3. **Branch & fix**: Follow the per-task implementation cycle (above), but use `fix:` instead of `feat:` in the commit message:
   ```powershell
   git commit -m "fix: resolve crash when player hits note off-screen"
   ```
4. **PR**: Close the bug issue with `Closes #<number>`.

---

## Tooling Setup

### `gh` CLI PATH (Windows)

The `gh` CLI is installed at `C:\Program Files\GitHub CLI\gh.exe` but may not be on PATH. Prepend it at the start of any session:

```powershell
$env:Path += ";C:\Program Files\GitHub CLI"
```
