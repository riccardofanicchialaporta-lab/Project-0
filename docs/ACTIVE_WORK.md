# Nightgarden — Active Work Register

This is the single shared register of work currently in progress across Claude sessions. It is not a historical changelog. All completed/changed work belongs in the root `CLAUDE_WORK_LOG.md`.

## Active sessions

| Session label | Started (ISO-8601 with offset) | Status | Branch/worktree | Task scope | Intended files | Last update |
|---|---|---|---|---|---|---|
| S32-recorded-walk (Riccardo, Opus 5.6) | 2026-12-26T13:20:00+0100 | Complete | main, this working tree | New shop, season, eggs, main screen and plaza stands after the user's recording (D-157) | src/client/Gameplay (menus, HUD), tools/map, tools/art/icons2, docs | 2026-12-26T14:35:00+0100 |
| S31-unique-looks-planting (Riccardo, Opus 5.6) | 2026-12-26T01:53:46+0100 | Complete | main, this working tree | A look of its own for every attack and ultimate; planting closer to Grow a Garden | src/client/Gameplay (Combat, FarmView, HeldSeed), src/shared/Gameplay, src/server/Gameplay/Farming, docs | 2026-12-26T02:40:46+0100 |
| S30-attacks-hatch-shop (Riccardo, Opus 5.6) | 2026-12-25T23:30:03+0100 | Complete | main, this working tree | Pet attacks and ultimates, fight bar pictures, hatching, lucky punch, paid shield, teleport pass | src/client/Gameplay/Combat, HatchScene, src/shared/Gameplay (Config, PetAttacks), src/server/Gameplay (Combat, Stealing, Economy/Shop), tools/art, docs | 2026-12-26T01:48:34+0100 |
| S29-fix-plan (Riccardo, Opus 5.6 and two Opus helpers PETS and MAP) | 2026-12-24T14:17:02+0100 | Complete | main, this working tree | `docs/FIX_PLAN.md` | everything under src, tools/map, docs | 2026-12-25T23:22:00+0100 |
| S28-finish-game (Riccardo, Opus 5.6; takes over S27-ui-redesign) | 2026-12-22T16:48:04+0100 | Complete | main, this working tree | Finished the game after `docs/FINISH_PLAN.md`; what is left needs the user (top of `docs/PROJECT_STATUS.md`) | everything under src/, tools/, docs/ | 2026-12-23T15:52:44+0100 |

**Important:** This empty package snapshot does not prove that no other Claude is currently working. Every new session must inspect the actual shared repository, Git state, remote, file modifications, and latest `CLAUDE_WORK_LOG.md` entries before editing.

## Rules

- Add/update only your own session row.
- Do not delete another session's active row.
- If another session touches overlapping files, coordinate or use separate worktrees.
- Close your own row only after logging completion/cancellation in `CLAUDE_WORK_LOG.md`.
- When a session is finished, move its row to `docs/archive/ACTIVE_WORK_HISTORY.md`.
