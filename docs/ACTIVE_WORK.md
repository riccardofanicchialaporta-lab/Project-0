# Nightgarden — Active Work Register

This is the single shared register of work currently in progress across Claude sessions. It is not a historical changelog. All completed/changed work belongs in the root `CLAUDE_WORK_LOG.md`.

## Active sessions

| Session label | Started (ISO-8601 with offset) | Status | Branch/worktree | Task scope | Intended files | Last update |
|---|---|---|---|---|---|---|
| S1-main-opus | 2026-12-14T17:21:48+01:00 | COMPLETED — Stage 1 built/tested, awaiting user approval | main (this working tree) | Stage 1 greybox map in Studio place "Project 0" (112854852280222) | tools/stage1_greybox/build_greybox.luau, docs/MAP_SPEC.md, docs/PROJECT_STATUS.md, docs/DECISIONS.md, docs/ACTIVE_WORK.md, CLAUDE_WORK_LOG.md; Studio Workspace.NightgardenMap | 2026-12-14T17:40:35+01:00 |
| S1-fixes-opus | 2026-12-14T17:53:05+01:00 | COMPLETED — v1.3 built/tested, awaiting user approval | main (this working tree) | Generator v1.3: market relocation, labels, merge clarity, server size | tools/stage1_greybox/build_greybox.luau, docs/MAP_SPEC.md, docs/PROJECT_STATUS.md, docs/DECISIONS.md, docs/stage1_views/, docs/ACTIVE_WORK.md, CLAUDE_WORK_LOG.md; Studio Workspace.NightgardenMap | 2026-12-14T17:59:27+01:00 |
| S1-props-opus | 2026-12-14T18:03:42+01:00 | COMPLETED 2026-12-14T18:10:10+01:00 — combat props belt + Ranked separate-server marking; awaiting Stage 1 approval | main (this working tree) | Generator v1.4; Ranked decision docs | tools/stage1_greybox/build_greybox.luau, docs/MAP_SPEC.md, docs/DECISIONS.md, docs/GAME_DESIGN.md, systems/Combat/CLAUDE.md, CLAUDE.md, docs/PROJECT_STATUS.md, docs/stage1_views/, CLAUDE_WORK_LOG.md; Studio Workspace.NightgardenMap | 2026-12-14T18:03:42+01:00 |
| S3-planting-opus | 2026-12-14T18:37:38+01:00 | COMPLETED 2026-12-14T18:44:21+01:00 — Stage 3 implemented/tested; awaiting user approval | main (this working tree) | Stage 3 only; Stage 2 is being built by the other collaborator | src/*/Farming/**, docs/STAGE2_STAGE3_CONTRACT.md, systems/Farming/CLAUDE.md, docs (status/decisions/log); Studio ServerScriptService.Farming, ReplicatedStorage.Shared.Farming, StarterPlayerScripts.Farming, Workspace.NightgardenMap.CropFarmDistrict tiles | 2026-12-14T18:37:38+01:00 |
| STAGE2-friend | — | SUPERSEDED (D-068): Stage 2 taken over by the main session; nothing had been pushed. Pull before any further Stage 2 work. | — | — | — | 2026-12-14T22:06:24+01:00 |
| S2-8-9-map-opus | 2026-12-14T22:06:24+01:00 | COMPLETED 2026-12-14T22:46:27+01:00 — Stage 2, map v2.1 (D-069, D-072), Stages 8–9 built and tested; awaiting user approval | main (this working tree) | Stage 2, map, pets | src/** (all), tools/stage1_greybox/**, docs/MAP_SPEC.md, docs/STAGE2_STAGE3_CONTRACT.md, systems/Pets/CLAUDE.md; Studio: Workspace.NightgardenMap, all Gameplay folders | 2026-12-14T22:46:27+01:00 |
| S9-slots-opus | 2026-12-15T07:53:21+01:00 | COMPLETED 2026-12-15T07:58:57+01:00 — pet slots 4 shared + Robux 5th reserved (D-073), tested 14/14 | main (this working tree) | pet slot rule only | src/shared/Gameplay/Config.luau, src/server/Gameplay/Data/PlayerDataBridge.luau, Pets/Pets.luau, GameplayService.server.luau; docs; Studio Gameplay scripts | 2026-12-15T07:58:57+01:00 |
| S9-quality-opus | 2026-12-15T08:42:20+01:00 | COMPLETED 2026-12-15T09:55:55+01:00 — D-075 bar added; audit fixes installed and playtested (see log) | main (this working tree) | in-scope fixes only, no Stage 10+ | src/** (Gameplay), tools/stage1_greybox/**, docs; Studio Gameplay scripts and map | 2026-12-15T08:42:20+01:00 |
| S47-gameplay-opus | 2026-12-14T19:04:53+01:00 | COMPLETED — Stages 4–7 implemented and tested; awaiting user approval | main (this working tree) | Stages 4–7; Stage 2 still with the other collaborator | src/server/Gameplay/**, src/shared/Gameplay/**, src/client/Gameplay/** (replaces src/*/Farming), docs/STAGE2_STAGE3_CONTRACT.md, tools/sync_*; Studio ServerScriptService.Gameplay, ReplicatedStorage.Shared.Gameplay, StarterPlayerScripts.Gameplay | 2026-12-14T21:45:21+01:00 |
| S10-loop-opus | 2026-12-16T16:33:26+01:00 | COMPLETED 2026-12-16T17:16:32+01:00 — plan and combat design in the docs. No file is reserved. Data access (401) is free for any session to take | main (this working tree) | Core loop wording, market research, Studio data access (401) | docs/GAME_DESIGN.md, CLAUDE.md, .claude/rules/best-possible-version.md, docs/MARKET_RESEARCH.md, docs/DECISIONS.md, docs/PROJECT_STATUS.md, docs/SUCCESS_PLAN.md | 2026-12-16T17:16:32+01:00 |
| S11-combat-opus | 2026-12-16T17:23:22+01:00 | COMPLETED 2026-12-16T17:23:22+01:00 — fighting forms, ultimates, raid duel written. No file is reserved. | main (this working tree) | Combat design docs only | docs/COMBAT_DESIGN.md and linked docs | 2026-12-16T17:23:22+01:00 |
| S12-combat-opus | 2026-12-16T17:31:51+01:00 | COMPLETED 2026-12-16T17:31:51+01:00 — classes, rarity, duel overtime written. No file is reserved. | main (this working tree) | Combat and shop design docs only | docs/COMBAT_DESIGN.md and linked docs | 2026-12-16T17:31:51+01:00 |
| S13-pets-tutorial-opus | 2026-12-16T17:41:01+01:00 | COMPLETED 2026-12-16T17:41:01+01:00 — 120 pets and tutorial designed. No file is reserved. | main (this working tree) | Design docs only | docs/PET_CATALOGUE.md, docs/TUTORIAL.md, tools/pet_catalogue/ and linked docs | 2026-12-16T17:41:01+01:00 |
| S14-pets-opus | 2026-12-18T11:05:26+01:00 | COMPLETED 2026-12-18T11:05:26+01:00 — new pet split and Mythic rarity (D-089). No file is reserved. | main (this working tree) | Design docs only | docs/PET_CATALOGUE.md, tools/pet_catalogue/ and linked docs | 2026-12-18T11:05:26+01:00 |

**Important:** This empty package snapshot does not prove that no other Claude is currently working. Every new session must inspect the actual shared repository, Git state, remote, file modifications, and latest `CLAUDE_WORK_LOG.md` entries before editing.

## Rules

- Add/update only your own session row.
- Do not delete another session's active row.
- If another session touches overlapping files, coordinate or use separate worktrees.
- Close your own row only after logging completion/cancellation in `CLAUDE_WORK_LOG.md`.
