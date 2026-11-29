# Beastborne — Level 1: Escape from the Entrapment Castle

> Dark-fantasy retro action vertical slice built in **Godot 4** and **GDScript**. Original procedural placeholders only; zero external or copyrighted assets. See [docs/STORY.md](../../docs/STORY.md) for lore and deferred roadmap.

## Overview
Freed from your prison cell by a drunken master under the Shakan's eternal night, fight or evade **Undead Castle Guards** and swooping **Night Bats**, claim the glowing **Iron Gate Key**, and break out through the fortress **Exit Gate**.

Complete loop: **Start Screen** → **Drunken Master Intro** → **Playable Level 1** → **Win (Escaped!)** or **Lose (0 HP)** → **Instant Restart**.

## Requirements
- **Godot 4** (verified on Windows with `Godot_v4.7.2-stable_win64_console.exe`)
- Native Windows PowerShell

## Controls

| Key | Action | Behavior |
| --- | --- | --- |
| `Enter` or `Space` | `confirm` | Advance Start Screen & Intro; restart on Win/Lose screen |
| `W` `A` `S` `D` or Arrow keys | `move_*` | Belt-scrolling movement across the castle corridor (`Y: 420–620`) |
| `J` | `attack` | Iron sword strike in facing direction (hits Undead Guards & hovering Night Bats) |
| `K` | `jump` | Visual vertical jump keeping shadow & depth sorting grounded |
| `R` | `restart` | Instant restart from the Victory or Defeat screen |

## Launching the Game
From the repository root (`C:\Code\games`) in PowerShell:

```powershell
$godot = 'C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe'
& $godot --path projects/beastborn
```

## Headless Import & Automated Verification
```powershell
$godot = 'C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe'
$project = (Resolve-Path -LiteralPath 'projects/beastborn').Path

# 1. Headless import & smoke launch
& $godot --headless --path $project --editor --import
& $godot --headless --path $project --quit-after 2

# 2. Level 1 end-to-end verification (exits 0 on pass, 1 on fail)
& $godot --headless --path $project --script res://tests/level1-check.gd
```

To run graphical verification and capture `1280×720` screenshots to `projects/beastborn/reports/`:
```powershell
& $godot --path $project --script res://tests/level1-check.gd -- --capture-reports
```

## Project Layout
- `project.godot` — Godot 4 configuration (`1280×720`, Compatibility renderer, input map)
- `scenes/main.tscn` — Entrapment Castle scene (`CastleBackdrop`, Y-sorted `Actors` + `Player`, `HitFeedback`, `Camera2D`, `HUD`)
- `scenes/enemy.tscn` — Procedural enemy silhouettes (`undead_guard` and flying `bat`)
- `scripts/level1_data.gd` — Data-driven Level 1 layout, spawns, intro text, and future-scope capability flags
- `scripts/arena/main.gd` — `TITLE -> INTRO -> PLAYING -> VICTORY/DEFEAT` state machine, interactables, camera follow/shake, instant restart
- `scripts/castle_backdrop.gd` — Procedural nocturnal castle corridor, prison cell, flickering torches, key alcove, and exit archway
- `scripts/player.gd` — Escaped warrior movement, jump, sword combat, HP/death, and dormant future Beast Form unlock hook
- `scripts/enemy.gd` — Undead Guard & Night Bat AI (`IDLE/APPROACH/TELEGRAPH/ATTACK/RECOVER/DEAD`)
- `scripts/castle_key.gd` & `scripts/exit_gate.gd` — Signal-driven Iron Gate Key pickup and raising portcullis Exit Gate
- `scripts/hud.gd` — Start screen, Drunken Master intro card, dark-fantasy HUD, toasts, and Win/Lose overlays
- `scripts/hit_feedback.gd` — World-space hit sparks and floating damage numbers
- `tests/level1-check.gd` — End-to-end Level 1 acceptance suite (`tests/legacy/` holds archived v0.1 prototype tests)
