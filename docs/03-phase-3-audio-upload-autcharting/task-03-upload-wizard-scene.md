# Task 3 — Upload Wizard Scene

## Summary
Create `upload_wizard.tscn` — a step-by-step UI for uploading a music file, selecting difficulty, and viewing progress.

## Description
The upload wizard is the user-facing interface for adding new songs. It guides the user through file selection, difficulty choice, beat detection progress, and auto-charting results. Built as a `Control`-based scene with a multi-step flow.

## Acceptance Criteria
- [ ] Wizard has 3 steps: (1) File selection, (2) Difficulty selection, (3) Processing.
- [ ] Step 1: `FileDialog` to pick an audio file (OGG, WAV, MP3 via import).
- [ ] Displays selected file name and duration after loading.
- [ ] Step 2: Four difficulty buttons — Easy, Normal, Hard, Expert.
- [ ] Step 3: Progress bar showing detection and generation progress.
- [ ] "Cancel" button on each step returns to the previous step or main menu.
- [ ] "Continue" button disabled until required input is provided (file selected / difficulty chosen).
- [ ] Scene transitions to beatmap editor after chart generation completes.

## Implementation Notes
Scene hierarchy:
```
UploadWizard (Control)
├── StepIndicator (HBoxContainer — shows step dots)
├── StepPanel (VBoxContainer)
│   ├── Step 1: FileSelector (LineEdit + Button → FileDialog)
│   ├── Step 2: DifficultyButtons (VBoxContainer with 4 Buttons)
│   └── Step 3: ProgressBar + StatusLabel
├── NavigationBar (HBoxContainer)
│   ├── CancelButton (Button)
│   └── ContinueButton (Button)
└── Background (ColorRect or TextureRect)
```
- Use `visibility_mode = Control.VISIBLE_MODE_DISABLED` to hide inactive steps.
- Store selected file path and difficulty as properties on the wizard.
- Connect to `AudioManager` for initial file loading validation.

## Dependencies
- Phase 1: Task 1 (Project Structure)
