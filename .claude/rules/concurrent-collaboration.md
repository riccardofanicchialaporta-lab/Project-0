# Shared repository and other-Claude collaboration

Before starting work, before important file edits, and before committing, inspect:

1. The latest entries in root `CLAUDE_WORK_LOG.md`.
2. `docs/ACTIVE_WORK.md` for unfinished sessions and overlapping files.
3. Git root/branch/status, staged and unstaged diffs, untracked files, last 10 commits with timestamps, remotes/upstream status.
4. Remote-tracking commits/diffs after a non-destructive `git fetch --all --prune` when a remote exists and access is available.
5. Filesystem modifications since the latest recorded checkpoint.

Treat work from another Claude as valuable even if it is uncommitted or not fully documented. Never overwrite it. Never reset, clean, force-push, rebase destructively, or merge without reviewing the actual diffs.

Record your own session label, start time, task scope, branch/worktree, intended files, and latest update in `docs/ACTIVE_WORK.md`, and append a START entry to `CLAUDE_WORK_LOG.md`. Close only your own session entry when complete/cancelled.

Never let two Claude sessions edit the same working tree or overlapping files at once. If concurrent work is necessary, use separate Git worktrees/branches and merge only after review. If the repository/remote is not shared, acknowledge that uncommitted work in another clone cannot be observed.

All chronological work history goes into the one `CLAUDE_WORK_LOG.md`; do not create per-task/per-session logs or extra `CLAUDE.md` files.
