# Task 8 — Cat SFX

> **Phase:** Phase 6 — Cat Theme & Polish  
> **Status:** ⬜ TODO  
> **Issue:** #100  
> **Branch:** `feature/p6-task8-cat-sfx`  
> **Depends on:** Task 7, Phase 5 Task 3  
> **Blocks:** Task 11

## Goal

Add optional, rate-limited cat reactions: a happy meow on milestones, a sleepy meow on pause, and a surprised nyan on a high-combo miss.

## Non-goals

- No voice acting.
- No constant background meowing.

## Preconditions

- `AudioManager.play_sfx_by_name()` works.
- `SaveManager` exposes `cat_sfx_enabled`.

## Files and Contracts

- `scripts/ui/cat_sfx.gd` — reaction controller.
- `assets/sfx/meow_happy.wav`, `meow_sleepy.wav`, `nyan.wav`.
- `tools/generate_placeholder_sfx.gd` — add the cat sounds.
- `scenes/gameplay.tscn` — instance `CatSfx` under `UILayer`.

Public API / data shape:

~~~
extends Node

const MIN_INTERVAL_SEC: float = 3.0

var _last_play_ms: int = 0

func _ready() -> void
func _on_combo_changed(new_combo: int) -> void
func _on_judgment(kind: String) -> void
func _can_play() -> bool
func _play(name: String) -> void
~~~

## Implementation Steps

1. Generate three short WAVs: `meow_happy` (rising 500→900 Hz, 250 ms), `meow_sleepy` (falling 400→250 Hz, 400 ms), `nyan` (two quick 700→1000 Hz sweeps, 300 ms).
2. Create `cat_sfx.gd` and instance it under `UILayer` in the gameplay builder.
3. Connect `ScoringSystem.combo_changed` and `judgment_emitted`.
4. Happy meow at combo 10/25/50/100/200; nyan on a miss when the previous combo was ≥ 20; sleepy meow on pause.
5. Respect `SaveManager.get_setting("cat_sfx_enabled", true)`; if false, return immediately.
6. Rate-limit to one cat sound per 3 seconds.
7. Skip missing files with a warning; do not crash.
8. Do not play cat SFX during the rank screen or menus.

## Acceptance Criteria

- [ ] Cat SFX play only when enabled.
- [ ] No more than one cat sound per 3 seconds.
- [ ] Milestone, high-combo miss, and pause reactions fire correctly.
- [ ] Missing assets degrade gracefully.
- [ ] Toggling the setting takes effect without a restart.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/cat_sfx.gd
godot --headless --path . --quit-after 300
~~~

## Pitfalls

- Do not play a meow on every hit; it becomes noise.
- Do not read the setting once and cache it forever; read it at play time.
- Do not use `res://` paths with `load()` before checking existence.

## Handoff

Task 11 verifies the toggle and rate limit.
