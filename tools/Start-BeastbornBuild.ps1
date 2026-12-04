[CmdletBinding()]
param(
    [ValidateRange(1, 6)][int]$StartTask = 1,
    [ValidateRange(1, 6)][int]$EndTask = 6,
    [ValidateSet('Gemma', 'Claude')][string]$ActProvider = 'Gemma',
    [string]$PlannerModel = 'gpt-6.2-astra',
    [string]$LocalModel = 'google/gemma-4-12b-qat',
    [string]$GodotExe = 'C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe'
)

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$project = 'projects/beastborn'
$bootstrap = @("$project/.gitignore", "$project/project.godot", "$project/scenes/main.tscn")
$runName = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
$logDir = Join-Path $repo "$project/temp/cline-handoff/build-$runName"
$progress = Join-Path $repo 'PROGRESS.md'

function Invoke-Logged($Executable, [string[]]$Arguments, $Name, $InputText) {
    $logPath = Join-Path $logDir "$Name.log"
    Write-Host "Running $Name. Output: $logPath"
    $command = "$Executable $($Arguments -join ' ')"
    $output = & {
        $ErrorActionPreference = 'Continue'
        if ($null -eq $InputText) { & $Executable @Arguments } else { $InputText | & $Executable @Arguments }
    } 2>&1
    $exitCode = $LASTEXITCODE
    $output | Out-File -LiteralPath $logPath -Encoding utf8
    @{ ExitCode = $exitCode; Log = $logPath; Command = $command }
}

function Read-Stage {
    $paths = @(git -c core.quotePath=false diff --cached --name-only --no-renames)
    if ($LASTEXITCODE -ne 0) { throw 'Could not inspect staged changes.' }
    $paths
}

function Get-ProjectChanges {
    $tracked = @(git diff --name-only --no-renames HEAD -- $project)
    if ($LASTEXITCODE -ne 0) { throw 'Could not inspect the Beastborn working tree.' }
    $untracked = @(git ls-files --others --exclude-standard -- $project)
    if ($LASTEXITCODE -ne 0) { throw 'Could not inspect untracked Beastborn files.' }
    @($tracked + $untracked) | Sort-Object -Unique
}

function Add-Progress($Message) {
    Add-Content -LiteralPath $progress -Encoding utf8 -Value "`n$(Get-Date -Format yyyy-MM-dd) - Beastborn build, task $taskNumber`n`n$Message"
}

function Read-Handoff($Log, $Begin, $End, $MaxCharacters) {
    $transcript = Get-Content -LiteralPath $Log -Raw
    $handoff = [regex]::Match($transcript, "(?ms)^$Begin\s*\r?\n(.*?)^$End\s*$")
    if ($handoff.Success) {
        $body = $handoff.Groups[1].Value.Trim()
        if ($body.Length -gt 0 -and $body.Length -le $MaxCharacters) { return $body }
    }
    throw "Cline did not provide a handoff between $Begin and $End within $MaxCharacters characters. See $Log."
}

if ($StartTask -gt $EndTask) { throw 'StartTask must be at or before EndTask.' }
if (-not (Test-Path -LiteralPath $GodotExe -PathType Leaf)) { throw "Godot executable not found: $GodotExe" }
$cline = (Get-Command cline.cmd -CommandType Application | Select-Object -First 1).Source
$useClaude = $ActProvider -eq 'Claude'
if ($useClaude) {
    foreach ($billingOverride in @('ANTHROPIC_API_KEY', 'ANTHROPIC_AUTH_TOKEN', 'ANTHROPIC_BASE_URL', 'CLAUDE_CODE_USE_BEDROCK', 'CLAUDE_CODE_USE_VERTEX', 'CLAUDE_CODE_USE_FOUNDRY')) {
        if (Test-Path -LiteralPath "Env:$billingOverride") {
            throw "Use a terminal with Claude subscription sign-in and without the $billingOverride override."
        }
    }
    $claude = (Get-Command claude.cmd -CommandType Application | Select-Object -First 1).Source
    $claudeArguments = @('--print', '--model', 'sonnet', '--restricted', '--strict-mcp-config', '--no-chrome', '--tools', 'Read,Glob,Grep,Edit,Write', '--permission-mode', 'acceptEdits', '--max-turns', '35', '--no-session-persistence')
}
$lock = $null
Push-Location -LiteralPath $repo
try {
    $branch = git branch --show-current
    if ($LASTEXITCODE -ne 0 -or $branch -ne 'dev/beastborn-v01') { throw 'Use dev/beastborn-v01.' }
    $null = New-Item -ItemType Directory -Path $logDir -Force
    $lock = [IO.File]::Open((Join-Path (Split-Path $logDir) 'worker.lock'), 'OpenOrCreate', 'ReadWrite', 'None')
    foreach ($queueName in @('pending.txt', 'running.txt')) {
        if (Test-Path -LiteralPath (Join-Path (Split-Path $logDir) $queueName)) { throw "Resolve the existing worker assignment in $queueName first." }
    }
    $initialStage = @(Read-Stage)
    if (($StartTask -ne 1 -and $initialStage.Count) -or @($initialStage | Where-Object { $_ -cnotin $bootstrap }).Count) {
        throw 'Review the existing staged changes before starting the build.'
    }
    if ($useClaude) {
        $task2Paths = @("$project/scenes/main.tscn", "$project/scripts/player.gd", "$project/scripts/player.gd.uid", "$project/scripts/arena/main.gd", "$project/scripts/arena/main.gd.uid")
        $startPaths = if ($StartTask -eq 1) { $bootstrap } elseif ($StartTask -eq 2) { $task2Paths }
        $unexpected = @(Get-ProjectChanges | Where-Object { $_ -cnotin $startPaths })
        if ($unexpected.Count) { throw "Review existing Beastborn changes before opening this build: $($unexpected -join ', ')" }
        if ($StartTask -le 2 -and $EndTask -ge 2 -and -not (Test-Path -LiteralPath "$project/temp/task2-check.gd")) {
            throw 'The existing Task 2 acceptance script is missing from projects/beastborn/temp.'
        }
    }

    for ($taskNumber = $StartTask; $taskNumber -le $EndTask; $taskNumber++) {
        $results = [System.Collections.Generic.List[string]]::new()
        $head = git rev-parse HEAD
        if ($LASTEXITCODE -ne 0) { throw 'Could not identify HEAD.' }
        $scope = @"
Read AGENTS.md, .clinerules/01-development.md, GAME_DESIGN.md, TASKS.md and the latest PROGRESS.md. Work on approved backlog Task $taskNumber only, on dev/beastborn-v01. For Task 1 the only permitted changes are the bootstrap .gitignore, project.godot and scenes/main.tscn. Tasks 2 to 6 are limited to projects/beastborn; Task 6 may put screenshots in projects/beastborn/reports. Preserve the existing drafts and unrelated changes. Use Windows PowerShell and Godot 4. Do not use external tools or network, change acceptance criteria, install anything, push, change branch, commit, delegate, or modify the root documents. The coordinator handles commits and its own progress entries. Godot console: $GodotExe.
"@
        $actorRole = 'Act stages only the assigned paths and runs the task-specific checks.'
        if ($useClaude) {
            $actorRole = 'Claude edits files only. The coordinator runs Godot and stages the project files.'
            if ($taskNumber -eq 2) {
                $actorRole += ' Review the existing Task 2 implementation and fix only identified defects. The coordinator runs the existing temp/task2-check.gd.'
            } elseif ($taskNumber -ge 3) {
                $actorRole += " Include a SceneTree acceptance script at $project/tests/task$taskNumber-check.gd with real assertions, nonzero exit on failure, and a standalone BEASTBORN_CHECKS_PASS line only on success. Keep all earlier acceptance scenarios intact."
            }
            if ($taskNumber -eq 6) {
                $actorRole += ' In its additional --capture mode, wait for a rendered frame and save res://reports/task6.png, failing the check if saving fails. Normal headless mode skips the capture.'
            }
        }
        $plan = Invoke-Logged $cline @('--provider', 'openai-codex', '--model', $PlannerModel, '--plan', '--timeout', '300', 'Return the scoped Beastborn implementation assignment.') "task-$taskNumber-plan" @"
$scope
Inspect the current repo. Do not edit files or request an Act switch. Output a standalone BEASTBORN_PLAN_BEGIN line, then a concise assignment (at most 1,800 characters), then a standalone BEASTBORN_PLAN_READY line. Include only target paths, implementation steps, and task-specific acceptance checks. Use repo-relative paths. The coordinator runs headless import and launch, so omit those commands. $actorRole
"@
        $results.Add(('- `{0}` exited {1}. Log: `{2}`' -f $plan.Command, $plan.ExitCode, $plan.Log))
        if ($plan.ExitCode -ne 0) {
            throw "Codex did not return a usable plan. Exit $($plan.ExitCode). See $($plan.Log)."
        }
        $assignment = Read-Handoff $plan.Log 'BEASTBORN_PLAN_BEGIN' 'BEASTBORN_PLAN_READY' 2200
        $repair = ''
        for ($attempt = 0; $attempt -le 2; $attempt++) {
            $prefix = "task-$taskNumber-attempt-$attempt"
            $implementationPrompt = @"
Implement Beastborn Task $taskNumber on dev/beastborn-v01. Follow AGENTS.md. The planner has reviewed the repo. Read only the source files needed for this assignment and any relevant sections of TASKS.md or GAME_DESIGN.md. Avoid broad scans, full history, and repeated reads. Make the first targeted edit promptly. Use PowerShell and Godot 4. Keep changes in projects/beastborn and preserve unrelated changes. No commits, delegation, installs, network, pushes, or root document edits.

$assignment
$repair

$actorRole
Report the files you changed and any unverified checks. Godot console: $GodotExe.
"@
            $act = if ($useClaude) {
                Invoke-Logged $claude $claudeArguments "$prefix-act" $implementationPrompt
            } else {
                Invoke-Logged $cline @('--provider', 'lmstudio', '--model', $LocalModel, '--yolo', '--retries', '2', '--timeout', '900', 'Implement the supplied Beastborn assignment.') "$prefix-act" $implementationPrompt
            }
            $branch = git branch --show-current
            $currentHead = git rev-parse HEAD
            if ($LASTEXITCODE -ne 0 -or $branch -ne 'dev/beastborn-v01' -or $currentHead -ne $head) { throw 'The branch or HEAD changed. Inspect the repository before resuming.' }

            $import = Invoke-Logged $GodotExe @('--headless', '--path', $project, '--editor', '--import') "$prefix-import"
            $launch = Invoke-Logged $GodotExe @('--headless', '--path', $project, '--quit-after', '2') "$prefix-launch"
            $checks = @($act, $import, $launch)
            $gameplayFailed = $false
            if ($useClaude) {
                if ($taskNumber -ge 2) {
                    $firstCheck = if ($taskNumber -eq 2 -or (Test-Path -LiteralPath "$project/temp/task2-check.gd")) { 2 } else { 3 }
                    foreach ($checkTask in $firstCheck..$taskNumber) {
                        $checkScript = if ($checkTask -eq 2) { 'temp/task2-check.gd' } else { "tests/task$checkTask-check.gd" }
                        if (-not (Test-Path -LiteralPath "$project/$checkScript")) {
                            $results.Add("- Missing acceptance script: $checkScript")
                            $gameplayFailed = $true
                            continue
                        }
                        $gameplay = Invoke-Logged $GodotExe @('--headless', '--path', $project, '--quit-after', '3600', '--script', "res://$checkScript") "$prefix-gameplay-$checkTask"
                        $checks += $gameplay
                        if ($checkTask -eq 2) {
                            $success = @(Select-String -LiteralPath $gameplay.Log -Pattern '^PASS:').Count -eq 19
                        } else {
                            $success = Select-String -LiteralPath $gameplay.Log -Pattern '^BEASTBORN_CHECKS_PASS\s*$' -Quiet
                        }
                        $gameplayFailed = $gameplayFailed -or -not $success -or (Select-String -LiteralPath $gameplay.Log -Pattern '(?:^|\s)(ERROR|SCRIPT ERROR|Parse Error|FAIL):' -Quiet)
                    }
                }
                if ($taskNumber -eq 6 -and -not $gameplayFailed) {
                    $capturePath = "$project/reports/task6.png"
                    $captureBefore = if (Test-Path -LiteralPath $capturePath) { (Get-Item -LiteralPath $capturePath).LastWriteTimeUtc }
                    $render = Invoke-Logged $GodotExe @('--path', $project, '--quit-after', '3600', '--script', 'res://tests/task6-check.gd', '--', '--capture') "$prefix-render"
                    $checks += $render
                    $captured = (Test-Path -LiteralPath $capturePath -PathType Leaf) -and (Get-Item -LiteralPath $capturePath).LastWriteTimeUtc -ne $captureBefore
                    $results.Add("- Fresh rendered screenshot: $captured. Path: $capturePath")
                    $gameplayFailed = -not $captured -or -not (Select-String -LiteralPath $render.Log -Pattern '^BEASTBORN_CHECKS_PASS\s*$' -Quiet)
                }
                $candidatePaths = @(Get-ProjectChanges)
                $expectedPaths = if ($taskNumber -eq 1) { $bootstrap } elseif ($taskNumber -eq 2) { $task2Paths }
                if ($taskNumber -le 2 -and @($candidatePaths | Where-Object { $_ -cnotin $expectedPaths }).Count) {
                    throw "Task $taskNumber changed files outside its assignment. See $($act.Log)."
                }
                if ($candidatePaths.Count) {
                    git add -- $candidatePaths
                    if ($LASTEXITCODE -ne 0) { throw 'Could not stage Beastborn in this terminal. Use a terminal with Git index write access.' }
                }
            }
            $paths = @(Read-Stage)
            $outside = @($paths | Where-Object { if ($taskNumber -eq 1) { $_ -cnotin $bootstrap } else { $_ -cnotlike "$project/*" } })
            if ($outside.Count) { throw "Unexpected staged paths: $($outside -join ', ')" }
            $indexDiff = git diff --cached --raw --no-abbrev
            if ($LASTEXITCODE -ne 0) { throw 'Could not inspect the staged diff.' }
            $null = git ls-files --error-unmatch -- $bootstrap 2>$null
            $bootstrapTracked = $LASTEXITCODE -eq 0

            foreach ($check in $checks) {
                $results.Add(('- `{0}` exited {1}. Log: `{2}`' -f $check.Command, $check.ExitCode, $check.Log))
            }
            $engineErrors = Select-String -LiteralPath @($import.Log, $launch.Log) -Pattern '(?:^|\s)(ERROR|SCRIPT ERROR|Parse Error):' -Quiet
            $gitCheck = git diff --cached --check 2>&1
            $gitCheckExit = $LASTEXITCODE
            $results.Add(('- `git diff --cached --check` exited {0}. {1}' -f $gitCheckExit, ($gitCheck -join ' ')).TrimEnd())
            $results.Add('- All three bootstrap files tracked: ' + $bootstrapTracked)
            $observed = $results -join "`n"
            $review = Invoke-Logged $cline @('--provider', 'openai-codex', '--model', $PlannerModel, '--plan', '--timeout', '300', 'Review the Beastborn task before advancing.') "$prefix-review" @"
$scope
Review the actual staged changes against the approved task and inspect the verification logs below. Confirm the implementation is complete and acceptance scripts exercise the real scene and fail on a regression. For Task 6 inspect the rendered screenshot or record visual inspection as unverified. Do not edit files. End with a standalone BEASTBORN_REVIEW_PASS line if verified. Otherwise give a standalone BEASTBORN_REPAIR_BEGIN line, the concrete repair or blocker in at most 600 characters, and a standalone BEASTBORN_REVIEW_FAIL line. If LM Studio reported a context error, tell Act which file to start with and which files it can skip reading.
$observed
"@
            $results.Add(('- `{0}` exited {1}. Log: `{2}`' -f $review.Command, $review.ExitCode, $review.Log))
            $passed = $review.ExitCode -eq 0 -and (Select-String -LiteralPath $review.Log -Pattern '^\s*BEASTBORN_REVIEW_PASS\s*$' -Quiet)
            $nativeFailed = $gameplayFailed -or $engineErrors -or $gitCheckExit -ne 0 -or @($checks | Where-Object ExitCode -ne 0).Count
            if ($passed -and -not $nativeFailed -and $bootstrapTracked -and $paths.Count) {
                $reviewedDiff = git diff --cached --raw --no-abbrev
                if ($LASTEXITCODE -ne 0 -or ($indexDiff -join "`n") -cne ($reviewedDiff -join "`n")) { throw 'Staged changes moved during review.' }
                git commit -m "Beastborn: complete task $taskNumber"
                if ($LASTEXITCODE -ne 0) { throw 'Local commit failed. Review the staged changes before resuming.' }
                $commit = git rev-parse --short HEAD
                Add-Progress "Completed and committed as $commit. Files: $($paths -join ', ').`n$($results -join "`n")"
                break
            }
            if ($attempt -eq 2 -or $review.ExitCode -ne 0) {
                throw "Task $taskNumber could not be verified. See $($review.Log) and $logDir."
            }
            if ($passed) {
                $repair = "Repair only the failed coordinator checks. Read the relevant error lines or the last 15 lines from: $($checks.Log -join ', ')."
            } else {
                $repair = Read-Handoff $review.Log 'BEASTBORN_REPAIR_BEGIN' 'BEASTBORN_REVIEW_FAIL' 850
            }
        }
    }
    Write-Host "Completed through Task $EndTask. See PROGRESS.md for checks and commit IDs."
}
catch {
    if ($null -ne $taskNumber) {
        $observed = $results -join "`n"
        Add-Progress "Blocked. $($_.Exception.Message)`n$observed`n- Logs: $logDir"
    }
    throw
}
finally {
    if ($null -ne $lock) { $lock.Dispose() }
    Pop-Location
}
