# Nightgarden — Claude Code Ready Project Folder

Open this entire `Nightgarden_Claude_Ready` folder as the project/workspace in Claude Code.

The root `CLAUDE.md` is the project entry point. Claude must follow its startup protocol, read the canonical GDD, roadmap, map specification, decision log, project status, rules, and subsystem instructions, then inspect the available Roblox authoring environment.

## Start Claude

1. Extract the folder.
2. Open the extracted `Nightgarden_Claude_Ready` folder in Claude Code (or open a terminal in it and run `claude`).
3. In one main conversation, select `/model opus`, run `/effort auto`, then `/effort status`.
4. Send: `Read CLAUDE.md, check the other Claude's latest work and active tasks, inspect the environment, and begin only the currently authorized stage. Use internal subagents selectively, update the single timestamped CLAUDE_WORK_LOG.md, and double-check important work.`

## Current authorization

Only Stage 1 — the complete greybox map — is authorized for implementation. Claude must not begin gameplay systems or use ForgeGUI credits until the map is built, tested, presented, and explicitly approved.

## Canonical sources

- `CLAUDE.md`: startup and permanent developer instructions.
- `docs/GAME_DESIGN.md`: complete game design.
- `docs/DEVELOPMENT_ROADMAP.md`: mandatory stage-by-stage production plan.
- `docs/MAP_SPEC.md`: exact Stage 1 layout requirements.
- `docs/DECISIONS.md`: approved decisions and superseded proposals.
- `docs/PROJECT_STATUS.md`: verified implementation status.
- `CLAUDE_WORK_LOG.md`: the single append-only, exact-timestamp history for all Claude sessions and collaborators. Existing `docs/changelog/` entries are preserved as historical records; do not create a new log file for every task.

This folder contains project documentation, rules, subagent profiles and configuration, not an already implemented Roblox game. Opening it does not automatically grant Roblox Studio or ForgeGUI account access; Claude must verify those connections.

## Combat integration requirement

Nightgarden uses one shared combat system throughout the connected world. Raid and eligible cargo fights begin and resolve in place; the physical Arena is deliberately entered but reuses the same combat controller and should remain part of the same connected map/experience where practical. See GDD Section 9.0.2, `systems/Combat/CLAUDE.md`, and Roadmap Stages 13/17.

## Collaboration and verification

Before each meaningful task, Claude must inspect `docs/ACTIVE_WORK.md`, the latest `CLAUDE_WORK_LOG.md` entries, Git status/diffs/recent commits/remotes, and remote updates where available. Never overwrite work by the other Claude. High-impact changes require a second verification pass and an independent reviewer when useful.
