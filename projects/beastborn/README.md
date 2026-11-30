# Beastborne — 4-Act Dark-Fantasy Action RPG Beat-'Em-Up

**Engine:** Godot 4.7.2 (`1280×720`, GL Compatibility renderer, 100% GDScript)  
**Project Root:** `projects/beastborn/`

## Launch & Play (Windows PowerShell)
```powershell
& 'C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --path 'C:\Code\games\projects\beastborn'
```

## Controls
| Action | Keyboard / Mouse |
| --- | --- |
| Move (2.5D ground plane) | `WASD` or Arrow Keys |
| Aim | Movement direction or Mouse cursor |
| 3-Hit Sword Combo (accelerating lunge) | `Left-Click` or `J` |
| Power Move (heavy cleave — **shatters enemy shields!**) | `Right-Click` or `U` |
| Arcane Blade Wave (piercing projectile, costs 1 Magic Orb) | `Q` |
| Altered Beast Transformation (unlocked in Skill Tree, costs 3 Orbs) | `L` |
| Jump | `Space` or `K` |
| Interact (UP/DOWN/LEFT/RIGHT Doors, Chests, Shops, Shrines, NPCs) | `E` |
| Eat Roasted Apple / Healing Draught | `H` |
| Open Skill Tree & Beastborne Arts | `T` |
| Pause Menu (Resume, Skill Tree, Save, Sound ON/OFF, Title) | `ESC` |

## 4-Act Campaign Overview (16 Connected Rooms)
1. **Act I — Escape from the Entrapment Castle:** Prison Hall (`act1_corridor`), Warden's Armory (`UP` door for the Iron Key), Subterranean Dungeon Pit (`DOWN` door for hidden treasure), and Ironjaw's Gate (**Boss 1: Ironjaw Warden**).
2. **Act II — Oakhaven Moonlit Village & Viaduct Bridge:** Village Square with enterable **Bram's Blacksmith Forge** (6 Weapon Tiers & 5 Armor Tiers with live hero visual upgrades), **The Red Boar Apothecary**, Smuggler's Cellar (`DOWN`), and the Viaduct Bridge (**Boss 2: Warlord Grishnak** & Horned Pig-Brutes).
3. **Act III — Eternal-Night Forest & Sunken Crypt:** Haunted Woods, **Ancient Moon Shrine** (`UP` — restore HP/Orbs, unlock Beastborne Skills, and recruit **Aldric the Arcanist** as a permanent Wizard Ally!), Sunken Crypt (`DOWN`), and Bone Sanctum (**Boss 3: High Necromancer Malakor**).
4. **Act IV — The Shakan's Obsidian Citadel:** Citadel Approach, Crimson Blood Gallery (**Boss 4: Blood Knight Vane**), and **The Shakan's Obsidian Throne** (`UP` — **Final Boss: The Shakan**, multi-phase vampire lord with shadow-blink & crimson dagger fan!).

## Automated Tests & Local Gemma 4 12B / Aider Runner
Run the full verification suite from PowerShell:
```powershell
$g = 'C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe'
$p = 'C:\Code\games\projects\beastborn'
& $g --headless --path $p --editor --import
& $g --path $p --quit-after 300 --script res://tests/test_campaign_e2e.gd
```
Dispatch scoped local LLM coding jobs to LM Studio (`http://192.168.1.166:1234/v1`, `google/gemma-4-12b-qat`) via Aider:
```powershell
& 'C:\Code\games\tools\Run-GemmaAiderJob.ps1' -JobFile 'docs\gemma_jobs\job-04-equipment-catalog.json'
```
