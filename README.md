# 🎵 MusicMahem

A Taiko-style rhythm game built with **Godot 4.3+** and **GDScript**.

---

> **🤖 Built with AI — Learning Agentic AI Coding & Godot Engine**
>
> This entire project is being developed using **AI agents as co-developers** while I learn both **Agentic AI Coding** and the **Godot Engine**.
>
> - **Agentic AI Coding** — orchestrating AI agents to plan, design, write, and review code collaboratively. Every module in `docs/` was co-created through iterative conversation with an AI agent.
> - **Godot Engine** — Godot is an open-source, lightweight game engine that uses a node-based scene system and GDScript (a Python-like language) for game logic. Through this project, I'm learning how to structure scenes, work with signals, handle audio and physics, and build interactive UIs in Godot 4.3+.
>
> This project serves as both a portfolio piece and a hands-on learning journey into how AI agents can augment the software development process — and how a beginner can pick up a professional game engine alongside it.
>
> If you're curious about the workflow, architecture decisions, or how AI agents fit into game development, feel free to explore the docs!

## 🎮 How It Works

1. **Upload** any music file (MP3, OGG, WAV, FLAC).
2. The game **detects beats and BPM**, then auto-generates a playable note chart at your chosen difficulty (Easy → Expert).
3. **Hit the drum** — two zones: **LEFT** and **RIGHT** — by pressing the matching key at the right moment.
4. Earn **Perfect / Good / Ok** judgments, build combos, and chase the highest rank (S / A / B / C / D).
5. **Refine** auto-generated charts in the built-in beatmap editor, or save them as-is.

## ✨ Features

- **User-uploaded music** — play any song you upload
- **Auto beat detection** — spectral flux onset analysis with BPM estimation
- **4 difficulty levels** — Easy, Normal, Hard, Expert with distinct note density and patterns
- **Manual beatmap editor** — add, delete, and reposition notes with snap-to-beat
- **Scoring & ranking** — Perfect/Good/Ok/Poor/Miss with combo tracking and S-A-B-C-D ranks
- **Key rebinding** — customize controls from the settings menu
- **Persistent saves** — high scores, beatmaps, and settings saved across sessions
- **Future targets** — Android support with touch controls

## 🏗️ Project Structure

```
MusicMahem/
├── scenes/          # Godot scene files (.tscn)
├── scripts/         # GDScript source code
├── docs/            # Module documentation and design specs
├── assets/          # Images, fonts, icons, SFX
└── savegame/        # User data: scores, beatmaps, settings
```

## 📚 Documentation

Detailed module specs are in the `docs/` folder:

| Docs | Description |
|------|-------------|
| `01-overview.md` | Project overview and core concept |
| `02-scene-structure.md` | Full scene hierarchy |
| `03-core-audio.md` | Audio system and beat detection |
| `04-core-beatmap.md` | Beatmap data model and auto-charting |
| `05-gameplay-notes.md` | Note system and movement |
| `06-gameplay-hit-detection.md` | Hit detection and scoring |
| `07-gameplay-input.md` | Input system and keybinds |
| `08-ui-hud.md` | HUD, judgments, and rank screen |
| `09-ui-drum.md` | Drum visual and hit feedback |
| `10-menus-main-menu.md` | Main menu and song browser |
| `11-menus-upload-wizard.md` | Upload wizard flow |
| `12-menus-editor.md` | Beatmap editor |
| `13-data-save-system.md` | Save system for scores and settings |
| `14-project-config.md` | Project.godot and export config |
| `15-art-guide.md` | Art style guide (placeholder → cat theme) |
| `16-implementation-phases.md` | Phased implementation plan |

## 🚀 Getting Started

1. Install **Godot 4.3+** from [godotengine.org](https://godotengine.org)
2. Open this project in the Godot editor
3. Press **F5** to run the main menu

## 🐱 Visual Direction

Phase 1–5: Basic shapes and solid colors for rapid prototyping.
Phase 6: Cat-themed anime aesthetic — cat face drum, paw-print notes, kawaii UI.

## 📋 Planned Timeline

| Phase | Scope | Duration |
|-------|-------|----------|
| 1 | Core gameplay loop | 1 week |
| 2 | Two-zone + combo + rank screen | 1 week |
| 3 | Audio upload + auto-charting | 1–2 weeks |
| 4 | Beatmap editor | 1 week |
| 5 | Menu system + persistence | 1 week |
| 6 | Cat theme + polish + Android | 1–2 weeks |

**Total estimated timeline: 6–9 weeks**


