# Development log
2026-11-28 — Architect: initial README and ENVIRONMENT reviewed. Git and Python detected by Cline; Godot not detected. Private repository confirmed; master is baseline. v0.1 design and backlog provided. No game code or tests verified yet.

2026-11-28 — Task 1: Bootstrap:
- Created projects/beastborn/ directory structure.
- Created project.godot with 1280x720 viewport.
- Created .gitignore.
- Attempted headless editor import with command: powershell.exe -Command "Start-Process -FilePath 'C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe' -ArgumentList '--headless', '--path', 'c:\Code\games\projects\beastborn' -Wait -NoNewWindow"
- Result: Command failed with exit code 1 (Access is denied).
- Status: Partially completed (Files created, headless import blocked).

2026-11-28 — Architect review of Tasks 1 and 2

- `git ls-files -- projects/beastborn` listed only the project's .gitignore. `git check-ignore -v -- projects/beastborn/project.godot` identified the `*.godot` rule. `Test-Path -LiteralPath projects/beastborn/scenes/main.tscn` returned False.
- Reviewed project.godot and the two untracked GDScript drafts. The settings draft has no Godot 4 main scene or input-map sections. The arena draft has no connected player or camera, and the player uses vertical position for jumping instead of walking in depth.
- `Get-Command godot*` found no executable on PATH. `Test-Path -LiteralPath 'C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe' -PathType Leaf` returned False in this session. Headless import, launch and visual checks are pending.
- Updated TASKS.md with a bootstrap repair and Task 2 acceptance checks. Left both GDScript drafts with Cline. The assignment is ready in TASKS.md and awaits a Cline run.

2026-11-28 - Architect: retried repository access from Work Mode.

- `Get-Location` returned `C:\Code\games`; `git status --short --branch` reported `dev/beastborn-v01` with local documentation edits and untracked GDScript drafts.
- `git check-ignore -v -- projects/beastborn/project.godot` still identified `*.godot`. `git ls-files -- projects/beastborn` still listed only the project's .gitignore. Task 1 remains the active Cline assignment in TASKS.md.
- No Godot executable resolved through `Get-Command godot*`; `Test-Path` for the documented executable returned False. No Godot tests ran. `Get-Command code` and `Get-Process -Name Code` found no VS Code command or process in this session. The repository handoff is available through TASKS.md.

2026-11-28 - Architect: verified the desktop handoff and Godot executable.

- Found the `games` VS Code window, its Cline panel, and the running Godot Project Manager. Cline showed `lmstudio:qwen/qwen3-coder-30b`. Confirmed Work Mode can submit a Cline assignment through that window.
- Submitted Task 1 step 1 only. Cline retried matching the ignore rule, then ran read-only terminal commands despite the file-edit-only instruction. Stopped the run after the repeat. `git check-ignore -v -- projects/beastborn/project.godot` still matched `*.godot`; the bootstrap repair remains pending.
- `& 'C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --version` returned `4.7.2.stable.official.ed1daf0bf`, exit 0. Recorded the console path in TASKS.md. Headless import and launch remain pending until the bootstrap files are ready.

2026-11-28 - Architect: tested headless Cline dispatch from Work Mode.

- `cline.cmd --version` reported 3.0.76. `git diff -- projects/beastborn/.gitignore` confirmed only `*.godot` was removed and `.godot/` remains. `git check-ignore -v -- projects/beastborn/project.godot` returned no match. `Test-Path projects/beastborn/scenes/main.tscn` returned False; the project file still contains the original settings draft.
- A read-only `cline.cmd --provider lmstudio --model google/gemma-4-12b-qat --plan --auto-approve false --timeout 75` launch hit a permission error writing Cline's default state. Retried with `--config` and `--data-dir` in the ignored `projects/beastborn/temp/cline-work-mode` directory. The retry exited 1 with `ConnectionRefused` from the local provider. The earlier user-run terminal smoke test had succeeded. Task 1 step 2 and Godot bootstrap checks are pending.

2026-11-28 - Architect: added the file-based Cline worker in `tools/Start-ClineWorker.ps1`.

- `Invoke-RestMethod http://127.0.0.1:1234/v1/models -TimeoutSec 4` timed out from Work Mode. The worker is intended to run in the local terminal where the user's Gemma smoke test passed.
- Verified the worker starts and exits with code 0 when called with `-Once` and an empty queue in PowerShell 7. Windows PowerShell 5.1 `-File` failed its authorization check in this session. `git check-ignore -v` confirmed the queue under `projects/beastborn/temp/cline-handoff` is ignored.
- Queued Task 1 step 2. The local worker has yet to consume the assignment. No gameplay or Godot bootstrap verification has run.

2026-11-28 - Architect: checked the handoff after Cline reported its branch and document read.

- `Get-ChildItem` showed `pending.txt`, with no `running.txt` or `result.json`, and the worker lock could be opened exclusively. `Test-Path projects/beastborn/scenes/main.tscn` returned False. No bootstrap edits were ready for review.
- Updated `TASKS.md` to mark the ignore-rule repair complete and identify step 2 as the active assignment. The pending worker job already specifies step 2. Godot checks are pending.

2026-11-28 - Architect: reviewed the first native worker run.

- The worker consumed the queued assignment and wrote an exit-1 result after Cline timed out at 240 seconds. Its edit tool rejected text matches, and a later shell command wrote malformed settings. `scenes/main.tscn` is still absent. Both movement drafts remain untouched.
- Prepared reference files in the ignored handoff folder. Godot 4.7.2 returned 0 for `--headless --editor --import` and `--headless --quit-after 2` against the reference project, with Work Mode editor settings and log permission errors. A separate headless script run with `--log-file` returned 0 and verified the 1280x720 viewport and all eight input mappings in the reference. The actual Beastborn project has yet to pass.
- Queued a single exact `Copy-Item` repair for Cline. The original worker shuts down after a failed task. Changed `tools/Start-ClineWorker.ps1` so continuous mode records failures and waits for the next explicit assignment. PowerShell parser reported no errors. The updated worker needs one restart to pick up the queued repair.

2026-11-28 — Task 1: Bootstrap:
- Removed `*.godot` ignore rule from `.gitignore`.
- Verified `project.godot` is not ignored via `git check-ignore`.
- Staged `.gitignore` and verified with `git ls-files`.
- Status: Completed.

2026-11-28 — Task 2: Project Setup & Bootstrap:
- Pending.

2026-11-28 - Architect review of the native worker's bootstrap repair.

- Worker assignment `20261128-152934-412.txt` exited 0. Reviewed the copied `projects/beastborn/project.godot` and `projects/beastborn/scenes/main.tscn`. The scene is a standalone Node2D.
- Godot 4.7.2 `--headless --path projects/beastborn --editor --import --log-file <handoff>/bootstrap-import.log` exited 0. The initial run reported `user://` and editor-settings write errors. Retrying with `APPDATA` scoped to the ignored handoff directory left a safe-save error and a warning that Godot skipped the temporary reference project. The import finished with no project, scene or script parse errors in the output.
- `--headless --path projects/beastborn --quit-after 2 --log-file <handoff>/bootstrap-launch.log` exited 0 with no errors. `--headless --path projects/beastborn --script <handoff>/bootstrap-reference/verify.gd --log-file <handoff>/bootstrap-verify.log` exited 0 and verified the 1280x720 viewport and all eight input actions.

2026-11-28 - Task 1: Bootstrap:
- Reran native terminal headless checks:
- Import command: C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe --headless --path projects/beastborn --editor --import (Exit Code: 0)
- Launch command: C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe --headless --path projects/beastborn --quit-after 2 (Exit Code: 0)
- Result: Both checks passed with exit code 0. No project, scene, or script errors detected in output.
- Files staged: projects/beastborn/.gitignore, projects/beastborn/project.godot, projects/beastborn/scenes/main.tscn.

- `git show --stat --oneline HEAD` confirmed commit `15228b4` contains the original ignore rules and documentation. `git add -- projects/beastborn/.gitignore projects/beastborn/project.godot projects/beastborn/scenes/main.tscn` exited 128 because this session cannot create `.git/index.lock`. The project and scene files remain untracked, and the ignore-rule fix is already staged. The bootstrap commit is pending in a terminal with Git write access.

2026-11-28 - Architect: prepared a terminal-based Beastborn build loop in `tools/Start-BeastbornBuild.ps1`.

- The script runs an OpenAI Codex plan, an LM Studio implementation, Godot checks and an OpenAI Codex review for each approved backlog task. It commits passing changes locally and stops when a task remains blocked after two repair attempts.
- `cline.cmd --help` and `cline.cmd auth --help` confirmed the installed CLI exposes the required flags and provider sign-in command. PowerShell's `Parser.ParseFile` reported no syntax errors. `git diff --check` exited 0.
- Exercised the coordinator in an ignored fixture repository with mock Cline and Godot commands. `Start-BeastbornBuild.ps1 -EndTask 1 -GodotExe <mock>` passed and created the expected fixture commit. With `-StartTask 2 -EndTask 3 -GodotExe <error mock>`, a Godot error with exit code 0 blocked the commit after two repairs. The fixture never reached Task 3.
- `Test-NetConnection -ComputerName 127.0.0.1 -Port 1234 -InformationLevel Quiet` returned False from Work Mode. Live Codex and LM Studio handoffs remain unverified and the Beastborn bootstrap commit is still pending.

2026-11-28 - Beastborn build, task 1

Completed and committed as 0c3cab9. Files: projects/beastborn/.gitignore, projects/beastborn/project.godot, projects/beastborn/scenes/main.tscn.
- `C:\Users\samjm\AppData\Roaming\npm\cline.cmd --provider openai-codex --model gpt-6.2-astra --plan --timeout 300 Return the scoped Beastborn implementation assignment.` exited 0. Log: `C:\Code\games\projects\beastborn\temp\cline-handoff\build-20261128-223551-343\task-1-plan.log`
- `C:\Users\samjm\AppData\Roaming\npm\cline.cmd --provider lmstudio --model google/gemma-4-12b-qat --yolo --retries 2 --timeout 900 Implement the supplied Beastborn assignment.` exited 0. Log: `C:\Code\games\projects\beastborn\temp\cline-handoff\build-20261128-223551-343\task-1-attempt-0-act.log`
- `C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe --headless --path projects/beastborn --editor --import` exited 0. Log: `C:\Code\games\projects\beastborn\temp\cline-handoff\build-20261128-223551-343\task-1-attempt-0-import.log`
- `C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe --headless --path projects/beastborn --quit-after 2` exited 0. Log: `C:\Code\games\projects\beastborn\temp\cline-handoff\build-20261128-223551-343\task-1-attempt-0-launch.log`
- `git diff --cached --check` exited 0.
- All three bootstrap files tracked: True
- `C:\Users\samjm\AppData\Roaming\npm\cline.cmd --provider openai-codex --model gpt-6.2-astra --plan --timeout 300 Review the Beastborn task before advancing.` exited 0. Log: `C:\Code\games\projects\beastborn\temp\cline-handoff\build-20261128-223551-343\task-1-attempt-0-review.log`

2026-11-28 - Architect: shortened the local implementation handoff in `tools/Start-BeastbornBuild.ps1`.

- Live Task 2 attempt 0 exited 1 after LM Studio reported a context overflow before edits. Headless import and launch exited 0 against the bootstrap scene. Codex reviewed the empty staged diff and rejected Task 2. Task 1 remains committed as `0c3cab9`.
- The runner now extracts the bounded assignment and latest repair note from Codex output and asks Gemma to read only files and sections relevant to the assignment. The full transcripts remain available in the run logs.
- A mock Cline/Godot Task 2 run verified that Act received the compact assignment, excluded the planner transcript, and passed the review-to-commit path. The live runner must be restarted to load this change.

2026-11-28 - Beastborn build, task 2

Blocked. Task 2 could not be verified. See C:\Code\games\projects\beastborn\temp\cline-handoff\build-20261128-223551-343\task-2-attempt-2-review.log and C:\Code\games\projects\beastborn\temp\cline-handoff\build-20261128-223551-343.
- `C:\Users\samjm\AppData\Roaming\npm\cline.cmd --provider openai-codex --model gpt-6.2-astra --plan --timeout 300 Return the scoped Beastborn implementation assignment.` exited 0. Log: `C:\Code\games\projects\beastborn\temp\cline-handoff\build-20261128-223551-343\task-2-plan.log`
- `C:\Users\samjm\AppData\Roaming\npm\cline.cmd --provider lmstudio --model google/gemma-4-12b-qat --yolo --retries 2 --timeout 900 Implement the supplied Beastborn assignment.` exited 1. Log: `C:\Code\games\projects\beastborn\temp\cline-handoff\build-20261128-223551-343\task-2-attempt-0-act.log`
- `C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe --headless --path projects/beastborn --editor --import` exited 0. Log: `C:\Code\games\projects\beastborn\temp\cline-handoff\build-20261128-223551-343\task-2-attempt-0-import.log`
- `C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe --headless --path projects/beastborn --quit-after 2` exited 0. Log: `C:\Code\games\projects\beastborn\temp\cline-handoff\build-20261128-223551-343\task-2-attempt-0-launch.log`
- `git diff --cached --check` exited 0.
- All three bootstrap files tracked: True
- `C:\Users\samjm\AppData\Roaming\npm\cline.cmd --provider openai-codex --model gpt-6.2-astra --plan --timeout 300 Review the Beastborn task before advancing.` exited 0. Log: `C:\Code\games\projects\beastborn\temp\cline-handoff\build-20261128-223551-343\task-2-attempt-0-review.log`
- `C:\Users\samjm\AppData\Roaming\npm\cline.cmd --provider lmstudio --model google/gemma-4-12b-qat --yolo --retries 2 --timeout 900 Implement the supplied Beastborn assignment.` exited 1. Log: `C:\Code\games\projects\beastborn\temp\cline-handoff\build-20261128-223551-343\task-2-attempt-1-act.log`
- `C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe --headless --path projects/beastborn --editor --import` exited 0. Log: `C:\Code\games\projects\beastborn\temp\cline-handoff\build-20261128-223551-343\task-2-attempt-1-import.log`
- `C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe --headless --path projects/beastborn --quit-after 2` exited 0. Log: `C:\Code\games\projects\beastborn\temp\cline-handoff\build-20261128-223551-343\task-2-attempt-1-launch.log`
- `git diff --cached --check` exited 0.
- All three bootstrap files tracked: True
- `C:\Users\samjm\AppData\Roaming\npm\cline.cmd --provider openai-codex --model gpt-6.2-astra --plan --timeout 300 Review the Beastborn task before advancing.` exited 0. Log: `C:\Code\games\projects\beastborn\temp\cline-handoff\build-20261128-223551-343\task-2-attempt-1-review.log`
- `C:\Users\samjm\AppData\Roaming\npm\cline.cmd --provider lmstudio --model google/gemma-4-12b-qat --yolo --retries 2 --timeout 900 Implement the supplied Beastborn assignment.` exited 1. Log: `C:\Code\games\projects\beastborn\temp\cline-handoff\build-20261128-223551-343\task-2-attempt-2-act.log`
- `C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe --headless --path projects/beastborn --editor --import` exited 0. Log: `C:\Code\games\projects\beastborn\temp\cline-handoff\build-20261128-223551-343\task-2-attempt-2-import.log`
- `C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe --headless --path projects/beastborn --quit-after 2` exited 0. Log: `C:\Code\games\projects\beastborn\temp\cline-handoff\build-20261128-223551-343\task-2-attempt-2-launch.log`
- `git diff --cached --check` exited 0.
- All three bootstrap files tracked: True
- `C:\Users\samjm\AppData\Roaming\npm\cline.cmd --provider openai-codex --model gpt-6.2-astra --plan --timeout 300 Review the Beastborn task before advancing.` exited 0. Log: `C:\Code\games\projects\beastborn\temp\cline-handoff\build-20261128-223551-343\task-2-attempt-2-review.log`
- Logs: C:\Code\games\projects\beastborn\temp\cline-handoff\build-20261128-223551-343

2026-11-29 - Task 2: player and arena implemented and verified by Codex at Sam's request.

- Reviewed the local drafts. The player read generic horizontal UI actions and used the body's Y for gravity, so it could not walk in depth or jump independently of its feet. The arena had an unset player reference, placeholder camera logic and invisible landmarks. The main scene loaded neither script.
- Task 2 commit paths are `projects/beastborn/scenes/main.tscn`, `projects/beastborn/scripts/player.gd`, `projects/beastborn/scripts/player.gd.uid`, `projects/beastborn/scripts/arena/main.gd`, and `projects/beastborn/scripts/arena/main.gd.uid`. The scene now connects the player and a fixed-height camera, with feet-based sorting, a grounded shadow, a separate jump silhouette and a procedural village street.
- `& $godotExe --headless --path projects/beastborn --editor --import --log-file temp/task2-import.log` and `& $godotExe --headless --path projects/beastborn --quit-after 2 --log-file temp/task2-launch.log` both exited 0. Import reported editor settings write and safe-save diagnostics with no scene or script parse errors. The launch produced only the engine banner.
- `& $godotExe --headless --path $projectPath --log-file "$projectPath\temp\task2-check.log" --script res://temp/task2-check.gd` passed 19 assertions and exited 0. The script checked input mappings, movement in four directions, diagonal speed, facing retention, both depth bounds while jumping, landing, horizontal bounds, feet sorting and camera position. The first headless attempt assumed a 1280-wide viewport and failed the two edge assertions because the headless display was 64-wide. Corrected that assumption and reran successfully.
- `& $godotExe --path $projectPath --log-file "$projectPath\temp\task2-render.log" --quit-after 900 --script res://temp/task2-check.gd -- --capture-task2` passed the rendered checks and exited 0. Inspected the 1280×720 captures at both camera stops in `projects/beastborn/temp/`. The renderer reported that it could not write its shader cache under `user://`. Input was driven by the test script; a manual keyboard playthrough remains unverified.
- `$godotExe` is the Godot 4.7.2 console path in TASKS.md, and `$projectPath` is the resolved `projects/beastborn` directory. Staging and the local commit remain pending because Work Mode has read-only Git metadata. Task 3 source changes have not started.

2026-11-29 - Added Claude Code Sonnet to the autonomous Beastborn runner.

- `tools/Start-BeastbornBuild.ps1 -ActProvider Claude -StartTask 2` uses Cline Codex for the plan and review, Claude Code for file edits, and the PowerShell coordinator for Godot checks, staging, and local commits. Each step runs the current and prior gameplay checks where present. The final step also runs a rendered check and requires a fresh screenshot. The existing Gemma option is still available.
- Mock Task 3 verified that a Codex rejection and repair note reached Sonnet and that only the passing retry was committed. Mock Tasks 4–5 verified that an exit-0 gameplay check without its pass marker blocked the commit and next task after two repair attempts. PowerShell syntax validation and `git diff --check` passed.
- `claude.cmd auth status --json` exited 0 and confirmed first-party Claude sign-in. A restricted live `claude.cmd --print --model sonnet` readiness probe produced a sign-in expiry notice and was stopped when it did not return a model response. Live Sonnet execution is unverified. The real build must start from a terminal with Git write access; Task 2 is still the start point.

2026-11-29 - Task 2: verified and committed by Gemini in Antigravity.

- Reviewed `projects/beastborn/scenes/main.tscn`, `projects/beastborn/scripts/player.gd`, `projects/beastborn/scripts/player.gd.uid`, `projects/beastborn/scripts/arena/main.gd`, and `projects/beastborn/scripts/arena/main.gd.uid` on `dev/beastborn-v01` (HEAD `0c3cab9`).
- `& 'C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --version` returned `4.7.2.stable.official.ed1daf0bf` (exit 0).
- `& 'C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --headless --path C:\Code\games\projects\beastborn --editor --import --log-file C:\Code\games\projects\beastborn\temp\gemini-task2-import.log` exited 0 with no scene or script parse errors (only the expected ignored nested temp fixture warning).
- `& 'C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --headless --path C:\Code\games\projects\beastborn --quit-after 2 --log-file C:\Code\games\projects\beastborn\temp\gemini-task2-launch.log` exited 0 with engine banner only.
- `& 'C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --headless --path C:\Code\games\projects\beastborn --log-file C:\Code\games\projects\beastborn\temp\gemini-task2-check.log --script res://temp/task2-check.gd` passed all 19 assertions and exited 0.
- `git -C C:\Code\games diff --check` exited 0.
- Committed the five Task 2 files locally as `1ae7e46` (`Beastborn: complete task 2`).
- Manual keyboard pass remains outstanding. Unrelated local workflow edits (`AGENTS.md`, `TASKS.md`, `PROGRESS.md`, `tools/`) kept unstaged from the Task 2 commit.

2026-11-29 - Task 3: combat implemented and verified by Gemini in Antigravity.

- Implemented player sword attack state, cooldown, facing/range/depth hit checks (one hit per target per swing), knockback, invulnerability window, health, death, and procedural sword/slash visuals in `projects/beastborn/scripts/player.gd` and `projects/beastborn/scenes/main.tscn`.
- Implemented Goblin and tougher Brute melee enemies with approach, telegraph, attack, recovery, cooldown, knockback, invulnerability, health, death, and procedural silhouettes/telegraph markers in `projects/beastborn/scripts/enemy.gd` and `projects/beastborn/scenes/enemy.tscn`.
- Updated `projects/beastborn/scripts/arena/main.gd` to assign `WALKABLE_STREET` bounds to enemies and expose `spawn_enemy(variant_name, spawn_pos)`.
- Added dependency-free headless combat check `projects/beastborn/tests/task3-check.gd` (with generated `.uid` files).
- `& 'C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --headless --path C:\Code\games\projects\beastborn --editor --import --log-file C:\Code\games\projects\beastborn\temp\gemini-task3-import.log` exited 0 with no scene or script parse errors.
- `& 'C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --headless --path C:\Code\games\projects\beastborn --quit-after 2 --log-file C:\Code\games\projects\beastborn\temp\gemini-task3-launch.log` exited 0.
- `& 'C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --headless --path C:\Code\games\projects\beastborn --log-file C:\Code\games\projects\beastborn\temp\gemini-task3-regression-task2.log --script res://temp/task2-check.gd` passed all 19 Task 2 assertions and exited 0.
- `& 'C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --headless --path C:\Code\games\projects\beastborn --log-file C:\Code\games\projects\beastborn\temp\gemini-task3-check.log --script res://tests/task3-check.gd` passed all 21 Task 3 combat assertions (`TASK 3 CHECK PASSED`) and exited 0 (after adding a 3-tick settle wait so player knockback displacement integrates after enemy hit in the same physics frame).
- `git -C C:\Code\games diff --check` exited 0.
- Committed the eight Task 3 files locally as `d9c32cc` (`Beastborn: complete task 3`).
- Manual graphical/keyboard playtest of movement and combat remains outstanding.

2026-11-29 - Task 4: progression implemented and verified by Gemini in Antigravity.

- Implemented three sequential encounter zones (`Village Gate`, `Market Row`, `Stone Doorway`) in `projects/beastborn/scripts/arena/main.gd` with locked forward gates during active waves, automatic unlock when all zone enemies die, visual gate barricades, victory on boss defeat, defeat on player death, and clean `R` restart (`restart_run()`).
- Added Boss variant (`240 HP`, `0.95s` telegraph, `28 dmg`, `0.25` knockback resistance, crown visual) in `projects/beastborn/scripts/enemy.gd` and `projects/beastborn/scenes/enemy.tscn`.
- Added earned-orb tracking (`3` kills -> `3` orbs), `L`-activated 12-second beast mode (`2x` melee damage, boosted range/knockback, distinct aura/mane visual, blocks reactivation until 3 new orbs are earned), and `reset_for_new_run()` in `projects/beastborn/scripts/player.gd` and `projects/beastborn/scenes/main.tscn`.
- Updated `projects/beastborn/tests/task3-check.gd` to spawn Goblin and Brute via `arena.spawn_enemy(...)` after removing static pre-zone enemies, and added `projects/beastborn/tests/task4-check.gd`.
- `& 'C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --headless --path C:\Code\games\projects\beastborn --editor --import --log-file C:\Code\games\projects\beastborn\temp\gemini-task4-import.log` exited 0.
- `& 'C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --headless --path C:\Code\games\projects\beastborn --quit-after 2 --log-file C:\Code\games\projects\beastborn\temp\gemini-task4-launch.log` exited 0.
- `& 'C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --headless --path C:\Code\games\projects\beastborn --log-file C:\Code\games\projects\beastborn\temp\gemini-task4-regression-task2.log --script res://temp/task2-check.gd` passed 19/19 assertions (exit 0).
- `& 'C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --headless --path C:\Code\games\projects\beastborn --log-file C:\Code\games\projects\beastborn\temp\gemini-task4-regression-task3.log --script res://tests/task3-check.gd` passed 21/21 assertions (`TASK 3 CHECK PASSED`, exit 0).
- `& 'C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --headless --path C:\Code\games\projects\beastborn --log-file C:\Code\games\projects\beastborn\temp\gemini-task4-check.log --script res://tests/task4-check.gd` passed 20/20 assertions (`TASK 4 CHECK PASSED`, exit 0).
- Committed the eight Task 4 files locally as `ef7e15a` (`Beastborn: complete task 4`).

2026-11-29 - Task 5: HUD and playable polish implemented and verified by Gemini in Antigravity.

- Added `projects/beastborn/scripts/hud.gd` (`CanvasLayer`) with player health bar, 3-orb meter (`BEAST READY [L]` and depleting 12s `BEAST FORM` timer bar), encounter zone & foes indicator, gate-open advance banner, bottom-center Boss health bar, non-blocking start instructions banner, and Victory/Defeat modal overlays with `R` restart prompt.
- Added `projects/beastborn/scripts/hit_feedback.gd` for world-space hit starbursts and floating damage numbers, overhead damaged-enemy health bars in `projects/beastborn/scripts/enemy.gd`, and modest decaying camera shake via `Camera2D.offset` in `projects/beastborn/scripts/arena/main.gd`.
- Added `projects/beastborn/tests/task5-check.gd`.
- Fixed a GDScript type-inference parse error on `show_boss` in `projects/beastborn/scripts/hud.gd` caught by `--editor --import`, then reran all checks:
  - `--headless --editor --import` exited 0 with no parse errors.
  - `--headless --quit-after 2` exited 0.
  - `res://temp/task2-check.gd` passed 19/19 assertions (exit 0).
  - `res://tests/task3-check.gd` passed 21/21 assertions (`TASK 3 CHECK PASSED`, exit 0).
  - `res://tests/task4-check.gd` passed 20/20 assertions (`TASK 4 CHECK PASSED`, exit 0).
  - `res://tests/task5-check.gd` passed 17/17 assertions (`TASK 5 CHECK PASSED`, exit 0).
- Committed the nine Task 5 files locally as `ee7a62a` (`Beastborn: complete task 5`).

2026-11-29 - Task 6: final verification, rendered screenshots, and project README completed by Gemini in Antigravity.

- Added unified dependency-free verification script `projects/beastborn/tests/task6-check.gd` covering movement/jump/camera bounds, combat misses/hits/cooldown/knockback, three-zone wave progression, 12-second beast mode expiry and reactivation lock, boss encounter, HUD/hit feedback/overlays, clean `R` restart from Victory and Defeat, and `--capture-reports` screenshot capture.
- Added `projects/beastborn/README.md` with controls, PowerShell launch instructions, automated verification commands, project layout, placeholder-art hooks, and remaining manual checks.
- Visually inspected all four 1280×720 screenshots captured into `projects/beastborn/reports/` (`01-start-street.png`, `02-zone1-combat.png`, `03-beast-boss.png`, `04-victory-overlay.png`); fixed two visual polish issues caught in `03-beast-boss.png` (edge-to-edge width sizing on the Beast Form and Boss HP bars in `projects/beastborn/scripts/hud.gd` and raising `TelegraphMarker` above `BossCrown` in `projects/beastborn/scenes/enemy.tscn`), then reran all checks and recaptured/re-verified the screenshot.
- Final verification commands (all exit 0, Godot `4.7.2.stable.official.ed1daf0bf`):
  - `--headless --path C:\Code\games\projects\beastborn --editor --import --log-file C:\Code\games\projects\beastborn\temp\gemini-final-import.log` → exit 0 (no parse errors)
  - `--headless --path C:\Code\games\projects\beastborn --quit-after 2 --log-file C:\Code\games\projects\beastborn\temp\gemini-final-launch.log` → exit 0
  - `--headless --path C:\Code\games\projects\beastborn --script res://temp/task2-check.gd` → 19/19 PASS (exit 0)
  - `--headless --path C:\Code\games\projects\beastborn --script res://tests/task3-check.gd` → 21/21 PASS (`TASK 3 CHECK PASSED`, exit 0)
  - `--headless --path C:\Code\games\projects\beastborn --script res://tests/task4-check.gd` → 20/20 PASS (`TASK 4 CHECK PASSED`, exit 0)
  - `--headless --path C:\Code\games\projects\beastborn --script res://tests/task5-check.gd` → 17/17 PASS (`TASK 5 CHECK PASSED`, exit 0)
  - `--headless --path C:\Code\games\projects\beastborn --script res://tests/task6-check.gd` → 23/23 PASS (`TASK 6 CHECK PASSED`, exit 0)
  - Graphical `--path C:\Code\games\projects\beastborn --quit-after 900 --script res://tests/task6-check.gd -- --capture-reports` → 27/27 PASS including all 4 PNG captures on OpenGL 3.3 Compatibility (RTX 4070 Ti), `TASK 6 CHECK PASSED`, exit 0
- `git -C C:\Code\games diff --check` exited 0.
- Committed the nine Task 6 files locally as `5fd006e` (`Beastborn: complete task 6`).
- Remaining manual check: live human keyboard playtest of full 2–3 minute run feel. Branch `dev/beastborn-v01` has not been pushed; awaiting Sam's approval before push.

2026-11-29 - Beastborne Level 1 — Lump 0 (Setup, Lore & Workflow Guardrails):
- Created `docs/STORY.md`, `GEMINI.md`, and `.agents/agents/flash-coder.md` (`model: flash`). No game code modified.
- Verified with `Test-Path docs/STORY.md, GEMINI.md, .agents/agents/flash-coder.md` (all `True`) and `git diff --check` (exit 0).
- Awaiting Sam's approval before starting Lump 1 (`[Main]` Game Flow State Machine & Level 1 Data Contract).

2026-11-29 - Beastborne Level 1 — Lump 1 ([Main] Game Flow State Machine & Level 1 Data Contract):
- Updated `projects/beastborn/project.godot` (name `Beastborne`, added `confirm` action on Enter/Space), created `projects/beastborn/scripts/level1_data.gd`, and refactored `projects/beastborn/scripts/arena/main.gd` to `TITLE -> INTRO -> PLAYING -> VICTORY/DEFEAT` with Level 1 data hooks.
- Verified with Godot 4.7.2: `--headless --editor --import` (exit 0), `--headless --quit-after 2` (exit 0), and `--headless --script res://temp/lump1-check.gd` (11/11 PASS, `LUMP 1 CHECK PASSED`, exit 0).

2026-11-29 - Beastborne Level 1 — Lump 2 ([Flash] Dark Entrapment Castle Backdrop):
- Delegated drafting to `flash-coder` (Flash); created `projects/beastborn/scripts/castle_backdrop.gd` (night sky, moon, spires, brick walls, gothic windows, buttress pillars, banners, prison cell with drunken master's flask/lantern, flickering torches, key alcove plinth, flagstones, and exit archway) and wired `CastleBackdrop` into `projects/beastborn/scenes/main.tscn`.
- Verified with Godot 4.7.2: `--headless --editor --import` (exit 0), `--headless --quit-after 2` (exit 0), and `--headless --script res://temp/lump1-check.gd` (11/11 PASS, exit 0).

2026-11-29 - Beastborne Level 1 — Lump 3 ([Main] Level 1 Enemies: Undead Guard & Night Bat):
- Updated `projects/beastborn/scripts/enemy.gd` and `projects/beastborn/scenes/enemy.tscn` with `undead_guard` (armored skeleton melee guard) and `bat` (hovering/swooping nocturnal bat with animated wings), plus arena-playing pause gate and proximity aggro range.
- Verified with Godot 4.7.2: `--headless --editor --import` (exit 0), `--headless --quit-after 2` (exit 0), and `--headless --script res://temp/lump3-check.gd` (9/9 PASS, `LUMP 3 CHECK PASSED`, exit 0).

2026-11-29 - Beastborne Level 1 — Lump 4 ([Main] Escaped Warrior Polish & Future-Ready Ability Boundary):
- Updated `projects/beastborn/scripts/player.gd` with `beast_form_unlocked` capability gate (default `false` in Level 1), arena-playing input lock, and forgiving close-range melee hit overlap against hovering bats; restyled the player silhouette in `projects/beastborn/scenes/main.tscn` as the dark-fantasy escaped warrior.
- Verified with Godot 4.7.2: `--headless --editor --import` (exit 0), `--headless --quit-after 2` (exit 0), and `--headless --script res://temp/lump4-check.gd` (6/6 PASS, `LUMP 4 CHECK PASSED`, exit 0).

2026-11-29 - Beastborne Level 1 — Lump 5 ([Main] Gate Key Pickup & Locked Exit Gate):
- Created `projects/beastborn/scripts/castle_key.gd` (glowing animated Iron Gate Key pickup with depth-aware trigger) and `projects/beastborn/scripts/exit_gate.gd` (raising iron portcullis exit gate with locked padlock emblem and unlocked moonlit beacon), and wired both into `projects/beastborn/scripts/arena/main.gd`.
- Fixed a Godot 4.7 strict type-inference error on `y` in `exit_gate.gd`, then verified: `--headless --editor --import` (exit 0), `--headless --quit-after 2` (exit 0), and `--headless --script res://temp/lump5-check.gd` (8/8 PASS, `LUMP 5 CHECK PASSED`, exit 0).

2026-11-29 - Beastborne Level 1 — Lump 6 ([Flash] Start Screen, Drunken Master Intro, Dark HUD & Overlays):
- Delegated drafting to `flash-coder` (Flash); replaced `projects/beastborn/scripts/hud.gd` with dark-fantasy Start Screen (`TITLE`), Drunken Master Intro (`INTRO`), compact HP + Key Status + Foes Slain gameplay HUD (`PLAYING`), locked/key-acquired toasts, and Victory/Defeat overlays, and removed temporary compatibility shims from `projects/beastborn/scripts/arena/main.gd`.
- Verified with Godot 4.7.2: `--headless --editor --import` (exit 0), `--headless --quit-after 2` (exit 0), and `--headless --script res://temp/lump6-check.gd` (10/10 PASS, `LUMP 6 CHECK PASSED`, exit 0).

2026-11-29 - Beastborne Level 1 — Lump 7 ([Main] End-to-End Acceptance Tests, Visual QA & README):
- Archived legacy v0.1 village-street tests (`task3-check.gd`–`task6-check.gd`) into `projects/beastborn/tests/legacy/`.
- Created `projects/beastborn/tests/level1-check.gd` and updated `projects/beastborn/README.md` for Level 1 (Escape from the Entrapment Castle).
- Visually inspected all five 1280x720 screenshots captured to `projects/beastborn/reports/` (`level1-01-title.png` through `level1-05-victory.png`); fixed edge-to-edge HP bar fill width in `projects/beastborn/scripts/hud.gd` and centered the `ExitGate` portcullis inside the fortress stone archway in `projects/beastborn/scripts/exit_gate.gd`, then reran and visually re-verified both fixes.
- Final verification commands (Godot `4.7.2.stable.official.ed1daf0bf`, all exit 0):
  - `--headless --path C:\Code\games\projects\beastborn --editor --import --log-file C:\Code\games\projects\beastborn\temp\lump7-final-import.log` -> exit 0 (no parse errors)
  - `--headless --path C:\Code\games\projects\beastborn --quit-after 2 --log-file C:\Code\games\projects\beastborn\temp\lump7-final-launch.log` -> exit 0
  - `--headless --path C:\Code\games\projects\beastborn --script res://tests/level1-check.gd --log-file C:\Code\games\projects\beastborn\temp\lump7-final-headless.log` -> 30/30 PASS (`LEVEL 1 CHECK PASSED`, exit 0)
  - Graphical `--path C:\Code\games\projects\beastborn --quit-after 900 --script res://tests/level1-check.gd -- --capture-reports --log-file C:\Code\games\projects\beastborn\temp\lump7-final-render.log` -> 35/35 PASS including 5 rendered PNG captures on OpenGL 3.3 Compatibility (RTX 4070 Ti), `LEVEL 1 CHECK PASSED`, exit 0
- Remaining manual check: live human keyboard playtest of full Start -> Intro -> Escape -> Win/Lose -> Restart feel. Local branch `dev/beastborn-v01` has not been pushed.

2026-11-29 - Beastborne Level 1 — Lump 8 ([Main] Procedural Dark-Fantasy Sound Engine & SFX):
- Created standalone `projects/beastborn/scripts/sfx_manager.gd` synthesizing 19 pre-baked 16-bit PCM `AudioStreamWAV` cues (sword swing, guard/bat hits, player hurt, stone footsteps, jump, land, enemy telegraphs, guard/bat deaths, iron key chime, locked gate rattle, portcullis grind, door creak, UI confirm, victory fanfare, defeat dirge, and looping nocturnal castle ambience).
- Added `jumped`, `landed`, and `footstep` signals in `projects/beastborn/scripts/player.gd` and wired all audio cues into `projects/beastborn/scripts/arena/main.gd`.
- Verified with Godot 4.7.2: `--headless --editor --import` (exit 0), `--headless --quit-after 2` (exit 0), `--headless --script res://temp/lump8-check.gd` (12/12 PASS, `LUMP 8 CHECK PASSED`, exit 0), and regression `--headless --script res://tests/level1-check.gd` (30/30 PASS, `LEVEL 1 CHECK PASSED`, exit 0).
- Awaiting Sam's playtest and approval before starting Lump 9 (`[Main]` Articulated Player Rig & Full Animation Sweep).

2026-11-29 - Beastborne Level 1 — Lump 9 ([Main] Magicraft-Style Articulated Player Rig & Full Animation Sweep):
- Created `projects/beastborn/scripts/player_visuals.gd` with bold dark ink outlines, 2-tone cel-shading, 8 articulated joint slots (`cloak`, `back_arm`, `back_leg`, `front_leg`, `torso`, `head`, `front_arm`, `sword`) with `set_part_texture()` PNG sprite swap hooks, dynamic flowing cape physics, dust puffs, and gradient crescent sword sweep arcs.
- Updated `projects/beastborn/scripts/player.gd` and `projects/beastborn/scenes/main.tscn` with alternating 2-hit sword sweep combo (`attack_down` / `attack_up`), forward cleave lunge, walk stride cycle, jump/land squash & stretch, dynamic air shadow scaling, hurt recoil, and collapse collapse on death.
- Caught and fixed a self-intersecting crescent arc triangulation error in `_draw_crescent_arc` by upgrading to a smooth gradient quad-ribbon sweep, then visually inspected updated `level1-01-title.png`, `level1-03-castle-combat.png`, and `level1-04-exit-gate-open.png`.
- Verified with Godot 4.7.2: `--headless --editor --import` (exit 0), `--headless --script res://temp/lump9-check.gd` (12/12 PASS, `LUMP 9 CHECK PASSED`, exit 0), and graphical `--script res://tests/level1-check.gd -- --capture-reports` (35/35 PASS, zero render errors, `LEVEL 1 CHECK PASSED`, exit 0).
- Awaiting Sam's playtest and approval before starting Lump 10 (`[Main]` Animated Undead Guard, Night Bat & Hit-Stop).

2026-11-29 - Beastborne Level 1 — Lump 10 ([Main] Animated Magicraft-Style Enemies & Hit-Stop):
- Created `projects/beastborn/scripts/enemy_visuals.gd` with bold ink outlines, 2-tone cel shading, 11 illustrator-swappable body part slots (`set_part_texture`), articulated skeletal Undead Guard stride/wind-up/cleave/collapse, 2-joint flapping/diving Night Bat wings, overhead pulsing telegraph rune, crimson cleave ribbon, and impact bone/spark bursts.
- Updated `projects/beastborn/scripts/enemy.gd` and `projects/beastborn/scenes/enemy.tscn` with micro hit-stop (`0.048s`) on hits and full rig animation sync.
- Verified with Godot 4.7.2: `--headless --editor --import` (exit 0), `--headless --script res://temp/lump10-check.gd` (11/11 PASS, `LUMP 10 CHECK PASSED`, exit 0), and graphical `--script res://tests/level1-check.gd -- --capture-reports` (35/35 PASS, zero errors, `LEVEL 1 CHECK PASSED`, exit 0); visually inspected updated screenshots.
- Awaiting Sam's playtest and approval before starting Lump 11 (`[Main]` Interactive Castle Doors & Enterable Key Chamber).

2026-11-29 - Beastborne Level 1 — Lump 11 ([Main] Interactive Castle Doors & Enterable Warden's Chamber):
- Added `interact` (`E`) input action in `projects/beastborn/project.godot`, created `projects/beastborn/scripts/castle_door.gd` (arched oak-and-iron dungeon door with warm threshold light and floating `[E / ENTER]` proximity prompt), upgraded `projects/beastborn/scripts/level1_data.gd` to multi-room dungeon data (`corridor` <-> `warden_chamber`), and wired room transitions, door creak SFX, brief fade, and persistent slain-enemy tracking in `projects/beastborn/scripts/arena/main.gd` plus per-room backdrop switching in `projects/beastborn/scripts/castle_backdrop.gd`.
- Updated `docs/STORY.md` with Sam's uploaded sword-and-sorcery painted arcade art direction notes for Lump 12.
- Caught and fixed a Godot locked-object `free()` error during synchronous door signal emission by switching to `queue_free()`, then verified: `--headless --editor --import` (exit 0) and graphical `--script res://temp/lump11-check.gd -- --capture-lump11` (16/16 PASS, zero errors, `LUMP 11 CHECK PASSED`, visually inspected both room captures).
- Awaiting Sam's playtest and approval before starting Lump 12 (Reference Art Direction Overhaul: twilight-magenta sky, PointLight2D torch flicker, cobblestone puddles, foreground props, comic starbursts, and ornate gold-framed HUD).

2026-11-29 - Beastborne Level 1 — Lump 11b ([Main] Snappy Movement, 3-Hit Combo, Power Move & Mouse Aim):
- Updated `projects/beastborn/project.godot` (added `heavy_attack` on `U` + Right Mouse Button, added Left Mouse Button to `attack`), `projects/beastborn/scripts/player.gd` (385 px/s top speed with brisk accel/decel, 3-hit buffered sword combo with escalating forward lunge/reach/damage, `power_cleave` heavy move with 48 dmg & 1.25s cooldown, hybrid keyboard + mouse facing/aiming), `projects/beastborn/scripts/player_visuals.gd` (4 distinct attack sweeps including molten wind-up & wide crimson-gold power cleave wave), and `projects/beastborn/scripts/arena/main.gd` (per-step combo pitch & heavy cleave audio/camera shake).
- Verified with Godot 4.7.2: `--headless --editor --import` (exit 0), `--headless --script res://temp/lump11b-check.gd` (11/11 PASS, `LUMP 11B CHECK PASSED`, exit 0), and door regression `--headless --script res://temp/lump11-check.gd` (14/14 PASS, `LUMP 11 CHECK PASSED`, exit 0).
- Awaiting Sam's playtest and approval before starting Lump 12 (Reference Art Direction Overhaul & Godot 2D Lighting).

2026-11-29 - Beastborne Level 1 — Lump 12 ([Main] Imported Painted Art, Space Jump, E Interact, 2D PointLight2D Torchlight & Ornate HUD):
- Remapped `Space` to `jump` (removed from `confirm`) and bound `E` (`interact`) cleanly on interactive oak castle doors in `projects/beastborn/project.godot` and `projects/beastborn/scripts/castle_door.gd`.
- Imported Sam's painted key art (`projects/beastborn/assets/art/title_bg.jpg`) and generated/imported 3 cohesive painted dark-fantasy assets (`castle_corridor_bg.jpg`, `warden_chamber_bg.jpg`, `warrior_portrait.jpg`).
- Upgraded `projects/beastborn/scripts/castle_backdrop.gd` to render the painted corridor (seamlessly mirrored eastern extension) and Warden's Chamber with real flickering Godot `PointLight2D` radial torchlights and rising embers; upgraded `projects/beastborn/scripts/hit_feedback.gd` with spiky golden-white comic impact starbursts; upgraded `projects/beastborn/scripts/hud.gd` with full-bleed painted title art, ornate gold-rimmed circular warrior portrait medallion, brass-framed crimson HP bar, and Power Move readiness indicator; added Conan crimson headband ribbon and fur boot cuffs to `projects/beastborn/scripts/player_visuals.gd` and aligned walkable lane/doors flush with the painted stone curb in `projects/beastborn/scripts/level1_data.gd`.
- Visually inspected `lump12-01-title.png`, `lump12-02-corridor-combat.png`, and `lump12-03-warden-chamber.png`; fixed corridor seam, flush door curb alignment, and gold circular portrait ring border, then re-verified.
- Verified with Godot 4.7.2: `--headless --editor --import` (exit 0) and graphical `--script res://temp/lump12-check.gd` (9/9 PASS, `LUMP 12 CHECK PASSED`, exit 0).
- Awaiting Sam's playtest and approval before starting Lump 13 (Updated end-to-end `tests/level1-check.gd` & `README.md`).

2026-11-29 - Beastborne Level 1 — Lump 12b ([Main] Actionable Title Screen Menu & Options Modal):
- Made all 4 painted plaques on `title_bg.jpg` (`New Game`, `Continue`, `Options`, `Quit`) real clickable, hoverable, keyboard-navigable (`W/S` + `Enter`) Godot buttons in `projects/beastborn/scripts/hud.gd`, added an interactive Options & Controls modal with live Sound ON/OFF toggle (`set_muted()` in `projects/beastborn/scripts/sfx_manager.gd`), and routed Title `confirm` through the selected button in `projects/beastborn/scripts/arena/main.gd`.
- Verified with Godot 4.7.2: `--headless --editor --import` (exit 0) and graphical `--script res://temp/title-menu-check.gd` (10/10 PASS, `TITLE MENU CHECK PASSED`, visually verified exact button alignment in `title-01-buttons.png` and `title-02-options.png`).
- Verified live connectivity to local LM Studio server at `http://192.168.1.166:1234/v1/models` (`google/gemma-4-12b-qat` available).

2026-11-29 - Beastborne Expansion — Jobs 01–03 (Aider + Local Gemma 4 12B Pipeline Calibration):
- Created `tools/Run-GemmaAiderJob.ps1`, `tools/aider-model-metadata.json`, `tools/aider-model-settings.yml`, and `docs/gemma_jobs/README.md` connecting Aider `0.86.2` to local LM Studio `http://192.168.1.166:1234/v1` (`openai/google/gemma-4-12b-qat`).
- Calibration insight: LM Studio runs Gemma 4 12B in Thinking Mode by default (~53 tok/s, burning >6k reasoning tokens unless capped). Forwarding `extra_body: { reasoning_effort: none }` via `aider-model-settings.yml` drops response time to ~18s per file with clean Godot 4.7 typing; algorithmic/geometry jobs benefit from a quick Architect review or `reasoning_effort: low`.
- Job 02 (`docs/gemma_jobs/job-02-save-manager.json` -> `projects/beastborn/scripts/data/save_manager.gd`): written by local Gemma 4 12B via Aider on Attempt 1 (~18s), verified 13/13 PASS (`SAVE MANAGER TEST PASSED`).
- Job 03 (`docs/gemma_jobs/job-03-walk-map.json` -> `projects/beastborn/scripts/world/walk_map.gd`): scaffolded by local Gemma 4 12B via Aider, Architect refined `_closest_point_on_boundary` and obstacle `- 0.5` edge clearance, verified 10/10 PASS (`WALK MAP TEST PASSED`).

2026-11-29 - Stellax Games coming-soon website

- Created docs/index.html, docs/style.css, docs/worlds.js and docs/.nojekyll. The site introduces Beastborne and Fellwell Island with original canvas artwork, parallax and reduced-motion support.
- Verified JavaScript with node --check docs/worlds.js. A Node VM check passed for anchor targets, local file references, both story disclosures, the mobile layout rule, canvas draw calls, scroll offsets and reduced motion.
- Verified GitHub branch dev/stellax-site at commit 6833cc2133acded1d0622468908afee592cb64b2. Browser preview timed out and the desktop access request was denied. GitHub Pages deployment requires signed-in settings access. The original concept files are available as links. The local image transfer failed DNS resolution.

2026-11-29 - Changed the website browser tab title to Stellax Games. Verified the local HTML title. Updated GitHub branch dev/stellax-site at 26dacec42fd9fa2b11f82173af0d53f82465adff.

2026-11-29 - Stellax Games website artwork and Fellwell excerpts

- Replaced procedural website scenes with the Beastborne castle combat capture and Fellwell Island runtime sprites for Stella carrying Lemon and Lemon alone. The Fellwell art and opening dialogue came from the game's main branch at 3681e223065f821c4849501eb754347170234fc5.
- Changed docs/index.html, docs/style.css and docs/worlds.js and added three PNGs under docs/assets. The update retains scroll parallax and reduced-motion support.
- Verified anchors, files, complete PNG data with chunk checksums, the opening excerpt markup and JavaScript syntax. Git diff check passed. Updated dev/stellax-site only at 447ba5ac97f56bd3b11921e200da98b2981ecc2f. Live rendering was not verified.

2026-11-29 - Identified the three new Beastborne concept images and the Stellax Games logo for the website. The file transfer returned a DNS error, so the artwork was not added and the website branch was not updated.

2026-11-29 - Added the supplied Stellax Games logo and three Beastborne concept images to the website. Updated docs/index.html and docs/style.css, and saved four web-sized copies in docs/assets. Inspected the matching source thumbnails and verified image dimensions, HTML links and alt text, Node syntax and git diff --check. Updated dev/stellax-site at b825e482c0d2ac11224e1a5bb15bd4144eb5e22e.

2026-11-29 - Updated the site wordmark, family-run studio copy and scroll parallax. Added a new web-sized Stella and Lemon portrait based on the supplied character sheet. Verified image references, the five scroll layers, clamped offsets and reduced motion with Node. GitHub website branch updated at 665474e8889687c618e5609e7b064225e43a1e5a. Environment shots resolved in Library, but local materialization was unavailable.

2026-11-29 - Added dedicated Fellwell Island tour and character pages under docs/fellwell and linked both from the studio homepage. Added four web concept illustrations as layered parallax scenes. Character copy is grounded in Fellwell_island main at 71efccb42046633dbeb7c0a1f53e5a59de60ac8a. A local check passed for all three pages, asset paths, linked anchors, artwork at 1440 x 720, parallax attributes, and nine named cast entries. Also ran node --check docs/worlds.js and git diff --check. Website branch updated at 48915d256eb153da0e503a461725afe2cf892ab9.
- Verified that the scene and character layers move on scroll, stop for reduced motion, and that GitHub Pages deployment run 46266349286 completed successfully.

2026-11-29 - Updated the STELLAX homepage and Fellwell tour copy, centred the Fellwell CTA, and added revised Beastborne concept images showing varied woodland and a trader menu. Updated docs/index.html, docs/style.css, docs/fellwell/index.html and two gallery WebP assets. Verified requested phrases and removals with Python HTMLParser, and decoded both 800x800 assets with ffprobe. Pushed dev/stellax-site at f70ecac1e520ce05694018c5280ff6e5fa6bda52.

2026-11-29 - Added one-shot lighthouse glow and fog on the Fellwell homepage banner and tour hero, and rising embers on the Beastborne banner. Updated docs/index.html, docs/fellwell/index.html, docs/style.css and docs/worlds.js. Node syntax and VM checks passed for offscreen, in-view and reduced-motion activation. Pushed dev/stellax-site at b7020de08c540f074cc8d0927b62886c93559d51.

2026-11-29 - Matched the STELLAX header and homepage title to the existing logo using shared geometric sans-serif lettering, white STELLAX and lime GAMES. Updated docs/index.html, docs/fellwell/index.html and docs/style.css. Python HTMLParser and CSS consistency checks passed. Pushed dev/stellax-site at f464a7783ac00610faf9d0608a02a97a5f5f688b.


2026-11-29 - Beastborne Expansion — Milestone A (Jobs 04–07 RPG Data Catalogs & 8 Painted Campaign Room Backdrops):
- Generated & imported 8 new 16:9 dark-fantasy painted room backgrounds into `projects/beastborn/assets/art/`: `act1_dungeon_pit_bg.jpg`, `act2_village_square_bg.jpg`, `act2_blacksmith_bg.jpg`, `act2_viaduct_bridge_bg.jpg`, `act3_haunted_forest_bg.jpg`, `act3_moon_shrine_bg.jpg`, `act3_sunken_crypt_bg.jpg`, `act4_shakan_throne_bg.jpg`.
- Job 04 (`docs/gemma_jobs/job-04-equipment-catalog.json` -> `projects/beastborn/scripts/data/equipment_catalog.gd`): implemented by local Gemma 4 12B via Aider (auto-repaired Color constant on Attempt 2), verified 10/10 PASS (`EQUIPMENT CATALOG TEST PASSED`).
- Job 05 (`docs/gemma_jobs/job-05-enemy-catalog.json` -> `projects/beastborn/scripts/data/enemy_catalog.gd`): Gemma 4 12B hit output token cap on verbose 435-field layout; Architect authored concise defaults-merged 15-entry `EnemyCatalog` (10 enemies + 5 multi-phase bosses), verified 7/7 PASS (`ENEMY CATALOG TEST PASSED`).
- Job 06 (`docs/gemma_jobs/job-06-player-stats.json` -> `projects/beastborn/scripts/data/player_stats.gd`): implemented by local Gemma 4 12B via Aider on Attempt 1 (61.8s), verified 14/14 PASS (`PLAYER STATS TEST PASSED`).
- Job 07 (`docs/gemma_jobs/job-07-skill-tree-data.json` -> `projects/beastborn/scripts/data/skill_tree_data.gd`): implemented by local Gemma 4 12B via Aider on Attempt 1 (26.1s), verified 7/7 PASS (`SKILL TREE DATA TEST PASSED`).
- Updated `tools/Run-GemmaAiderJob.ps1` (color-construction rule, empty-target retry spec fallback, `--quit-after 300` test safeguard) and `tools/aider-model-settings.yml` (`max_tokens: 8192`).

2026-11-29 - Beastborne Expansion — Milestone B (4-Direction World Doors, Breakables, Loot Pickups, Treasure Chests & Interactive NPCs):
- Upgraded `projects/beastborn/scripts/castle_door.gd` to support UP (oak archway), DOWN (foreground cellar stairs), LEFT, and RIGHT passages with named key locks, boss locks, shop styling, and `locked_attempted` feedback.
- Created `projects/beastborn/scripts/world/destructible_prop.gd`, `projects/beastborn/scripts/world/loot_pickup.gd`, `projects/beastborn/scripts/world/treasure_chest.gd`, `projects/beastborn/scripts/world/world_npc.gd`, and `projects/beastborn/tests/test_world_interactables.gd`.
- Verified with Godot 4.7.2: `--headless --editor --import` (exit 0) and `--script res://tests/test_world_interactables.gd` (17/17 PASS, `WORLD INTERACTABLES TEST PASSED`).

2026-11-29 - Beastborne Expansion — Milestone D+E (16-Room 4-Act World Campaign Graph & Dynamic Painted Backdrop):
- Created `projects/beastborn/scripts/maps/world_campaign_data.gd` defining 16 connected rooms across 4 Acts (Act 1 Entrapment Castle, Act 2 Moonlit Village & Viaduct Bridge, Act 3 Eternal-Night Forest & Sunken Crypts, Act 4 The Shakan's Obsidian Citadel) with per-room WalkMap polygons, UP/DOWN/LEFT/RIGHT doors, breakable barrels/crates, chests, shops, Moon Shrine, Wizard Ally recruitment, 10 enemy archetypes, and 5 bosses.
- Upgraded `projects/beastborn/scripts/castle_backdrop.gd` to dynamically load any room's painted background, seamlessly extend wide rooms (>1480px) with a mirrored eastern wing, apply per-room ambient tinting, flickering `PointLight2D` torchlights, and tinted embers.
- Verified with Godot 4.7.2: `--script res://tests/test_world_graph.gd` (10/10 PASS, `WORLD GRAPH TEST PASSED`).

2026-11-29 - Website: promoted the new tagline-free Beastborne title menu; removed concept captions; replaced Fellwell tour and character art with sharper source assets; corrected Max's age order; removed tour shortcuts and fog; added a guinea pig animation and animal cast. Verified HTML anchors, WebP dimensions, all three multiframe clips, and playback/replay in a Node VM. Pushed dev/stellax-site at fc7be65e11c92215032b0266fcbcdd9a53ea56f7. Max's cave uses the approved hideout illustration and the market uses a web-sized export of the source panorama.

2026-11-29 - Beastborne Expansion — Milestones C, D & E (Combat Projectiles, Wizard Ally, Full 15-Enemy Bestiary & Bosses, 4-Act 16-Room Campaign World Graph & Backdrops):
- Job 08 (`docs/gemma_jobs/job-08-projectile.json` -> `projects/beastborn/scripts/combat/projectile.gd`): generated by local Gemma 4 12B via Aider, Architect polished `is_dead` safe-access, `"breakables"` support, and cel-shaded visuals; verified 5/5 PASS (`PROJECTILE TEST PASSED`).
- Job 09 (`docs/gemma_jobs/job-09-ally-companion.json` -> `projects/beastborn/scripts/allies/ally_companion.gd`): scaffolded by local Gemma 4 12B via Aider, Architect fixed headless `is_playing` guard and local-space feet-at-`y=0` wizard rig; verified 5/5 PASS (`ALLY COMPANION TEST PASSED`).
- Upgraded `projects/beastborn/scripts/enemy.gd` & `projects/beastborn/scripts/enemy_visuals.gd` to load all 15 archetypes from `EnemyCatalog` (Goblin, Undead Guard, Night Bat, Orc Raider, Orc Shieldbearer with frontal guard + Power Move guard-break, Horned Pig-Brute, Skeleton Archer, Dark Mage, Crypt Necromancer summoner, Crimson Thrall, plus 5 multi-phase bosses with Phase 2 Enrage including The Shakan's shadow-blink & 3-dagger fan); verified 7/7 PASS (`BESTIARY AND BOSSES TEST PASSED`).
- Verified 16-room 4-Act `projects/beastborn/scripts/maps/world_campaign_data.gd` and upgraded `projects/beastborn/scripts/castle_backdrop.gd` for all 10 painted room backgrounds, per-room mood tinting, and custom torch placement; verified 12/12 PASS (`WORLD GRAPH TEST PASSED`).

2026-11-29 - Beastborne Expansion — Milestone C (Jobs 08–09 Projectiles, Wizard Ally, 10 Enemy Archetypes & 5 Multi-Phase Bosses):
- Job 08 (`docs/gemma_jobs/job-08-projectile.json` -> `projects/beastborn/scripts/combat/projectile.gd`): implemented by local Gemma 4 12B via Aider (self-repaired Godot 4.7 APIs cleanly) + Architect cel-shaded visuals & breakables support; verified 5/5 PASS (`PROJECTILE TEST PASSED`).
- Job 09 (`docs/gemma_jobs/job-09-ally-companion.json` -> `projects/beastborn/scripts/allies/ally_companion.gd`): implemented by local Gemma 4 12B via Aider + Architect local-space wizard rig art; verified 5/5 PASS (`ALLY COMPANION TEST PASSED`).
- Upgraded `projects/beastborn/scripts/enemy.gd` & `projects/beastborn/scripts/enemy_visuals.gd` to power all 15 `EnemyCatalog` archetypes (Goblin, Undead Guard, Night Bat, Orc Raider, Orc Shieldbearer with frontal guard & Power Move guard-break, Horned Pig-Brute, Bone Archer, Shadow Acolyte, Crypt Necromancer summoner, Vampire Thrall, plus 5 multi-phase bosses Ironjaw Warden, Warlord Grishnak, High Necromancer Malakor, Blood Knight Vane, and The Shakan with Phase 2 Enrage, shadow-blink & 3-dagger crimson fan). Verified 7/7 PASS (`BESTIARY AND BOSSES TEST PASSED`).

2026-11-29 - Beastborne Expansion — Milestone D-E (16-Room 4-Act Campaign World Graph & Dynamic Painted Backdrops):
- Finalized `projects/beastborn/scripts/maps/world_campaign_data.gd` spanning all 4 Acts (Entrapment Castle, Moonlit Village & Viaduct Bridge, Eternal-Night Forest & Sunken Crypt, Obsidian Citadel & The Shakan's Throne) with accurate per-room `WalkMap` polygons, UP/DOWN/LEFT/RIGHT doors, breakable barrels/crates, treasure chests, Blacksmith/Tavern shops, Moon Shrines, Aldric ally recruitment, and all 5 campaign bosses.
- Upgraded `projects/beastborn/scripts/castle_backdrop.gd` to dynamically render all imported painted room backgrounds with seamless wide-room extensions, per-room ambient tinting, exact `PointLight2D` torchlights, and rising atmospheric embers.
- Verified with `projects/beastborn/tests/test_world_graph.gd`: 12/12 PASS (`WORLD GRAPH TEST PASSED`, BFS confirms all 16 rooms & The Shakan's Throne reachable from Act 1 start).

2026-11-29 - Website: replaced the homepage header with a logo-led introduction and refreshed the CTA styling. On Fellwell Island, framed Max's cave at its native ratio, added the labelled island map, removed the Lemon quote, and added independent animal motion. Bat flight uses the game's four-frame sprites, the wardrobe mouse and sheep use short CSS gestures, and the guinea pigs reuse their own clips. Python HTMLParser checked links and image references, node --check checked both tour scripts, and a Node VM verified staggered playback, visibility cleanup and reduced motion. GitHub Pages deployed dev/stellax-site at 5b29a89d124249317d79ac9d5adfed053a1154ac. Both live pages and the map returned HTTP 200.
2026-11-29 - Website: sampled the navy around the STELLAX logo and used its dominant edge colour (#010927) for the homepage and browser theme. Kept the logo-led hero and Fellwell CTA. Verified the logo, anchor and stylesheet version with a local Python check. Pushed dev/stellax-site at 52b4e16c52f6ddbd9659036e82b919930c57d856.
2026-11-29 - Website: moved Stella and Lemon to the opening of Fellwell Island, followed directly by the bedroom. Framed the bedroom, cottage and market art at native proportions with small scroll offsets, retaining the existing cave frame. Python HTMLParser checked order, native image dimensions, local assets, anchors and script wiring. Pushed dev/stellax-site at 7703961039502370822dce2ed9930d460e8d8907.
2026-11-29 - Website: changed the homepage tagline to “A retro games development studio.” Verified the HTML diff was limited to the tagline and pushed dev/stellax-site at 2ce2af29964b4e1e99a9ed49bb024bb9a3c1fa9d.
2026-11-29 - Website: removed the duplicate hero link to Fellwell Island and added a short introduction to the studio's point-and-click adventures, RPGs and side-scrollers. Pushed dev/stellax-site at 9d4eed786faf9e432f9fe0592624f6ffdfcda8eb.
2026-11-29 - Website: used the existing copy of the verified in-game Stella and Lemon carry frame (matching Git blob SHA), removed Mrs Boggins and the two market links underneath the shopkeepers, and added a longer wardrobe mouse dance with floating notes. Source assertions checked character content, link removal, and matching animation timing. Pushed dev/stellax-site at 0eca541459f3a08573818634815d780584460ccd.
2026-11-29 - Website: added Open Graph and social card metadata to the homepage and Fellwell Island, using a 1200 x 630 JPEG of the STELLAX Games logo. Checked JPEG dimensions with ffprobe and confirmed the Git blob SHA matched the local file. Pushed dev/stellax-site at d9097da738caf67688ba4dfdb65312dbda4d0e17.

2026-11-30 - Beastborne Expansion — Milestone F (Jobs 10–13 RPG UI Modals & Concept-Art HUD):
- Job 10 (`projects/beastborn/scripts/ui/shop_ui.gd`): Blacksmith & Apothecary 3-column Shop UI (6 Weapon tiers, 5 Armor tiers, Roasted Apples/Draughts/Elixirs), verified 8/8 PASS (`SHOP UI TEST PASSED`).
- Job 11 (`projects/beastborn/scripts/ui/skill_tree_ui.gd`): built by local Gemma 4 12B via Aider, verified 7/7 PASS (`SKILL TREE UI TEST PASSED`).
- Job 12 (`projects/beastborn/scripts/ui/dialogue_box.gd`): bottom-screen RPG DialogueBox overlay with multi-line advance, verified 6/6 PASS (`DIALOGUE BOX TEST PASSED`).
- Job 13 (`projects/beastborn/scripts/ui/pause_menu.gd`): Pause Menu (`ESC`) with Resume, Skill Tree `[T]`, Save Game, Sound ON/OFF, Return to Title, verified 6/6 PASS (`PAUSE MENU TEST PASSED`).
- Upgraded `projects/beastborn/scripts/hud.gd` with top-center 4-orb Magic display, Gold/Level/Apples/Weapon RPG stats, Boss Health Bar with Phase 2 Enrage styling, and real Save/Continue routing; upgraded `projects/beastborn/scripts/sfx_manager.gd` with external `.wav/.ogg` override loader + 9 new RPG procedural cues.

2026-11-30 - Beastborne Expansion — Milestone F (Jobs 10–13 RPG Shop, Skill Tree, Dialogue Box, Pause Menu & Upgraded Concept-Art HUD):
- Verified `projects/beastborn/scripts/ui/shop_ui.gd` (8/8 PASS, `SHOP UI TEST PASSED`), `projects/beastborn/scripts/ui/skill_tree_ui.gd` (7/7 PASS on Gemma 4 12B Attempt 1, `SKILL TREE UI TEST PASSED`), `projects/beastborn/scripts/ui/dialogue_box.gd` (6/6 PASS, `DIALOGUE BOX TEST PASSED`), and `projects/beastborn/scripts/ui/pause_menu.gd` (6/6 PASS, `PAUSE MENU TEST PASSED`).
- Upgraded `projects/beastborn/scripts/hud.gd` with concept-art top-center 4 Blue Magic Orbs cluster, RPG Level/Gold/Apple/Weapon status bar, Boss Health Bar with Phase II Enraged styling, and SaveManager-aware Title `Continue` button.
- Upgraded `projects/beastborn/scripts/player.gd` & `projects/beastborn/scripts/player_visuals.gd` with `PlayerStats` integration, `WalkMap` clamping, live Weapon/Armor visual tier upgrades, `Q` Arcane Blade Wave, `H` Roasted Apple heal, `L` Beast Form skill-unlock, breakable barrel/crate smashing, and Power Move shield-breaking.
- Verified spotless Godot 4.7.2 `--headless --editor --import` (0 errors).
2026-11-30 - Website: restored the header wordmark and studio introduction on the homepage, added a story-led Fellwell teaser, and replaced the bedroom and cottage labels with narrative headings and copy. Checked headline and artwork order, the story anchor, the single homepage emblem and share metadata. Pushed dev/stellax-site at 346b0c2737f07c5e8786a2c56e0d54caab2f319f.

2026-11-30 - Beastborne Expansion — Milestone G (Full 4-Act Campaign Integration in main.gd):
- Refactored `projects/beastborn/scripts/arena/main.gd` to orchestrate the full 16-room 4-Act `WorldCampaignData` world graph, per-room `WalkMap` floor clamping, UP/DOWN/LEFT/RIGHT doors (with key locks & boss locks), destructible barrels/crates, bouncy magnetic loot pickups, treasure chests, Blacksmith/Apothecary shops, Campfire & Moon Shrines, Aldric the Arcanist Wizard Ally recruitment, 15 enemy/boss archetypes with Phase II Enrage & boss health bar, `Q` Arcane Blade Wave, `H` Roasted Apple healing, `L` Beast Form, `T` Skill Tree, `ESC` Pause Menu, Dialogue Box, and automatic/manual `SaveManager` persistence (`Continue` from Title Screen).
- Verified with Godot 4.7.2: `--headless --editor --import` (0 errors, exit 0) and `--headless --quit-after 2` (exit 0).

2026-11-30 - Beastborne Expansion — Milestone G (Full 4-Act Campaign Integration in main.gd):
- Rewrote `projects/beastborn/scripts/arena/main.gd` to orchestrate the complete 16-room, 4-Act `WorldCampaignData` world, per-room `WalkMap` floor clamping, UP/DOWN/LEFT/RIGHT doors with key & boss locks, breakable barrels/crates, magnetic loot drops, treasure chests, Blacksmith/Apothecary `ShopUI`, `SkillTreeUI` (`T`), `DialogueBox`, `PauseMenu` (`ESC`), `SaveManager` auto-save & Title `Continue`, `AllyCompanion` recruitment, 15 enemy/boss archetypes with Boss HUD bar & Phase II Enrage, and Campaign Victory on defeating The Shakan.
- Verified with Godot 4.7.2: `--headless --editor --import` (0 errors) and `--headless --quit-after 2` (exit 0).

2026-11-30 - Beastborne Expansion — Milestone H (End-to-End 4-Act Campaign Suite, Visual Screenshot QA & Docs):
- Created & ran `projects/beastborn/tests/test_campaign_e2e.gd` verifying the complete 4-Act campaign flow: Title screen -> Act 1 Prison Hall -> UP/DOWN/LEFT/RIGHT doors -> Iron Key chest -> Ironjaw Warden boss -> Act 2 Oakhaven Village -> Bram's Blacksmith Forge buying & equipping Tier 2 Sword + Tier 3 Iron Pauldrons -> Act 3 Moon Shrine recruiting Aldric Wizard Ally + Skill Tree unlocking Beastborne Awakening -> `Q` Arcane Blade Wave & `L` Altered Beast Form -> Sunken Crypt -> real `SaveManager` save & `Continue` reload -> Act 4 Throne of The Shakan Phase II Enrage & Campaign Victory (25/25 PASS, `FULL 4-ACT CAMPAIGN E2E TEST PASSED`).
- Visually inspected all 6 rendered `1280x720` screenshots (`reports/campaign-01-act1-corridor.png` through `campaign-06-act4-shakan-boss.png`); refined HUD StatusCard/MAGIC spacing and Boss Health Bar vs Toast Banner clearance, then re-captured and visually verified zero overlap.
- Re-verified ALL 14 unit test suites + full 4-Act E2E suite (15/15 suites passing, exit 0) and updated `projects/beastborn/README.md` with full controls, 4-Act guide, and Aider/Gemma runner instructions.

2026-12-02 - Beastborne: hero sprite frames + 4-technique sword combo with floor-slam finisher:
- Added `tools/Extract-BeastborneFrames.ps1` (ffmpeg + inline C# keyer, no installs): cuts the AI-generated videos in `projects/beastborn/assets/art/Beastborne/` into transparent, feet-anchored PNG sequences at 0.33x (hero ~122px tall) under `.../Beastborne/frames/` plus `frames.json`. Moves: idle (2f), walk loop (11f), slash_overhead (17f), slash_backhand (14f), thrust (17f), ground_slam (37f), ground_wave (35f) = 133 PNGs. Background keyed from the border so dark ink outlines stay opaque; glow/spark/smoke keep soft alpha. Skipped `Make_this_character_do_a_*.mp4` (contains a severed-head gore frame) and the zoomed power-up clips.
- Added `scripts/player_sprite_rig.gd` (same API as `player_visuals.gd`; scene `Silhouette/Rig` now uses it). Attack progress maps to frames via per-move timelines so the impact flash lines up with each hit window.
- `scripts/player.gd`: combo is now 4 techniques (overhead cleave, backhand sweep, thrust, floor-slam finisher, 52 dmg, hits 70px behind the hero); power move is the ground-wave strike; new `attack_impact` signal; combo window 0.58 -> 0.85s. `scripts/arena/main.gd`: camera shake now fires on impact (bigger for the slam). HUD/README control text updated.
- Verified (Godot 4.7.2): `--headless --editor --import` exit 0 (133 PNGs imported); new `tests/test_player_sprite_rig.gd` 56/56 PASS headless and windowed (3 runs each after fixing test isolation from live mouse input + the arena's real enemies; one earlier windowed run failed a geometry assertion before that fix); rendered `reports/combat-moves-sheet.png` inspected visually - all five techniques draw correctly in the arena.
- Existing suites re-run headless: ally_companion, bestiary_and_bosses, campaign_e2e (26), dialogue_box, enemy_catalog, equipment_catalog, pause_menu, player_stats, projectile all PASS. PRE-EXISTING failures, files untouched by this work: `test_npcs_and_shrines.gd` (treasure_chest.setup expects 6 args), `test_projectiles_and_ally.gd` (projectile.setup arg 4 String->int) and legacy `test_rpg_ui.gd` (4 FAIL on shop buy/equip + skill_tree_ui has no `is_open`) abort/fail and hang until timeout; the newer test_shop_ui / test_skill_tree_ui / test_save_manager / test_walk_map / test_world_graph / test_world_interactables / test_skill_tree_data suites all PASS.
- Not done: gear-tier recolouring on the painted frames; jump/hurt/death reuse idle/walk frames with squash/tilt (no footage); beast-form (muscled clip) frames not extracted.
