# Task 6 — High Scores

> **Phase:** Phase 5 — Menu System & Persistence  
> **Status:** ⬜ TODO  
> **Issue:** #90  
> **Branch:** `feature/p5-task6-high-scores`  
> **Depends on:** Tasks 2, 4, 5  
> **Blocks:** Phase 6

## Goal

Compare each run against the stored best, show `NEW HIGH SCORE!`, and display best scores in the browser.

## Non-goals

- No online leaderboards.
- No per-section score graphs.

## Preconditions

- `SaveManager.submit_score()` exists.
- Rank screen accepts `is_new_high_score`.

## Files and Contracts

- `scripts/gameplay/gameplay.gd` — submit results on finish.
- `scripts/ui/rank_screen.gd` — new-record label.
- `scripts/ui/song_browser.gd` — best score display.

Public API / data shape:

~~~
# Gameplay.finish_game()
var results: Dictionary = ScoringSystem.get_results()
var key: String = SaveManager.beatmap_key(beatmap)
var is_new_best: bool = SaveManager.submit_score(key, results)
GameSession.last_results = results
GameSession.last_beatmap_key = key
rank_screen.show_results(results, is_new_best)
~~~

## Implementation Steps

1. On song finish, compute the beatmap key and call `SaveManager.submit_score()` exactly once.
2. Pass the returned boolean to `show_results(results, is_new_high_score)`.
3. Rank screen shows a gold `NEW HIGH SCORE!` label only when true, and `Best: <score>` otherwise.
4. Song browser reads `SaveManager.get_best_score(key)` for each row; missing score shows `—`.
5. Never submit a score for a run that was aborted from the pause menu.
6. Do not resubmit if the rank screen is reopened.

## Acceptance Criteria

- [ ] A higher score updates the stored best and shows the new-record label.
- [ ] A lower score leaves the stored best and does not show the label.
- [ ] The browser shows the updated best after returning from a run.
- [ ] Aborted runs do not save a score.
- [ ] Reopening the rank screen does not double-submit.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/rank_screen.gd
godot --headless --path . --quit-after 300
~~~

## Pitfalls

- Do not compare floats for equality; compare integer scores.
- Do not save on every judgment; save once at finish.
- Do not use the chart title as the key; use `<id>_<difficulty>`.

## Handoff

Phase 6 adds SFX and art but keeps the same score flow.
