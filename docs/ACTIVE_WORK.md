# Nightgarden — Active Work Register

This is the single shared register of work currently in progress across Claude sessions. It is not a historical changelog. All completed/changed work belongs in the root `CLAUDE_WORK_LOG.md`.

## Active sessions

| Session label | Started (ISO-8601 with offset) | Status | Branch/worktree | Task scope | Intended files | Last update |
|---|---|---|---|---|---|---|
| S27-ui-redesign (Riccardo, Opus 5.6) | 2026-12-22T12:59:13+0100 | Waiting for the user (OK for the second look, ForgeGUI credits, night features) | main, this working tree | New UI look and layout, new hatch show; second look (D-117): menus, hatch, stores, farm | src/client/Gameplay/**, tools/tests/stage24_ui_client.luau, tools/look_samples, docs/look_v2, docs (DECISIONS, PROJECT_STATUS, FORGEGUI_ASSET_LEDGER, UI_REDESIGN) | 2026-12-22T13:33:30+0100 |

**Important:** This empty package snapshot does not prove that no other Claude is currently working. Every new session must inspect the actual shared repository, Git state, remote, file modifications, and latest `CLAUDE_WORK_LOG.md` entries before editing.

## Rules

- Add/update only your own session row.
- Do not delete another session's active row.
- If another session touches overlapping files, coordinate or use separate worktrees.
- Close your own row only after logging completion/cancellation in `CLAUDE_WORK_LOG.md`.
- When a session is finished, move its row to `docs/archive/ACTIVE_WORK_HISTORY.md`.
