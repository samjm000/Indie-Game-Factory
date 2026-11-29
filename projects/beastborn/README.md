# Beastborn (v0.1 Vertical Slice)

> Working title — commercial naming clearance is pending. Original procedural placeholders only; no external or copyrighted assets are used.

Beastborn is a single-player fantasy arcade beat 'em up prototype built with **Godot 4** and **GDScript**. The v0.1 vertical slice covers one ~3,000 px village street with belt-scrolling movement, three locked encounter zones, Goblin and Brute enemies, a final-zone Boss, an earned-orb Beast Form transformation, HUD/overlays, and full run restart.

## Requirements

- **Godot 4** (verified on Windows with `Godot_v4.7.2-stable_win64_console.exe`)
- Native Windows PowerShell

## Controls

| Key | Action | Behavior |
| --- | --- | --- |
| `W` `A` `S` `D` or Arrow keys | `move_up`, `move_left`, `move_down`, `move_right` | Belt-scrolling movement across the street (`X: 28–2972`, `Y: 420–620`) |
| `J` | `attack` | Sword strike in facing direction (range & depth checked, cooldown, knockback) |
| `K` | `jump` | Visual vertical jump keeping ground shadow and depth sorting anchored |
| `L` | `transform` | Activate 12-second **Beast Form** once 3 orbs are earned from enemy kills |
| `R` | `restart` | Restart a fresh run from the Victory or Defeat screen |

## Launching the Game

From the repository root (`C:\Code\games`) in PowerShell:

```powershell
$godot = 'C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe'
& $godot --path projects/beastborn
```

## Headless Import & Automated Verification

Run the Godot headless import, smoke launch, and dependency-free test scripts:

```powershell
$godot = 'C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe'
$project = (Resolve-Path -LiteralPath 'projects/beastborn').Path

# 1. Headless import & smoke launch
& $godot --headless --path $project --editor --import
& $godot --headless --path $project --quit-after 2

# 2. Automated verification suites (exit 0 on pass, 1 on failure)
& $godot --headless --path $project --script res://tests/task3-check.gd
& $godot --headless --path $project --script res://tests/task4-check.gd
& $godot --headless --path $project --script res://tests/task5-check.gd
& $godot --headless --path $project --script res://tests/task6-check.gd
```

To run the full graphical end-to-end verification and capture 1280×720 screenshots to `projects/beastborn/reports/`:

```powershell
& $godot --path $project --script res://tests/task6-check.gd -- --capture-reports
```

## Project Layout

- `project.godot` — Godot 4 configuration (`1280×720`, Compatibility renderer, input map)
- `scenes/main.tscn` — Village street arena, Y-sorted `Actors`, `Player`, `HitFeedback`, `Camera2D`, and `HUD`
- `scenes/enemy.tscn` — Procedural enemy actor (`goblin`, `brute`, `boss` variants)
- `scripts/arena/main.gd` — Street geometry, encounter zones, gates, boss win/lose flow, camera follow & shake, restart
- `scripts/player.gd` — Belt-scrolling movement, visual jump, sword combat, orbs, and 12-second Beast Form
- `scripts/enemy.gd` — Approach/telegraph/attack/recover/dead state machine and variant tuning
- `scripts/hud.gd` — Health bar, orb/beast meter, encounter indicator, boss health bar, start banner, and end overlays
- `scripts/hit_feedback.gd` — World-space hit starbursts and floating damage numbers
- `tests/` — Dependency-free GDScript verification scripts (`task3-check.gd` through `task6-check.gd`)
- `reports/` — Rendered verification screenshots captured via `--capture-reports`

## Placeholder Art & Future Art Hooks

Character silhouettes are procedural `Polygon2D` groups under each actor's `Silhouette` node (standing ~100–120 px tall at `1280×720`), separated from the grounded `Shadow` node so hand-painted sprites or animated rigs can replace the placeholder polygons without changing movement, sorting, or combat logic.

## Remaining Manual Checks

Automated scripts drive simulated input actions and verify rendered screenshots, but a live human keyboard playthrough (feeling combat pacing, jump responsiveness, enemy telegraph timing, and a full 2–3 minute clear from Village Gate through the Ironjaw Warchief) remains recommended.
