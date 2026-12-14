# Nightgarden — Central Claude Work Log

This is the **one append-only work-history file** for every Claude Code session and collaborator. Do not create a separate `CLAUDE.md`, changelog, or log file for each task, change, file, or session. Existing subsystem `CLAUDE.md` files remain focused instructions, not work logs. Existing `docs/changelog/` files are retained as historical records.

Every meaningful change must be entered here with an exact ISO-8601 timestamp to seconds and UTC offset, plus the local timezone name where available. Obtain the time from the actual machine clock at the time of writing. List every changed/created path, the reason, prior state, actual tests/results, unresolved issues, approval status, Git checkpoint/commit, and rollback instructions. Append only; never erase old entries.

## Entries

### 2026-12-14T16:39:20+01:00 [Europe/Rome] — PACKAGE PREPARATION — documentation/configuration integration

- **Session/source:** Package preparation by ChatGPT at the user's request; not a Claude Code implementation session.
- **Scope:** Updated this documentation package to include one-main-chat operation, Pro-conscious model usage, adaptive reasoning, ordinary internal subagents, cross-Claude coordination, a single timestamped work log, and double-check requirements for important changes.
- **Files created:** `CLAUDE_WORK_LOG.md`, `docs/ACTIVE_WORK.md`, `docs/WORK_COORDINATION.md`, `docs/ENVIRONMENT_PREFLIGHT.md`, `.claude/agents/nightgarden-builder-medium.md`, `.claude/agents/nightgarden-builder-high.md`, `.claude/agents/nightgarden-researcher.md`, `.claude/agents/nightgarden-reviewer-high.md`, `.claude/rules/single-chat-pro-adaptive-effort.md`, `.claude/rules/concurrent-collaboration.md`, `.claude/rules/staged-development-workflow.md`, `.claude/rules/roblox-security.md`, `.claude/rules/testing.md`, `.claude/settings.json`.
- **Files modified:** `CLAUDE.md`, `START_HERE.md`, `README.md`, `docs/TOOLING.md`, `docs/PROJECT_STATUS.md`, `docs/DEVELOPMENT_ROADMAP.md`, `docs/DECISIONS.md`.
- **What changed:** Centralized all new work history into this single file; added timestamp and session protocol; added checking of the other Claude's active work, Git status, remote commits and uncommitted files; added main Opus conversation / internal-only subagent rules; configured project default model alias `opus` without pinning a fixed effort; documented `/effort auto` and adaptive reasoning; added Sonnet/Haiku agent profiles; required independent verification for high-impact changes.
- **Reason:** The user wants to open the project folder in one Claude Code conversation, have one main Opus point of contact, coordinate safely with another Claude working in the shared project, maintain an exact timestamped history in one file, adapt effort to complexity, and double-check important work.
- **Prior state:** The source ZIP contained the Nightgarden GDD, 27-stage roadmap, map spec, decisions, status, ForgeGUI/tooling documentation and several subsystem instructions, but it did not include all rules/docs referenced by the root instructions or a shared session log/coordination protocol.
- **Validation:** Package file references and JSON settings are to be checked after packaging. No Roblox Studio build, map edit, code implementation, remote sync, or runtime Claude Code test was performed during this documentation update.
- **Approval/stage:** Existing Stage 1 greybox map remains the only authorized implementation task. No gameplay system was started. No ForgeGUI assets were generated and no ForgeGUI credits were spent.
- **Git checkpoint:** None created; this was a ZIP documentation package without verified Git metadata.
- **Rollback:** Restore the original ZIP or revert the documentation/configuration changes listed above. Do not roll back independent changes made by another Claude after this package is opened.

### 2026-12-14T16:51:45+01:00 [Europe/Rome] — COMPLETE — shared GitHub sync instructions

- **Session/source:** Claude chat session, at the user's request.
- **Files changed:** `CLAUDE.md` (new section "Shared GitHub sync"), `CLAUDE_WORK_LOG.md` (this entry).
- **What/why:** Both collaborators' Claude sessions should pull before work, then commit and push, so each sees what the other did.
- **Prior state:** `CLAUDE.md` required checking the other Claude's work but did not require pushing.
- **Tests:** Documentation only; diff inspected. The sync routine has not been run from either collaborator's computer.
- **Approval/stage:** Stage 1 status unchanged. ForgeGUI credits spent: 0.
- **Git checkpoint:** the commit containing this entry. **Rollback:** `git revert` that commit.

### 2026-12-14T16:53:17+01:00 [Europe/Rome] — COMPLETE — automatic sync and already-done check

- **Session/source:** Claude chat session, at the user's request.
- **Files changed:** `CLAUDE.md` (sync section, items 5-6), `.claude/settings.json` (SessionStart hook running `git pull --ff-only`), `CLAUDE_WORK_LOG.md`.
- **Prior state:** sync steps existed; no explicit already-done/half-done check and no hook. `settings.json` held only the model alias.
- **Tests:** settings JSON parsed; hook not yet run inside Claude Code on either computer.
- **Approval/stage:** Stage 1 unchanged. ForgeGUI credits spent: 0.
- **Git checkpoint:** the commit containing this entry. **Rollback:** `git revert` that commit.
