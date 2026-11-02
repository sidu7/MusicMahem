# 15 — Art Style Guide

## Overview
**MusicMahem** will transition from placeholder shapes to a cohesive cat-themed anime aesthetic. This document outlines both the placeholder state (Phase 1–5) and the target art direction (Phase 6).

---

## Phase 1–5: Placeholder

Use basic geometric shapes and solid colors. Prioritize clarity and readability over aesthetics.

### Color Palette

| Role | Color | Hex | Usage |
|------|-------|-----|-------|
| Background | Dark navy | `#1A1A2E` | Main background, panels |
| Background Alt | Slightly lighter | `#2A2A3E` | Buttons, panels |
| LEFT / Red | Warm red | `#FF3B3B` | Left notes, left half of drum |
| RIGHT / Blue | Cool blue | `#3B8BFF` | Right notes, right half of drum |
| Text | White | `#FFFFFF` | Labels, HUD text |
| Text Alt | Light gray | `#B0B0B0` | Secondary text |
| Accent | Gold | `#FFD700` | Perfect judgment, rank S |
| Success | Green | `#90EE90` | Good judgment, rank A |
| Neutral | Light blue | `#87CEEB` | Ok judgment, rank B |
| Warning | Salmon | `#FFA07A` | Poor judgment, rank C |
| Error | Red | `#FF6B6B` | Miss judgment, rank D |
| Outline | Dark | `#0A0A14` | Borders, shadows |

### Shapes

| Element | Shape | Size |
|---------|-------|------|
| LEFT note | Filled circle | r = 20px |
| RIGHT note | Filled circle | r = 20px |
| Drum | Two half-circles side by side | r = 60px each half |
| Hit effect | Filled circle (expanding) | r = 20 → 40px |
| Judgment text | Label with shadow | 48px font |
| Buttons | Rounded rectangle | rx = 8px, h = 40px |
| Combo label | Label, centered | 24px font |

### Fonts

| Element | Font | Size | Weight |
|---------|------|------|--------|
| Title | Default Bold | 48px | Bold |
| HUD Score | Default Bold | 36px | Bold |
| Combo | Default Bold | 28px | Bold |
| Judgment | Default Bold | 48px | Bold |
| Buttons | Default | 18px | Normal |
| Body text | Default | 16px | Normal |

---

## Phase 6: Cat-Themed Anime

### Visual Direction
- **Kawaii / cute aesthetic** inspired by Taiko no Tatsujin's character-driven UI.
- Soft, warm colors with pops of bright accent colors.
- Rounded, friendly shapes.
- Animated cat expressions for feedback (happy when combo increases, sad on miss).
- Sparkle/star effects for hits.

### Color Palette (Final)

| Role | Color | Hex |
|------|-------|-----|
| Background | Warm dark purple | `#2D1B4E` |
| Background Alt | Soft purple | `#3D2B5E` |
| LEFT / Warm | Coral orange | `#FF6B4A` |
| RIGHT / Cool | Sky blue | `#4A90D9` |
| Cat Pink | Blush | `#FF8DA1` |
| Gold Accent | Warm gold | `#FFB347` |
| White | Warm white | `#FFF5EE` |
| Text Dark | Deep purple | `#1A0B2E` |

### Drum Visual (Final)

```
         /\      ← Cat ears (left ear, right ear)
       /    \
      |  🥁  |   ← Drum body = cat face
       \    /       - Eyes: two dark ovals
        \  /        - Nose: small pink triangle
         \/         - Mouth: curved line (smile)
         --          ← Center divider
    (LEFT) (RIGHT)       ← Cheeks colored red/blue
```

- **LEFT half**: Cat's right cheek (viewer's left) — coral orange.
- **RIGHT half**: Cat's left cheek (viewer's right) — sky blue.
- **Hit animation**: Cat's mouth opens on hit, eyes widen.
- **Idle animation**: Cat blinks periodically, ears twitch.

### Notes (Final)

| Element | Design |
|---------|--------|
| LEFT note | Red paw pad print (circle with 4 small toe circles) |
| RIGHT note | Blue paw pad print |
| Hit spark | Gold star burst (5-pointed) |
| Miss | Red X or sad cat face |

### Judgments (Final)

| Judgment | Text Style | Effect |
|----------|-----------|--------|
| Perfect | Large kanji-style "完璧" (perfect) with gold glow | Sparkle particles |
| Good | Clean white text with green glow | Soft star |
| Ok | Light blue text | Small spark |
| Poor | Salmon text, slightly smaller | No effect |
| Miss | Red text, shakes | Sad cat face briefly |

### UI Panels (Final)

- Rounded corners with subtle gradient (purple to darker purple).
- Paw print icon in each corner.
- Subtle noise/grain texture overlay for anime feel.
- Buttons have a small cat paw icon.

### Background (Final)

- Cozy room interior with:
  - Cat posters on walls.
  - A window showing a sunset or starry sky.
  - A small cat figurine on a shelf.
  - Subtle floating particles (stars, sparkles).

### Animations

| Element | Animation |
|---------|----------|
| Title screen | Cat waves from the side, title bounces in |
| Song browser | Song list items slide in from the right |
| Drum hit | Squash + cat expression change (0.15s) |
| Combo milestone | Cat jumps up at 10/25/50/100 combo |
| Miss | Cat looks down, ears droop |
| Rank screen | Cat appears with the rank letter |

### Sound Effects (Future)

| Event | SFX |
|-------|-----|
| Left hit | Deep drum sound |
| Right hit | Sharp drum sound |
| Perfect | Bright chime + cat "nya!" |
| Good | Mild chime |
| Miss | Low thud + sad meow |
| Menu button | Soft click |
| Combo milestone | Fanfare (at 10, 25, 50, 100) |
