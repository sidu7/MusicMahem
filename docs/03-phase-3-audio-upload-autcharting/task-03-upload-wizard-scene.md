# Task 3 — Upload Wizard Scene

> **Phase:** Phase 3 — Audio Upload & Auto-Charting  
> **Status:** ✅ DONE  
> **Issue:** #72  
> **Branch:** `feature/p3-task3-upload-wizard-scene`  
> **Depends on:** Task 1  
> **Blocks:** Task 6

## Goal

Build the three-step upload UI: file selection, difficulty selection, processing.

## Non-goals

- No detection logic; Task 6.
- No editor UI; Phase 4.

## Preconditions

- Task 1 exists.
- Read the Phase 3 README pipeline.

## Files and Contracts

- `scenes/upload_wizard.tscn` — `Control` root.
- `scripts/ui/upload_wizard.gd` — skeleton with signals.

Public API / data shape:

~~~
UploadWizard (Control)
├── Background (ColorRect)
├── StepIndicator (HBoxContainer)
├── StepPanel (VBoxContainer)
│   ├── FileStep (VBoxContainer)
│   │   ├── PickButton (Button)
│   │   ├── FileLabel (Label)
│   │   └── FileDialog (FileDialog)
│   ├── DifficultyStep (VBoxContainer)
│   │   ├── EasyButton, NormalButton, HardButton, ExpertButton
│   └── ProcessingStep (VBoxContainer)
│       ├── ProgressBar (ProgressBar)
│       └── StatusLabel (Label)
├── ErrorDialog (AcceptDialog)
└── NavigationBar (HBoxContainer)
    ├── BackButton (Button)
    └── ContinueButton (Button)
~~~

## Implementation Steps

1. Build the scene with the exact node names above.
2. Use `visible = true/false` on `FileStep`, `DifficultyStep`, and `ProcessingStep`; do not use `visibility_mode`.
3. Configure `FileDialog` filters: `*.wav ; WAV audio`, `*.ogg ; OGG audio`, `*.mp3 ; MP3 audio`.
4. Disable Continue until a file is selected; disable it again until a difficulty is selected.
5. Set `ProgressBar.min_value = 0`, `max_value = 100`.
6. Add `AcceptDialog` for errors; connect its `confirmed` signal to return to the file step.
7. Anchor the root to full rect; center the panel; keep 24 px margins.

## Acceptance Criteria

- [x] Wizard shows exactly one step at a time. *(Steps toggle via `visible` only; `_show_step()` enforces exclusivity. Test: `_visible_step_count() == 1` at start and after every transition.)*
- [x] File dialog filters audio extensions. *(Single scene FileDialog with `*.wav ; WAV audio`, `*.ogg ; OGG audio`, `*.mp3 ; MP3 audio`. Test asserts exactly 3 filters.)*
- [x] Continue is disabled until required input exists. *(Disabled until a file is picked, disabled again until a difficulty is chosen; Back gates per step. Test covers all four gating states.)*
- [x] Error dialog can be dismissed and returns to a usable step. *(OK press emits `confirmed` → `_show_step(Step.FILE)`. Test presses the real OK button.)*
- [x] Scene parses and runs without errors. *(Builder-generated `.tscn`; `--check-only` clean; `--quit-after 60` gameplay run clean; fixture suite 50/50.)*

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/upload_wizard.gd
godot --headless --path . --quit-after 60
~~~

Verified 2026-12-07: `--check-only` clean; scene rebuilt from
`tools/builders/upload_wizard_builder.gd` (saved `.tscn` contains the root
script, all contract-named children, and the three FileDialog filters);
fixture suite `godot --headless --path . -s res://tools/tests/test_upload_wizard.gd`
**50/50 PASS, exit 0** (structure 13, initial gating 4, filters 5, file flow 6,
difficulty flow 6, back navigation 7, error dialog 6, progress bar 3).
`godot --headless --path . --quit-after 60` runs the gameplay scene with zero
script errors (only the documented baseline exit-time leak warnings).

## Pitfalls

- Do not use `Control.VISIBLE_MODE_DISABLED`; it is not the API for hiding a step.
- Do not create a new FileDialog per click; reuse the one in the scene.

## Handoff

Task 6 wires the buttons and step transitions.
