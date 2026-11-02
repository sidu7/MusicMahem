# 02 — Scene Structure

## Overview
All scenes are stored under `scenes/`. Each scene has a matching `.tscn` file and a script under `scripts/`.

## Scene Tree

```
scenes/
├── main_menu.tscn              # Title screen + Play / Upload / Settings
├── song_browser.tscn           # Song list + best scores
├── upload_wizard.tscn          # File picker → difficulty → generate
├── beatmap_editor.tscn         # Preview + add/delete/move notes
├── gameplay.tscn               # Full gameplay scene
├── left_note.tscn              # Red LEFT note prefab
└── right_note.tscn             # Blue RIGHT note prefab
├── drum.tscn                   # Central drum visual (LEFT + RIGHT halves)
├── hud.tscn                    # Score, combo, accuracy overlay
├── judgment.tscn               # "Perfect!" / "Good!" / "Miss!" popup
├── hit_effect.tscn             # Spark/flash FX on successful hit
├── rank_screen.tscn            # End-of-song rank display
└── settings.tscn               # Keybinds, speed, lane count, volume
```

## Top-Level Scene: `gameplay.tscn`

```
Node2D (Root — gameplay.gd)
│
├── Camera2D
│
├── CanvasLayer — HUD (hud.tscn instance)
│   ├── ScoreLabel
│   ├── ComboLabel
│   ├── AccuracyLabel
│   ├── RankLabel (hidden until end)
│   └── JudgmentLabel (judgment.tscn instance)
│
├── NoteContainer (Node2D)
│   └── [NoteBase instances spawned at runtime]
│
├── DrumVisual (drum.tscn instance)
│   ├── LeftHalf  (ColorRect / Sprite2D — red)
│   └── RightHalf (ColorRect / Sprite2D — blue)
│
├── HitZone (invisible collision line at hit position)
│
└── AudioStreamPlayer — loads the song
```

## Scene: `drum.tscn`

```
Node2D (drum.gd)
│
├── LeftZone (Area2D — red circle)
│   └── CollisionShape2D
│
├── RightZone (Area2D — blue circle)
│   └── CollisionShape2D
│
└── DrumBody (Node2D — center decoration)
    └── [Placeholder: simple shape or later cat face]
```

## Scene: `left_note.tscn`

```
NoteBase (left_note.gd — extends Node2D)
│
└── NoteVisual (ColorRect / Sprite2D — red circle)
```

## Scene: `right_note.tscn`

```
NoteBase (right_note.gd — extends Node2D)
│
└── NoteVisual (ColorRect / Sprite2D — blue circle)
```

## Scene: `hud.tscn`

```
CanvasLayer (hud.gd)
│
├── VBoxContainer (top-right)
│   ├── ScoreLabel      # "000000"
│   ├── ComboLabel      # "10 COMBO"
│   └── AccuracyLabel   # "98.5%"
│
├── RankLabel           # Hidden during gameplay
│
└── JudgmentPanel (judgment.tscn instance)
    └── JudgmentLabel   # "Perfect!" / "Good!" / "Miss!"
```

## Scene: `rank_screen.tscn`

```
CanvasLayer (rank_screen.gd)
│
├── VBoxContainer
│   ├── TitleLabel      # "Song Complete!"
│   ├── RankSprite      # Big S/A/B/C/D letter
│   ├── ScoreLabel
│   ├── StatsBox
│   │   ├── Perfects: X
│   │   ├── Goods: X
│   │   ├── Oks: X
│   │   ├── Poors: X
│   │   └── Misses: X
│   ├── MaxComboLabel
│   ├── AccuracyLabel
│   ├── Separator
│   ├── SaveScoreButton
│   ├── RetryButton
│   └── BackToMenuButton
```

## Scene: `upload_wizard.tscn`

```
Control (upload_wizard.gd)
│
├── VBoxContainer
│   ├── TitleLabel      # "Upload a Song"
│   ├── SongFileLabel   # Shows selected file path
│   ├── BrowseButton
│   ├── DifficultyLabel
│   ├── DifficultyDropdown   # Easy / Normal / Hard / Expert
│   ├── BPMLabeled
│   ├── BPMInput            # Auto-filled, editable
│   ├── AnalyzeButton
│   ├── ProgressBar         # Shows detection progress
│   └── StatusLabel         # "Analyzing..." / "Ready to edit"
```

## Scene: `beatmap_editor.tscn`

```
Node2D (beatmap_editor.gd)
│
├── Camera2D
│
├── AudioStreamPlayer
│
├── NoteContainer
│   └── [NoteBase instances]
│
├── DrumVisual (drum.tscn instance)
│
├── TimelineControl (custom Control)
│   ├── Playhead (visible line)
│   ├── BeatMarkers (thin vertical lines)
│   └── NoteMarkers (colored dots on the line)
│
├── ControlBar (HBoxContainer)
│   ├── PlayPauseButton
│   ├── ZoomInButton
│   ├── ZoomOutButton
│   ├── SnapToggle
│   ├── AddLeftButton
│   ├── AddRightButton
│   ├── SaveButton
│   └── BackButton
```

## Scene: `main_menu.tscn`

```
Control (main_menu.gd)
│
├── VBoxContainer (centered)
│   ├── TitleLabel      # "MusicMahem"
│   ├── PlayButton
│   ├── UploadButton
│   ├── SettingsButton
│   └── QuitButton
│
└── Background (ColorRect or TextureRect)
```

## Scene: `song_browser.tscn`

```
Control (song_browser.gd)
│
├── VBoxContainer
│   ├── TitleLabel      # "Select a Song"
│   ├── SongList (ItemList or custom GridContainer)
│   │   └── [SongEntry items: title, artist, BPM, best score]
│   └── Separator
│   ├── BackButton
│   └── UploadButton
```

## Scene: `settings.tscn`

```
Control (settings.gd)
│
├── VBoxContainer
│   ├── TitleLabel      # "Settings"
│   ├── SectionLabel    # "Controls"
│   ├── LeftKeyBind      # Button showing "D"
│   ├── RightKeyBind     # Button showing "K"
│   ├── SectionLabel    # "Gameplay"
│   ├── ScrollSpeedSlider
│   ├── VolumeSlider
│   ├── SectionLabel    # "Audio"
│   ├── MasterVolumeSlider
│   ├── MusicVolumeSlider
│   ├── SFXVolumeSlider
│   ├── Separator
│   └── SaveAndBackButton
```
