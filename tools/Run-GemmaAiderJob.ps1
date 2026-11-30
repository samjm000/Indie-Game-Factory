[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$JobFile,
    [string]$ApiBase = 'http://192.168.1.166:1234/v1',
    [string]$Model = 'openai/google/gemma-4-12b-qat',
    [int]$MaxRepairs = 2,
    [string]$AiderExe = 'C:\Users\samjm\.local\bin\aider.exe',
    [string]$GodotExe = 'C:\Users\samjm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe'
)

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$projectDir = Join-Path $repo 'projects\beastborn'
$metaFile = Join-Path $PSScriptRoot 'aider-model-metadata.json'
$settingsFile = Join-Path $PSScriptRoot 'aider-model-settings.yml'
$runRoot = Join-Path $projectDir 'temp\aider-runs'
New-Item -ItemType Directory -Force -Path $runRoot | Out-Null

if (-not (Test-Path -LiteralPath $JobFile -PathType Leaf)) {
    $JobFile = Join-Path $repo $JobFile
}
if (-not (Test-Path -LiteralPath $JobFile -PathType Leaf)) {
    throw "Job file not found: $JobFile"
}
if (-not (Test-Path -LiteralPath $AiderExe -PathType Leaf)) {
    throw "Aider executable not found: $AiderExe"
}
if (-not (Test-Path -LiteralPath $GodotExe -PathType Leaf)) {
    throw "Godot executable not found: $GodotExe"
}

$job = Get-Content -LiteralPath $JobFile -Raw -Encoding utf8 | ConvertFrom-Json
$jobId = [string]$job.id
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$jobLogDir = Join-Path $runRoot "$jobId-$stamp"
New-Item -ItemType Directory -Force -Path $jobLogDir | Out-Null

# Ensure all target files exist so Aider edits them cleanly with --edit-format whole
$targetPaths = @()
foreach ($rel in $job.target_files) {
    $abs = Join-Path $repo $rel
    $parent = Split-Path -Parent $abs
    if (-not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Force -Path $parent | Out-Null
    }
    if (-not (Test-Path -LiteralPath $abs)) {
        Set-Content -LiteralPath $abs -Value "" -Encoding utf8
    }
    $targetPaths += $abs
}

$readPaths = @()
if ($null -ne $job.readonly_files) {
    foreach ($rel in $job.readonly_files) {
        $abs = Join-Path $repo $rel
        if (Test-Path -LiteralPath $abs) {
            $readPaths += $abs
        }
    }
}

$env:OPENAI_API_BASE = $ApiBase
$env:OPENAI_API_KEY = 'lm-studio'
$env:PYTHONUTF8 = '1'

function Invoke-GodotVerify([int]$Attempt) {
    $importLog = Join-Path $jobLogDir "attempt-$Attempt-import.log"
    $testLog = Join-Path $jobLogDir "attempt-$Attempt-test.log"

    $impOut = & {
        $ErrorActionPreference = 'Continue'
        & $GodotExe --headless --path $projectDir --editor --import --log-file $importLog 2>&1
    }
    $impExit = $LASTEXITCODE
    $impText = ($impOut | Out-String)
    $impErrors = @($impOut | Where-Object { $_ -match 'SCRIPT ERROR:|ERROR:|Parse Error' })
    if ($impExit -ne 0 -or $impErrors.Count -gt 0) {
        return @{
            Passed = $false
            Stage  = 'import'
            Errors = ($impErrors | Select-Object -First 12) -join "`n"
            Raw    = $impText
        }
    }

    if ([string]::IsNullOrWhiteSpace([string]$job.test_script)) {
        return @{ Passed = $true; Stage = 'import'; Errors = ''; Raw = $impText }
    }

    $testOut = & {
        $ErrorActionPreference = 'Continue'
        & $GodotExe --headless --path $projectDir --quit-after 300 --script $job.test_script --log-file $testLog 2>&1
    }
    $testExit = $LASTEXITCODE
    $testText = ($testOut | Out-String)
    $testErrors = @($testOut | Where-Object { $_ -match 'FAIL:|SCRIPT ERROR:|ERROR:|Parse Error' })
    $passMarker = [string]$job.pass_marker
    $hasMarker = [string]::IsNullOrWhiteSpace($passMarker) -or ($testText -match [regex]::Escape($passMarker))

    if ($testExit -ne 0 -or $testErrors.Count -gt 0 -or -not $hasMarker) {
        $errSummary = if ($testErrors.Count -gt 0) {
            ($testErrors | Select-Object -First 15) -join "`n"
        } else {
            "Test exited $testExit without expected pass marker '$passMarker'."
        }
        return @{
            Passed = $false
            Stage  = 'test'
            Errors = $errSummary
            Raw    = $testText
        }
    }

    return @{ Passed = $true; Stage = 'test'; Errors = ''; Raw = $testText }
}

$sw = [System.Diagnostics.Stopwatch]::StartNew()
$passed = $false
$lastErrors = ''
$attemptsUsed = 0

Push-Location -LiteralPath $repo
try {
    for ($attempt = 0; $attempt -le $MaxRepairs; $attempt++) {
        $attemptsUsed = $attempt + 1
        $promptFile = Join-Path $jobLogDir "attempt-$attempt-prompt.txt"
        $aiderLog = Join-Path $jobLogDir "attempt-$attempt-aider.log"

        if ($attempt -eq 0) {
            $promptText = @"
You are writing clean Godot 4.7 GDScript for the game Beastborne.
Rules:
- Use strict, explicit GDScript 4 types (avoid untyped Variant `:=` inference errors from `.get()` or dictionary/array lookups).
- Always construct colors with `Color(r, g, b, 1.0)` or `Color("rrggbb")` — NEVER use named Color constants like `Color.BLUE_GRAY`.
- For CanvasItem drawing, use `draw_colored_polygon(pts, color)`, `draw_rect`, `draw_circle`, `draw_line`, `draw_polyline`, `sin()`, `cos()` — NEVER `draw_polygon(pts, Color)`, `sinf()`, or `LinearGradient`.
- For checking properties on a Node, use `node.get("is_dead") == true` (NEVER `node.has("is_dead")` or `bool(node.get(...))`).
- Output ONLY valid, complete GDScript edits for the target file(s). No external dependencies.
- Follow the exact class/method/signal contract below.

JOB: $($job.title)
$($job.prompt)
"@
        } else {
            $anyEmpty = $false
            foreach ($tp in $targetPaths) {
                if ((Get-Item -LiteralPath $tp).Length -lt 40) { $anyEmpty = $true }
            }
            $specBlock = if ($anyEmpty) { "`nORIGINAL JOB SPEC (target file was empty — implement it in full, keep code concise):`n$($job.prompt)`n" } else { "" }
            $promptText = @"
Godot 4.7 verification FAILED on attempt $($attempt - 1).
Fix ONLY the reported error(s) in the target file(s) while preserving the full specification.
Remember: in Godot 4.7 GDScript, explicitly annotate types (`var x: float = ...`, `var d: Dictionary = ...`) whenever reading from Dictionary, Array, or `.get()`, and always use `Color(r, g, b, 1.0)` (never named constants like `Color.BLUE_GRAY`).
$specBlock
GODOT ERRORS:
$lastErrors
"@
        }

        Set-Content -LiteralPath $promptFile -Value $promptText -Encoding utf8

        $aiderArgs = @(
            '--model', $Model,
            '--openai-api-base', $ApiBase,
            '--openai-api-key', 'lm-studio',
            '--model-metadata-file', $metaFile,
            '--model-settings-file', $settingsFile,
            '--edit-format', 'whole',
            '--map-tokens', '0',
            '--no-git',
            '--no-gitignore',
            '--no-auto-commits',
            '--no-analytics',
            '--no-pretty',
            '--no-stream',
            '--no-check-update',
            '--no-show-model-warnings',
            '--no-suggest-shell-commands',
            '--no-detect-urls',
            '--timeout', '180',
            '--yes-always',
            '--message-file', $promptFile
        )
        foreach ($r in $readPaths) {
            $aiderArgs += @('--read', $r)
        }
        foreach ($t in $targetPaths) {
            $aiderArgs += @('--file', $t)
        }

        Write-Host "[$jobId] Attempt $attemptsUsed via Aider ($Model @ $ApiBase)..."
        $aiderOut = & {
            $ErrorActionPreference = 'Continue'
            "" | & $AiderExe @aiderArgs 2>&1
        }
        $aiderExit = $LASTEXITCODE
        $aiderOut | Out-File -LiteralPath $aiderLog -Encoding utf8
        $aiderOut | Select-Object -Last 12 | ForEach-Object { Write-Host "  [aider] $_" }
        if ($aiderExit -ne 0) {
            Write-Warning "[$jobId] Aider exited with code $aiderExit (see $aiderLog)"
        }

        Write-Host "[$jobId] Running Godot 4.7 verification..."
        $ver = Invoke-GodotVerify -Attempt $attempt
        if ($ver.Passed) {
            $passed = $true
            Write-Host "[$jobId] PASSED on attempt $attemptsUsed!" -ForegroundColor Green
            break
        } else {
            $lastErrors = $ver.Errors
            Write-Warning "[$jobId] Attempt $attemptsUsed failed at $($ver.Stage):`n$lastErrors"
        }
    }
} finally {
    Pop-Location
}

$sw.Stop()
$report = [ordered]@{
    job_id        = $jobId
    title         = [string]$job.title
    model         = $Model
    api_base      = $ApiBase
    passed        = $passed
    attempts_used = $attemptsUsed
    elapsed_sec   = [math]::Round($sw.Elapsed.TotalSeconds, 2)
    target_files  = $job.target_files
    test_script   = $job.test_script
    last_errors   = $lastErrors
    log_dir       = $jobLogDir
}
$reportPath = Join-Path $jobLogDir 'summary.json'
$report | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $reportPath -Encoding utf8
Write-Output ($report | ConvertTo-Json -Depth 4)

if (-not $passed) {
    exit 1
}
exit 0
