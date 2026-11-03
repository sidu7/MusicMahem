# Task 4 — Stylized Judgment Text

## Summary
Replace basic judgment text with stylized kanji-inspired or anime-style judgment display.

## Description
Judgment text ("Perfect!", "Good!", "Miss!") is re-rendered with a stylized font and visual treatment inspired by rhythm games. Think Taiko-style bold kanji characters with glow effects, or an anime-style font with a slight drop shadow.

## Acceptance Criteria
- [ ] Judgment text uses a stylized font (imported `.ttf` or `.otf` resource).
- [ ] "Perfect!" displays in a bold kanji-style character (e.g., "極上" for Perfect).
- [ ] "Good!" displays in a stylized character (e.g., "良" for Good).
- [ ] "Miss!" displays in a contrasting character (e.g., "外" for Miss).
- [ ] Text has a subtle glow or outline effect using `Shadow` theme override.
- [ ] Text appears with a slight scale-pop animation (0.5x → 1.2x → 1.0x in 0.15s).
- [ ] Fades out over 0.5s as before, but with a smooth ease-out curve.

## Implementation Notes
- Find a free-to-use Japanese-style font (e.g., "Noto Sans JP" or "M+ FONTS").
- Import as a `FontFile` resource and apply via `add_theme_font_override("font", stylized_font)`.
- Text size: 42px (larger than Phase 1's 36px).
- Glow effect: use a `Label` with `add_theme_shadow_color_override()` or a separate shadow label behind.
- Pop animation:
  ```gdscript
  var tween := tween.create_tween()
  tween.tween_property(judgment_label, "scale", Vector2(1.2, 1.2), 0.05)
  tween.tween_property(judgment_label, "scale", Vector2(1.0, 1.0), 0.1)
  ```
- Keep English text as a secondary label below the kanji if needed for clarity.

## Dependencies
- Phase 1: Task 7 (Judgment Display)
