param([switch]$Once)

$ErrorActionPreference = 'Stop'
$repository = Split-Path -Parent $PSScriptRoot
$queue = Join-Path $repository 'projects\beastborn\temp\cline-handoff'
$null = New-Item -ItemType Directory -Path $queue -Force
$cline = (Get-Command cline.cmd -CommandType Application).Source
$pending = Join-Path $queue 'pending.txt'
$running = Join-Path $queue 'running.txt'
$result = Join-Path $queue 'result.json'

# Hold the lock for the life of the worker so two processes cannot run Cline together.
$workerLock = [IO.File]::Open(
    (Join-Path $queue 'worker.lock'), 'OpenOrCreate', 'ReadWrite', 'None'
)
try {
    Set-Location -LiteralPath $repository
    if (Test-Path -LiteralPath $running) {
        throw "An interrupted assignment is in $running. Review its changes before retrying."
    }

    Write-Host 'Beastborn Cline worker ready. Press Ctrl+C to stop.'
    do {
        if (-not (Test-Path -LiteralPath $pending)) {
            if ($Once) { break }
            Start-Sleep -Seconds 3
            continue
        }

        $branch = git branch --show-current
        if ($LASTEXITCODE -ne 0 -or $branch -ne 'dev/beastborn-v01') {
            throw 'The worker requires the dev/beastborn-v01 branch.'
        }

        Move-Item -LiteralPath $pending -Destination $running
        $assignment = Get-Content -Raw -LiteralPath $running
        $jobName = [DateTime]::UtcNow.ToString('yyyyMMdd-HHmmss-fff')
        $log = Join-Path $queue "$jobName.log"
        Write-Host "Running assignment. Output: $log"

        # Cline's one-shot mode runs approved backlog work without UI prompts.
        & {
            # Windows PowerShell can surface native stderr as a PowerShell error record.
            $ErrorActionPreference = 'Continue'
            $assignment | & $cline --provider lmstudio --model google/gemma-4-12b-qat --yolo --retries 2 --timeout 240 'Implement the supplied Beastborn assignment, following AGENTS.md.'
        } *> $log
        $clineExit = $LASTEXITCODE
        $report = @{
            exitCode = $clineExit
            log = [IO.Path]::GetFileName($log)
            assignment = "$jobName.txt"
        } | ConvertTo-Json

        Move-Item -LiteralPath $running -Destination (Join-Path $queue "$jobName.txt")
        $temporaryResult = Join-Path $queue 'result.tmp'
        Set-Content -LiteralPath $temporaryResult -Value $report -Encoding UTF8
        Move-Item -LiteralPath $temporaryResult -Destination $result -Force
        Write-Host "Cline finished with exit code $clineExit. Work Mode can review the diff."
        if ($Once) { exit $clineExit }
    } while (-not $Once)
}
finally {
    $workerLock.Dispose()
}
