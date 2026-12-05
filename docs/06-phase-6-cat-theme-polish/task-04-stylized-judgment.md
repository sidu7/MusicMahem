# Task 4 — Stylized Judgment Text

> **Phase:** Phase 6 — Cat Theme & Polish  
> **Status:** ⬜ TODO  
> **Issue:** #96  
> **Branch:** `feature/p6-task4-stylized-judgment`  
> **Depends on:** Phase 1 Task 7, Phase 5  
> **Blocks:** Task 5

## Goal

Restyle Perfect/Good/Miss with bold text, outline, optional kanji, and a pop/fade animation, falling back cleanly when no font is installed.

## Non-goals

- No copyrighted font.
- No per-frame redraw of the label.

## Preconditions

- `judgment.gd` connects to `ScoringSystem.judgment_emitted`.
- `assets/fonts/` exists.

## Files and Contracts

- `scripts/ui/judgment.gd` — text map, font loading, outline, tween.
- `assets/fonts/LICENSE.txt` — required only if a font is added.
- `scenes/judgment.tscn` — label settings.

Public API / data shape:

~~~
extends CanvasLayer

const TEXT_MAP: Dictionary = {
    "perfect": "PERFECT\n完璧",
    "good": "GOOD\n良好",
    "miss": "MISS\n失敗",
}

const COLOR_MAP: Dictionary = {
    "perfect": Color(0.35, 0.95, 0.55),
    "good": Color(1.00, 0.85, 0.25),
    "miss": Color(1.00, 0.30, 0.30),
}

const FONT_PATH: String = "res://assets/fonts/judgment.ttf"

func show_judgment(kind: String) -> void
~~~

## Implementation Steps

1. Keep `show_judgment(kind)` as the only public entry point.
2. Map `kind` to the two-line text and color above; ignore unknown kinds with a warning.
3. If `ResourceLoader.exists(FONT_PATH)`, load it and assign `judgment_label.add_theme_font_override("font", font)`; otherwise keep the default font.
4. Set `font_size = 40`, `font_outline_color = Color(0, 0, 0, 0.85)`, and `outline_size = 8`.
5. Anchor the label to center and offset it around `(0, -140)`.
6. On show: kill the previous tween, reset `modulate.a = 1`, set `scale = Vector2(0.7, 0.7)`, then tween to 1.15 in 0.08 s, to 1.0 in 0.1 s, hold 0.2 s, fade to 0 in 0.35 s, and hide.
7. Do not stack labels; reuse the single `JudgmentLabel`.
8. If a font is added, include its license in `assets/fonts/LICENSE.txt` and reference it in the task report.

## Acceptance Criteria

- [ ] Perfect/Good/Miss show bold outlined text at the hit zone.
- [ ] Kanji lines render if the font supports them; otherwise the English line still reads correctly.
- [ ] Missing font file does not crash or log an error.
- [ ] Rapid judgments restart the animation without stacking.
- [ ] No copyrighted font is committed.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/judgment.gd
godot --headless --path . --quit-after 300
~~~

## Pitfalls

- Do not `load()` a missing font path; check `ResourceLoader.exists()` first.
- Do not assume the default font has CJK glyphs; the English line must stand alone.
- Do not use `yield()`; use `Tween` or `await`.

## Handoff

Task 5 uses the same pop timing for milestone text.
