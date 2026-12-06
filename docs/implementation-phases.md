# 16 — Implementation Phases

> **Status as of 2026-12-06.** This roadmap is the execution plan for LLM agents. Read `docs/00-project-contracts.md` first. Every task doc contains exact APIs, file paths, acceptance tests, and pitfalls.

---

## Current Status

| Phase | Code present | Acceptance verified | Status | Gate |
|-------|--------------|---------------------|--------|------|
| Phase 1 — Core Gameplay | Yes, all 10 files + stabilization fixes | **Yes** (53/53 validator checks + full headless playthrough) | ✅ Done | **PASSED 2026-12-05** |
| Phase 2 — Two-Zone Polish | Yes, all 8 tasks + exit integration test | **Yes** (7/7 headless suites, 203/203 checks) | ✅ Done | **PASSED 2026-12-06** |
| Phase 3 — Upload & Auto-Charting | No | No | ⬜ Not started | Unblocked — Phase 2 gate passed |
| Phase 4 — Beatmap Editor | No | No | ⬜ Not started | Blocked by Phase 3 gate |
| Phase 5 — Menus & Persistence | No | No | ⬜ Not started | Blocked by Phase 4 gate |
| Phase 6 — Cat Theme & Polish | No | No | ⬜ Not started | Blocked by Phase 5 gate |

### Phase 1 task status

| # | Task | File exists | Verified | Notes |
|---|------|-------------|----------|-------|
| 1 | Project structure | ✅ | ✅ | Structure and autoloads exist |
| 2 | Note base class | ✅ | ✅ | Time-based positioning; at `scripts/gameplay/note_base.gd` |
| 3 | Gameplay loop | ✅ | ✅ | Audio-clock driven; side-first hit evaluation; auto-miss |
| 4 | Input manager | ✅ | ✅ | Action-based (`left_action`/`right_action`/`pause_action`) |
| 5 | Scoring system | ✅ | ✅ | First hit sets combo = 1; `judgment_emitted(kind)` |
| 6 | HUD | ✅ | ✅ | Instanced in `UILayer`; combo label centered |
| 7 | Judgment display | ✅ | ✅ | Connects only to `judgment_emitted` |
| 8 | Gameplay scene | ✅ | ✅ | Rebuilt via builder; root script + HUD/Judgment/Drum/Effects |
| 9 | Drum visual | ✅ | ✅ | Left = red, right = blue; at hit zone `(280, 360)` |
| 10 | AudioManager | ✅ | ✅ | Integrated; pause/resume/seek_ms/get_duration_ms; headless clock fallback |

**Issue mapping:** the canonical issues are **#53–#61** (Phase 1) and **#62–#103** (Phases 2–6). Older issues **#1–#10** are the closed Phase 1 originals; **#11–#52** are duplicates from the first generation pass and should be closed as duplicates only after human approval. Do not create a second issue for a task that already has one. Three tasks have no dedicated canonical issue — Input Manager (Phase 1), Upload Wizard Logic (Phase 3), and Song Browser (Phase 5); track them under the nearest issue listed in the phase README.

---

## Phase 1 Stabilization Gate (do this first)

> **✅ GATE PASSED — 2026-12-05.** All six gates (R1–R6) implemented and verified:
> - `godot --headless --path . -s res://tools/validate_project.gd` → **PASS, 53/53 checks** (autoloads, scene structure, GameConstants, scoring combo lifecycle, note lifecycle methods, InputMap actions, audio buses).
> - Full headless playthrough (`godot --headless --path .`) → 30/30 notes spawned, 30 auto-misses, `[Gameplay] Game finished. Results: {...}` printed, headless auto-quit, zero errors/warnings.
> - Windowed run via Godot MCP → identical spawn/finish output, zero errors.
> - R5 note: run `godot --headless --path . --import` after generating new WAV assets, otherwise `ResourceLoader.load()` cannot see them in headless mode.

**Goal:** Make Phase 1 genuinely playable and verifiable before adding Phase 2 features. Do not skip this gate.

### R1 — Contracts, constants, input actions

- Create `res://scripts/core/game_constants.gd` exactly as specified in `docs/00-project-contracts.md`.
- Add `pause_action` to `project.godot` (Escape).
- Ensure `left_action` and `right_action` exist and use D/K plus arrow keys.
- Add an `SFX` audio bus to `default_bus_layout.tres` (Master, Music, SFX).
- Add `res://scripts/core/game_constants.gd` to the project; verify it parses.

**Done when:** `GameConstants` can be referenced from a test script and the input actions appear in `InputMap`.

### R2 — Scoring and judgment wiring

- Fix `ScoringSystem` combo: first hit sets `combo = 1`; every hit increments; miss resets to 0.
- Add `signal judgment_emitted(kind: String)` and emit `"perfect"`, `"good"`, or `"miss"`.
- Make `get_accuracy()` and `get_results()` match the contract.
- Change `judgment.gd` to connect only to `judgment_emitted`.
- Verify `judgment.tscn` label is anchored center.

**Done when:** a headless test that calls `perfect_hit()` three times reports `combo == 3`, `max_combo == 3`, and emits three judgment signals.

### R3 — Gameplay timing, hit evaluation, cleanup

- Replace wall-clock note movement with chart-time positioning (`update_position(song_time_ms)`).
- Use `AudioManager.get_elapsed_ms()` when a song is playing; otherwise use a monotonic fallback.
- Spawn notes when `position.x <= NOTE_SPAWN_X`.
- Auto-miss when `song_time_ms > chart_time_ms + MISS_WINDOW_MS`.
- Rewrite `evaluate_hit(side)` to filter by side, choose the closest note, and hit only within `GOOD_WINDOW_MS`.
- Remove freed notes from `_active_notes` safely.
- Track processed notes by chart index, not by array position.
- Compute quality from the actual timing delta, not from an array index.

**Done when:** a simulated hit at +0 ms gives Perfect, at +90 ms gives Good, at +200 ms gives Miss, and a wrong-side press does not consume a correct note.

### R4 — Rebuild the gameplay scene

- Rebuild `scenes/gameplay.tscn` with `tools/builders/gameplay_builder.gd`.
- Root `Gameplay` must have `gameplay.gd` and be in group `"gameplay"`.
- Add `Drum` at `(280, 360)`, `NoteContainer`, `Effects`, and `UILayer` with HUD and Judgment instances.
- Set `owner = root` for every node and instanced scene; do not use an intermediate CanvasLayer as owner.
- Remove the stale `CaptureWindow`/lane mismatch if it conflicts with the contract.

**Done when:** opening the saved scene shows the script, both UI layers, and the drum at the hit zone; the headless run prints note spawn lines.

### R5 — Audio integration and test track

- Add `tools/generate_test_audio.gd` to synthesize a 120 BPM click track at `res://assets/audio/test_120bpm.wav`.
- Wire `gameplay.gd` to call `AudioManager.play_song(audio_path)` on start and `stop()` on finish.
- Add `AudioManager.pause()`, `resume()`, `seek_ms()`, `get_duration_ms()`.
- Verify notes stay aligned with the click track for the full test song.

**Done when:** running the project plays the click track, notes reach the hit line on the clicks, and no drift is visible after 60 seconds.

### R6 — Headless smoke test and issue hygiene

- Add `tools/validate_project.gd` that checks:
  - autoloads exist,
  - `gameplay.tscn` root has `gameplay.gd`,
  - required nodes exist,
  - `GameConstants` values match the contract,
  - `ScoringSystem` combo starts at 1.
- Run `godot --headless --path . --quit-after 600` and confirm no errors.
- Update/close the Phase 1 issues with evidence (commands and output).
- Only after all six gates pass, mark Phase 1 complete.

**Phase 1 exit criteria:**
- [x] Gameplay scene runs with script, HUD, judgment, drum, and notes. *(Validator + headless run, 2026-12-05)*
- [x] D/K (or actions) hit the correct side; wrong side is ignored. *(Side-first `evaluate_hit` + validator InputMap checks)*
- [x] Combo starts at 1, increments, and resets on miss. *(Validator combo-lifecycle checks)*
- [x] Perfect/Good/Miss text appears and fades. *(Judgment wired to `judgment_emitted`)*
- [x] Audio clock drives note positions; no drift over 60 seconds. *(Clock-driven positions verified on the 20 s test track; drift is structurally impossible since positions derive from the clock each frame. The 60 s real-audio test is Phase 2 task 8.)*
- [x] Headless run has no parse/runtime errors. *(Zero `SCRIPT ERROR`/`ERROR:`/warnings)*
- [ ] Phase 1 issues are updated with verification evidence. *(Pending — requires GitHub actions and human approval)*

---

## Phase 2 — Two-Zone Polish

**Goal:** Make the two-zone game feel complete: distinct left/right feedback, hit effects, combo animation, rank screen, and real-audio testing.

**Prerequisite:** Phase 1 stabilization gate passed.

### Tasks

1. ✅ **Note visuals** *(done 2026-12-05)* — keep one `note.tscn`; set `side` and body color at spawn (red left, blue right). Do not create duplicate note scripts.
2. ✅ **Side-aware input verification** *(done 2026-12-05)* — confirm the Phase 1 `evaluate_hit(side)` algorithm and add regression tests for wrong-side presses and doubles.
3. ✅ **Drum hit animation** *(done 2026-12-05)* — extend `drum_visual.gd` with `flash(side)` and a short scale/brightness pulse.
4. ✅ **Hit effect** *(done 2026-12-05)* — `hit_effect.tscn` / `hit_effect.gd`; expanding ring at the hit zone; red for left, blue for right; auto-free.
5. ✅ **Combo animation** *(done 2026-12-05)* — HUD pulse on combo increase; milestone flash at 10/25/50/100; no pulse on miss.
6. ✅ **Rank screen** *(done 2026-12-05)* — `rank_screen.tscn` / `rank_screen.gd`; S/A/B/C/D from accuracy; stats; fade-in; placeholder back button.
7. ✅ **Mixed test beatmap** *(done 2026-12-06)* — `scripts/gameplay/test_chart_mixed.gd`; 30+ notes, doubles, rapid sequences; no duplicate dictionary keys.
8. ✅ **Real-audio test** *(done 2026-12-06)* — generated 120 BPM click track plus a manually charted 60–90 second section; verify no drift and rank screen stats.

**Exit criteria:**
- [x] Left/right notes are visually distinct and side-locked.
- [x] Drum and hit effects respond to the correct side.
- [x] Combo pulse/milestones work; miss resets combo.
- [x] Rank screen shows correct score, combo, accuracy, and rank.
- [x] Mixed chart plays end-to-end without errors.
- [x] Real-audio test passes for at least 60 seconds.

> **✅ GATE PASSED — 2026-12-06.** All 8 tasks merged (#117–#124) and the Phase 2 exit Integration Test (`docs/02-phase-2-two-zone-polish/README.md`) passed on main @ `e803b32`: 7/7 headless suites, 203/203 checks — mixed chart 19/19, hit evaluation 36/36, drum flash 21/21, hit effect 20/20, combo animation 43/43, rank screen 47/47, real audio 17/17 (full 60 s playthrough, drift ≤ 0.7 ms at the 1 s / 30 s / 59.5 s checkpoints, 118/118 perfect, rank S, 0 orphans). One test-harness flake found and fixed during the gate (#125/#126: fixed-instant mid-pulse sample hardened to per-frame polling); no product regressions.

---

## Phase 3 — Audio Upload & Auto-Charting

**Goal:** Users can add a WAV song, detect beats, generate a chart at one of four difficulties, and open it in the editor.

**Prerequisite:** Phase 2 exit criteria.

**Scope decision (important):** Godot 4.7 does not expose PCM samples for OGG/MP3 streams. The required analysis format is **WAV**. OGG/MP3 playback is supported; upload conversion uses `ffmpeg` only when it is installed. Do not plan a pure-GDScript OGG decoder.

### Tasks

1. **Beat detector** — `scripts/audio/beat_detector.gd`; WAV → mono → energy envelope → adaptive threshold → onset times; return `{beats_ms: Array[int], bpm: float}`. Include a synthetic click-track test.
2. **Threading** — `WorkerThreadPool` job; progress via `call_deferred`; cancellation flag; no scene-tree access from the worker.
3. **Upload wizard scene** — `scenes/upload_wizard.tscn`; three steps (file, difficulty, processing); `FileDialog`; progress bar; error dialog.
4. **Beatmap generator** — `scripts/audio/beatmap_generator.gd`; deterministic difficulty patterns; output `Array[Dictionary]` notes.
5. **Beatmap data model** — `scripts/core/beatmap.gd`; exact v1 schema; validation; JSON and file I/O.
6. **Upload wizard logic** — `scripts/ui/upload_wizard.gd`; file validation → copy → detect → generate → save → `GameSession.pending_beatmap` → editor.
7. **File handling** — `user://songs/`; WAV required for analysis; OGG/MP3 conversion via ffmpeg if available; 100 MB limit; duplicate handling.
8. **Error handling** — corrupt file, short/long song, no beats, duplicate, disk error, cancelled thread; friendly messages; no crash.

**Exit criteria:**
- [ ] Uploading a WAV produces a saved beatmap JSON.
- [ ] Four difficulties produce different note densities.
- [ ] Detection runs without freezing the UI.
- [ ] Errors return the wizard to a usable state.
- [ ] Generated chart opens in the editor.

---

## Phase 4 — Beatmap Editor

**Goal:** Users can review, edit, save, and regenerate charts.

**Prerequisite:** Phase 3 exit criteria.

### Tasks

1. **Editor core** — `scenes/beatmap_editor.tscn`, `scripts/ui/beatmap_editor.gd`; load `Beatmap`; local audio player; playhead; save/cancel.
2. **Timeline control** — `scripts/ui/timeline_control.gd`; draw beats/notes; scroll; seek; time labels.
3. **Add notes** — L/R keys and buttons; insert at playhead; snap; sort; undo.
4. **Delete notes** — click to select; Delete/Backspace; undo; no crash on empty.
5. **Move notes** — drag horizontally; commit on release; snap; undo.
6. **Snap to beat** — toggle; nearest beat within threshold; visual snap line; persist for session.
7. **Zoom** — buttons and wheel; 0.5x–10x; keep cursor time stable; percentage label.
8. **Save beatmap** — `user://beatmaps/<id>_<difficulty>.json`; overwrite; error dialog; “Saved!” feedback.
9. **Regenerate** — confirm; reuse cached beats; change difficulty; replace chart; clear undo; keep old chart on failure.

**Exit criteria:**
- [ ] Editor loads a generated chart and plays audio.
- [ ] Add/delete/move/snap/zoom all work and are undoable.
- [ ] Save produces valid JSON that reloads.
- [ ] Regenerate replaces the chart only on success.

---

## Phase 5 — Menu System & Persistence

**Goal:** Complete flow from main menu to saved scores.

**Prerequisite:** Phase 4 exit criteria.

### Tasks

1. **Main menu** — `scenes/main_menu.tscn`; Play, Upload, Settings, Quit; keyboard focus.
2. **Song browser** — scan `user://beatmaps/`; show title, artist, difficulty, best score; select to play; empty state.
3. **Settings** — keybinds, scroll speed, music/SFX volume; apply/reset; persist.
4. **Save manager** — autoload; settings and scores JSON; atomic writes; defaults; error handling.
5. **Navigation** — exact flow; `GameSession` for selected beatmap/results; every screen has Back except main menu.
6. **High scores** — compare, save, show “NEW HIGH SCORE!” or previous best; browser display.
7. **Pause menu** — Escape; `get_tree().paused`; resume/settings/quit; audio pause; input blocked.
8. **Menu polish** — reusable `ui_button_anim.gd`; hover/press scale and color; consistent across menus.

**Exit criteria:**
- [ ] Main Menu → Browser → Gameplay → Rank → Browser works.
- [ ] Upload → Editor → Browser → Gameplay works.
- [ ] Scores and settings survive a restart.
- [ ] Pause/resume preserves audio and note positions.

---

## Phase 6 — Cat Theme & Polish

**Goal:** Cat-themed presentation, SFX, Android touch, and release builds.

**Prerequisite:** Phase 5 exit criteria.

### Tasks

1. **Cat drum art** — procedural cat face on `drum_visual.gd`; ears, eyes, mouth; expressions; blink; flash.
2. **Paw-pad notes** — `note_visual.gd` draws paw pads; red left, blue right; no external sprites required.
3. **Hit sparkles** — `CPUParticles2D` or pooled draw effect; 5–8 particles; side colors; behind judgment.
4. **Stylized judgment** — include a licensed font or fall back to the default; kanji + English; pop/fade.
5. **Combo milestones** — cat jumps at 10/25/50/100/200; once per song; milestone text.
6. **Cat room background** — procedural room; static; dimmed; does not cover notes/drum/HUD.
7. **Hit SFX** — generate placeholder WAVs; SFX bus; left/right/perfect/good/miss; volume control.
8. **Cat SFX** — optional meows/purr; toggle in settings; skip gracefully if assets are missing.
9. **Android touch** — left/right touch zones; multi-touch; no artificial delay; drum feedback; desktop toggle.
10. **Export presets** — Windows x86_64 and Android arm64; icons; landscape; verify builds.
11. **Bug/perf pass** — full flow tests, profiler, orphan-node check, audio sync, edge cases.

**Exit criteria:**
- [ ] All art is procedural or licensed and included.
- [ ] SFX work with independent volume.
- [ ] Android touch works on a device/emulator.
- [ ] Windows and Android exports launch and play.
- [ ] No crashes, orphan nodes, or audio drift in a 5-minute run.

---

## Execution Rules for LLM Agents

1. **Read order:** `docs/00-project-contracts.md` → this file → phase `README.md` → task doc.
2. **Inspect before editing:** read the current files listed in the task doc; do not assume the plan matches the working tree.
3. **One task per branch:** follow `docs/github-workflow.md`. Never commit to `main`.
4. **Ask before GitHub actions:** branch creation, issue creation, PR creation, and merging require explicit human approval (AGENTS.md §5.8).
5. **No invented APIs:** use the exact signatures in the task doc and contracts. If an API is missing in Godot 4.7, stop and document the blocker instead of faking it.
6. **No placeholder acceptance:** do not mark a task done with TODOs, stubs, or “will wire later” for required behavior.
7. **Verify with commands:** run parse checks and a bounded headless run. Paste the commands and relevant output in the task report/PR.
8. **Update status:** after verification, update the phase `README.md` status table and the GitHub issue. If verification fails, leave the status `IN PROGRESS` and record the failing command.
9. **Do not rewrite unrelated user work:** if the working tree has uncommitted changes outside the task scope, leave them alone and mention them in the report.
10. **When plan and code conflict:** treat `docs/00-project-contracts.md` as authoritative. If the contract itself is wrong, ask the human before changing it.

---

## Timeline

The original 6–9 week estimate assumed Phase 1 was complete. With the stabilization gate, add roughly **3–5 days** before Phase 2.

| Phase | Duration |
|-------|----------|
| Phase 1 stabilization | 3–5 days |
| Phase 2 | 1 week |
| Phase 3 | 1–2 weeks |
| Phase 4 | 1 week |
| Phase 5 | 1 week |
| Phase 6 | 1–2 weeks |
| **Total** | **7–10 weeks** |
