# Beastborne — Local Gemma 4 12B Job Queue (Aider Runner)

This directory stores atomic, single-responsibility coding jobs executed by your local RTX GPU via **Aider** (`C:\Users\samjm\.local\bin\aider.exe`) connected to LM Studio (`http://192.168.1.166:1234/v1`, model `openai/google/gemma-4-12b-qat`).

## Running a Job Manually
From `C:\Code\games` in PowerShell:
```powershell
.\tools\Run-GemmaAiderJob.ps1 -JobFile docs\gemma_jobs\job-02-save-manager.json
```

## Job Design Rules for 12B Reliability
- **1 target file** per job (at most 2 closely linked files).
- **Exact contract** (class name, method signatures, signals, edge cases) specified up front.
- **Real Godot 4.7 acceptance test** written before dispatch; `Run-GemmaAiderJob.ps1` runs `--headless --editor --import` + `--script <test_script>` and automatically feeds exact error lines back to Aider for up to 2 self-repairs.
- **No auto-commits** — Antigravity reviews the passing diff, tunes future prompts based on Gemma's performance, and commits verified lumps cleanly.
