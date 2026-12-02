# Task 7 — Judgment Display

> **Phase:** Phase 1 — Core Gameplay  
> **Status:** 🟡 PARTIAL — signal wiring and anchors required (R2, R4)  
> **Issue:** #58  
> **Branch:** `feature/p1-task7-judgment-display`  
> **Depends on:** Tasks 1, 5  
> **Blocks:** Task 8, Phase 2 Task 6

## Goal

Show Perfect/Good/Miss text near the hit zone, with a short pop and fade.

## Non-goals

- No stylized font; Phase 6.
- No scoring logic.

## Preconditions

- ScoringSystem has `judgment_emitted(kind)`.
- Read the judgment section of `docs/00-project-contracts.md`.

## Files and Contracts

- `scripts/ui/judgment.gd` — `extends CanvasLayer`.
- `scenes/judgment.tscn` — `JudgmentLabel` anchored center.

Public API / data shape:

~~~
extends CanvasLayer

@onready var judgment_label: Label = $JudgmentLabel

func show_judgment(kind: String) -> void
~~~

## Implementation Steps

1. Connect only to `ScoringSystem.judgment_emitted`.
2. Map kind to text/color: perfect → "Perfect!" green, good → "Good!" yellow, miss → "Miss!" red.
3. Set the label anchors to center; offset it above the hit zone (around `(0, -100)`).
4. On show: kill the previous tween, reset `modulate.a = 1`, set text, make visible.
5. Tween: pop scale 1.2 for 0.05 s, back to 1.0 for 0.1 s, hold 0.2 s, fade alpha to 0 over 0.4 s, then hide.
6. Only one judgment is visible at a time.

## Acceptance Criteria

- [ ] Perfect/Good/Miss text appears at the hit zone.
- [ ] Text fades out and hides after the tween.
- [ ] Rapid hits restart the animation without stacking labels.
- [ ] No runtime error about connecting to a non-signal.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/judgment.gd
godot --headless --path . -s res://tools/builders/gameplay_builder.gd
~~~

## Pitfalls

- `ScoringSystem.perfect_hit` is a method; do not `connect()` to it.
- Do not use `yield()`; use `await` or Tween callbacks.
- Do not leave the label at the default top-left anchor.

## Handoff

Phase 6 Task 4 replaces the text/font but keeps `show_judgment(kind)`.
