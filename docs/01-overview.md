# 01 — Project Overview

## Title
**MusicMahem**

## Genre
Musical rhythm game (Taiko-style)

## Engine
Godot 4.3+ / GDScript 2.0

## Platforms (phased)
1. Windows (desktop) — initial target
2. Android — secondary target
3. Web / other — future consideration

## Core Concept
A single-lane rhythm game inspired by **Taiko no Tatsujin**. Notes scroll from right to left toward a central drum. The drum has two hit zones — **LEFT** (red, icon-based) and **RIGHT** (blue, icon-based). Players press the corresponding key at the right moment to hit notes.

The game supports **user-uploaded music files**. On upload, the game auto-detects beats, estimates BPM, and generates a playable note chart at the user-selected difficulty level. Users can then refine the chart manually before saving.

## Gameplay Loop
```
Main Menu
   │
   ▼
Song Browser ───► Select song ───► Gameplay (hit notes, earn score)
   │                                              │
   │                                     Rank Screen
   │                                              │
   │                                   High Score Saved
   │                                              │
   └── Upload New Song ───► Upload Wizard ───► Auto Chart
                                                    │
                                              Beatmap Editor
                                                    │
                                               Save to Browser
```

## Key Design Principles
- **Accuracy first**: Hit detection uses precise millisecond windows.
- **Accessible defaults**: 4-key Taiko layout (D / K) works out of the box.
- **User-generated content**: Anyone can upload music and play.
- **Progressive difficulty**: Easy → Normal → Hard → Expert auto-charting.
- **Simple start, polish later**: Placeholder shapes/colors for Phase 1, cat-themed art in Phase 6.

## Visual Identity (Target)
- Cat-themed anime aesthetic (Phase 6).
- Start with basic shapes and solid colors (Phase 1–5).
- Dark background with glowing red/blue drum zones.
