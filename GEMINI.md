# Beastborne — Gemini / Antigravity Workflow Rules

These rules complement `AGENTS.md` and `docs/STORY.md` for all work on **Beastborne**.

## Core Workflow
1. **Plan First:** Inspect the relevant files and agree on a small, ordered plan before editing game code.
2. **One Small Lump at a Time:** Work strictly on a single approved lump (1–3 files per lump). Tag lumps as:
   - `[Main]` — Core architecture, combat, physics, state machine, complex debugging, and end-to-end verification.
   - `[Flash]` — Small, well-scoped edits (HUD/UI, procedural backdrops, level layout data, simple helpers/placeholders), eligible for delegation to `.agents/agents/flash-coder.md`.
3. **Build & Verify After Every Lump:** Run real checks via native Windows PowerShell and Godot 4 CLI (`--headless --editor --import`, `--headless --quit-after 2`, and targeted verification scripts) plus `git diff --check`. Never invent or assume test outcomes.
4. **Log Progress:** Record touched files, exact verification commands, results, and any blockers in `PROGRESS.md`.
5. **Wait for Approval:** After completing and verifying a lump, present a concise summary of what changed and what passed, then **wait for Sam's approval** before starting the next lump.

## Scope & Technical Guardrails
- **Stay Focused on Level 1:** Build the playable **Escape from the Entrapment Castle** vertical slice cleanly without scope creep. Keep architecture clean (data-driven level config, unlocked-ability boundaries, signal-driven interactables) for future allies, branching paths, skill tree/Beast form, and the Shakan — without implementing deferred features early.
- **Stack & Assets:** Godot 4 GDScript (`projects/beastborn/`), `1280×720` Compatibility renderer, native Windows PowerShell. Use original procedural placeholders only; zero copyrighted assets or unapproved dependencies/installs.
- **Git Discipline:** Preserve `README.md` and `ENVIRONMENT.md`. Keep commits small on the active development branch; never force-push, rewrite history, merge, or push without explicit user approval.
- **Test Integrity:** Never alter acceptance tests to hide failures. If blocked after two repair attempts, document the blocker clearly and pause.
