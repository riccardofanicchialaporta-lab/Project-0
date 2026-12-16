# Start Nightgarden in Claude Code

**You do not need to paste a huge master prompt.** The root `CLAUDE.md` is the project entry point and contains the standing instructions.

## Start

1. Open this project folder (the one containing the root `CLAUDE.md`) in Claude Code and pull the latest version from GitHub.
2. Use **one** main conversation with the `opus` model, and `/effort auto`.
3. Send this message:

   **Read `CLAUDE.md` and follow its startup protocol. Check what the other Claude has done or is doing. Then tell me the next task from the top of `docs/PROJECT_STATUS.md` and what you need from me to start it.**

## What to read, in order

1. `docs/PROJECT_STATUS.md`, top section: where we are and what is next.
2. `docs/DEVELOPMENT_ROADMAP.md`, approved build order table.
3. `docs/GAME_DESIGN.md` sections 1 and 2: what the game is, and its one core loop.
4. `docs/SUCCESS_PLAN.md`: how each feature works.
5. `docs/COMBAT_DESIGN.md`: how fighting works.
   Also `docs/PET_CATALOGUE.md` (all 120 pets) and `docs/TUTORIAL.md` (how the game teaches itself).
6. `docs/DECISIONS.md`, newest entries: what the user decided.
7. `docs/ACTIVE_WORK.md` and the last entries of `CLAUDE_WORK_LOG.md`: who is doing what.
8. The other files named in `CLAUDE.md` section 0.

## The rules that matter most

- Build one stage at a time. Test it, show it, and stop for the user's approval.
- Do not rebuild finished stages. Do not build Ranked, team fights or the Animal Farm before launch.
- Do not improvise. If the files do not answer it, propose one answer and ask.
- Do not touch files another session has marked as active.
- Spend no ForgeGUI credits before Core Complete is approved.

## One conversation, internal workers

You speak only to the main Opus conversation. It may use ordinary Claude Code subagents internally; do not use Agent Teams or separate user-facing teammate chats by default. Subagent requests count toward the same Claude usage limits, so delegation must be selective.

## Adaptive effort and Pro usage

The project uses Opus as the main model, Sonnet for implementation workers, and Haiku for lightweight exploration. `/effort auto` clears a fixed effort override so supported models use their built-in adaptive reasoning and model defaults (currently Medium for Opus 5.5, Sonnet 5.5 and Haiku 5.5). The model adapts reasoning per step; it does not necessarily change the visible effort slider on each task. Check `/effort status`. A fixed `CLAUDE_CODE_EFFORT_LEVEL` environment variable overrides `/effort auto`, so ask before changing the user's shell configuration.

The main user's budget assumption is one $20/month Claude Pro plan. Do not use paid API/usage-credit paths or assume pooled accounts without explicit approval.

## Important limitations

This folder contains the design, the scripts in `src/` and the map generator. The playable game lives in the Roblox place "Project 0". The folder does not itself grant Roblox Studio, Rojo, ForgeGUI, Git remote, or other account access. Claude must verify each real connection and report the exact blocker if missing.
