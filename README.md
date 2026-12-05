# 🎵 MusicMahem

A Taiko-style rhythm game built with **Godot 4.7.2** and **GDScript 2.0**.

---

> **🤖 Built with AI — Learning Agentic AI Coding & Godot Engine**
>
> This entire project is being developed using **AI agents as co-developers** while I learn both **Agentic AI Coding** and the **Godot Engine**.
>
> - **Agentic AI Coding** — orchestrating AI agents to plan, design, write, and review code collaboratively. Every module in `docs/` was co-created through iterative conversation with an AI agent.
> - **Godot Engine** — Godot is an open-source, lightweight game engine that uses a node-based scene system and GDScript (a Python-like language) for game logic. Through this project, I'm learning how to structure scenes, work with signals, handle audio and physics, and build interactive UIs in Godot 4.7.
>
> This project serves as both a portfolio piece and a hands-on learning journey into how AI agents can augment the software development process — and how a beginner can pick up a professional game engine alongside it.
>
> If you're curious about the workflow, architecture decisions, or how AI agents fit into game development, feel free to explore the docs!

## 🎮 How It Works

1. **Upload** a song. **WAV is required for beat analysis**; OGG and MP3 can be played and are converted to WAV with `ffmpeg` when it is installed.
2. The game **detects beats and BPM** from the WAV, then auto-generates a playable note chart at your chosen difficulty (Easy → Expert).
3. **Hit the drum** — two zones: **LEFT** (red, D) and **RIGHT** (blue, K) — by pressing the matching key at the right moment.
4. Earn **Perfect / Good / Miss** judgments, build combos, and chase the highest rank (S / A / B / C / D).
5. **Refine** auto-generated charts in the built-in beatmap editor, or save them as-is.

## ✨ Features

- **User-uploaded music** — WAV analysis baseline; OGG/MP3 playback with optional conversion
- **Auto beat detection** — energy-flux onset detection with BPM estimation on WAV
- **4 difficulty levels** — Easy, Normal, Hard, Expert with distinct note density and patterns
- **Manual beatmap editor** — add, delete, move, snap, zoom, undo, and regenerate
- **Scoring & ranking** — Perfect/Good/Miss, combo tracking, and S-A-B-C-D ranks
- **Key rebinding** — customize controls from the settings menu
- **Persistent saves** — high scores and settings in `user://`
- **Android target** — touch input and an Android export preset (Phase 6)

## 🏗️ Project Structure

```
MusicMahem/
├── assets/          # Audio, fonts, images, SFX
├── beatmaps/        # Committed example charts (optional)
├── docs/            # Contracts, phase plans, task specs
├── scenes/          # Godot scene files (.tscn)
├── scripts/         # GDScript source code
├── tools/           # Scene builders, test scripts, generators
└── project.godot
```

User data is written to `user://` at runtime: `user://songs/`, `user://beatmaps/`, `user://settings.json`, and `user://scores.json`.

## 📚 Documentation

| Doc | Description |
|-----|-------------|
| `docs/00-project-contracts.md` | **Single source of truth**: paths, autoloads, timing, schemas, scene layouts |
| `docs/implementation-phases.md` | Phase order, current status, stabilization gate, exit criteria |
| `docs/01-phase-1-core-gameplay/` | Core loop, notes, input, scoring, HUD, judgment, drum, audio |
| `docs/02-phase-2-two-zone-polish/` | Side visuals, hit effects, combo animation, rank screen |
| `docs/03-phase-3-audio-upload-autcharting/` | WAV upload, beat detection, chart generation |
| `docs/04-phase-4-beatmap-editor/` | Timeline, add/delete/move, snap, zoom, save, regenerate |
| `docs/05-phase-5-menu-system-persistence/` | Menus, browser, settings, saves, pause |
| `docs/06-phase-6-cat-theme-polish/` | Cat art, SFX, Android touch, exports, release pass |
| `docs/github-workflow.md` | Branch, issue, PR, and review workflow |

Start with the contracts file, then the phase `README.md`, then the task doc.

## 🚀 Getting Started

1. Install **Godot 4.7.2** from [godotengine.org](https://godotengine.org).
2. Open `project.godot` in the Godot editor.
3. Press **F5** to run the configured main scene. Until Phase 5 this is `res://scenes/gameplay.tscn`; from Phase 5 it is `res://scenes/main_menu.tscn`.
4. For headless verification:
   ```powershell
   godot --headless --path . --check-only -s res://scripts/gameplay/gameplay.gd
   godot --headless --path . --quit-after 180
   ```

## 📊 Current Status

**Phase 1 is implemented but not verified.** The playable scene is stale, gameplay timing is not tied to audio, and scoring/judgment wiring has runtime bugs. The Phase 1 stabilization gate in `docs/implementation-phases.md` (R1–R6) must pass before Phase 2 begins.

| Phase | Status |
|-------|--------|
| 1 — Core Gameplay | 🟡 Implemented, stabilization required |
| 2 — Two-Zone Polish | ⬜ Not started |
| 3 — Upload & Auto-Charting | ⬜ Not started |
| 4 — Beatmap Editor | ⬜ Not started |
| 5 — Menus & Persistence | ⬜ Not started |
| 6 — Cat Theme & Polish | ⬜ Not started |

## 🐱 Visual Direction

Phases 1–5 use basic shapes and solid colors for rapid prototyping.
Phase 6 adds the cat theme — cat-face drum, paw-print notes, and a cozy cat room — using procedural `_draw()` art so no external assets are required.

## 📋 Planned Timeline

| Phase | Scope | Duration |
|-------|-------|----------|
| 1 | Core gameplay + stabilization | 1 week + 3–5 days |
| 2 | Two-zone + combo + rank screen | 1 week |
| 3 | Audio upload + auto-charting | 1–2 weeks |
| 4 | Beatmap editor | 1 week |
| 5 | Menu system + persistence | 1 week |
| 6 | Cat theme + polish + Android | 1–2 weeks |

**Total estimated timeline: 7–10 weeks** (including the Phase 1 stabilization gate).
