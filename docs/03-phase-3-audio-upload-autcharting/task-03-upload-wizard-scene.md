# Task 3 — Upload Wizard Scene

> **Phase:** Phase 3 — Audio Upload & Auto-Charting  
> **Status:** ⬜ TODO  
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

- [ ] Wizard shows exactly one step at a time.
- [ ] File dialog filters audio extensions.
- [ ] Continue is disabled until required input exists.
- [ ] Error dialog can be dismissed and returns to a usable step.
- [ ] Scene parses and runs without errors.

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/ui/upload_wizard.gd
godot --headless --path . --quit-after 60
~~~

## Pitfalls

- Do not use `Control.VISIBLE_MODE_DISABLED`; it is not the API for hiding a step.
- Do not create a new FileDialog per click; reuse the one in the scene.

## Handoff

Task 6 wires the buttons and step transitions.
