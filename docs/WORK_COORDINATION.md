# Nightgarden — Shared Claude Coordination Protocol

This project may be opened by more than one Claude Code session/account (for example, the user and a collaborator). Every session must inspect prior work before modifying anything.

## Before starting any meaningful task

1. Confirm the repository root and current working directory.
2. Read the latest entries in root `CLAUDE_WORK_LOG.md`. Look for sessions with a START but no matching COMPLETE/CANCELLED entry.
3. Read `docs/ACTIVE_WORK.md`. Identify active session labels, scopes, branches, and planned files.
4. Run and inspect (do not skip errors):
   - `git status --short --branch`
   - `git branch --show-current`
   - `git log -10 --date=iso-strict --format='%h %ad %an %s'`
   - `git diff --stat` and `git diff --cached --stat`
   - `git remote -v` and upstream tracking status
   - list untracked files and check files modified since the last work-log/checkpoint entry
5. If a remote exists and network access is available, run `git fetch --all --prune` only to update remote-tracking refs. Inspect new remote commits and diffs. Fetching is not permission to merge, reset, rebase, or discard local changes.
6. Read any new work-log entries or commits from the other Claude before deciding what to do. Treat uncommitted file changes as potentially valuable work even when no log entry exists yet.
7. Register this session in `docs/ACTIVE_WORK.md` and append a timestamped START record to `CLAUDE_WORK_LOG.md` before meaningful writes.

## Safe collaboration rules

- Never allow two Claude sessions to write to the same working tree at the same time.
- Never edit a file currently listed as another session's active file. If scopes overlap, pause and coordinate, or move one task to a separate Git worktree/branch.
- Prefer small, independent work scopes. Each session must list intended files before editing and actual files after editing.
- Never overwrite, delete, reset, rebase over, force-push, or otherwise discard the other Claude's uncommitted changes or commits.
- Before a commit, check Git state and remote updates again. If the remote advanced, inspect and integrate safely; do not use destructive synchronization.
- Before final reporting, inspect the other Claude's newest work-log entries and remote commits once more.
- If there is no Git repository or remote, say what cannot be detected. Local timestamps and this coordination file cannot reveal uncommitted changes in another person's separate clone. Do not pretend otherwise. Ask for the shared repo/working-tree connection if cross-machine coordination is required.

## Session registration

`docs/ACTIVE_WORK.md` is a single shared register, not a per-task file. Each session entry should include: session label, start timestamp, current status, branch/worktree, task scope, intended files, latest checkpoint, and last update timestamp. Close only your own entry when complete or cancelled. Never mark another session complete without evidence.

## Work-log relationship

All durable chronological events are appended to the one root `CLAUDE_WORK_LOG.md`. Do not make a separate log file for each Claude, task, feature, or date. `docs/ACTIVE_WORK.md` only describes currently active work; it is not a second historical log.
