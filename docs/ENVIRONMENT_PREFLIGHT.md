# Nightgarden — Environment Preflight

Run this before editing the Roblox place or changing project files. Record actual findings in `docs/PROJECT_STATUS.md`, the active session register, and the single root `CLAUDE_WORK_LOG.md`.

## 1. Confirm project folder

- Confirm `pwd`/current working directory is the folder containing the root `CLAUDE.md`.
- List the project files; identify generated folders, binaries, assets, source and documentation.
- Never assume the ZIP/documentation folder is itself the authoritative Roblox game source.

## 2. Check other Claude's work first

Follow `docs/WORK_COORDINATION.md` exactly. Read `CLAUDE_WORK_LOG.md`, `docs/ACTIVE_WORK.md`, inspect Git status/diffs/recent commits/remotes, fetch remote refs where available, and inspect untracked/modified files. Do not overwrite another session's work.

## 3. Git and backup state

- Check whether `.git` exists and identify the actual repository root.
- Record current branch, status, staged/unstaged changes, untracked files, recent commits and remote/upstream.
- Identify whether the working tree is shared with the collaborator or this is a separate clone.
- Do not create a new unrelated repository if the intended shared repo is missing. Do not discard/clean uncommitted changes.
- Create a safe checkpoint only when doing so will not capture another session's incomplete work or secrets.

## 4. Claude Code model and effort

- Verify `/model` resolves to Opus for the main conversation. The project setting uses the `opus` alias; confirm actual runtime/provider resolution.
- Run `/effort auto`, then `/effort status`. Do not set a fixed project-wide effort.
- Check whether `CLAUDE_CODE_EFFORT_LEVEL` is set. This environment variable overrides session and agent effort; do not silently modify shell dotfiles. If a fixed override blocks auto mode, explain how to remove it for this session.
- Verify Sonnet/Haiku project subagent profiles are visible via `/agents` or supported inspection.
- Keep one main user-facing conversation. Do not start Agent Teams or teammate sessions.

## 5. Roblox authoring connection

- Identify the authoritative Roblox place/project and its path/owner.
- Check whether Roblox Studio is open and whether a trusted Studio integration/MCP or existing Rojo workflow is actually configured.
- Verify the relevant tools are available and can perform a harmless read/inspection.
- Do not claim a place is connected, editable, published, or tested unless verified.
- Do not create a replacement place or overwrite the user's current Roblox project.

## 6. Stage and resource boundaries

- The current task is at the top of `docs/PROJECT_STATUS.md`. Build nothing beyond it.
- Finished stages are not rebuilt without a reason the user has accepted.
- Do not install optional 3D tooling before Core Complete is approved.
- Do not generate ForgeGUI assets or spend credits before Core Complete is approved.
- Verify account balances only after the user authorizes the later ForgeGUI phase.

## 7. Hardware constraints

The user's MacBook Air has 8 GB RAM. Prefer native/lightweight workflows, avoid optional heavyweight ML/GPU installations, and run no more than one heavy local process at a time. Do not run concurrent heavy renders/modeling jobs on the machine.

## 8. Report genuine blockers

If Studio/Rojo access, repository linkage, credentials, or permissions are missing, report the exact blocker and the smallest setup step required. Continue only with safe repository/documentation work. Never simulate a successful build or test.
