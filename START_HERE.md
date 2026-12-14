# Start Nightgarden in Claude Code

**You do not need to paste a huge master prompt.** The root `CLAUDE.md` is the project entry point and contains the standing instructions.

## Start

1. Extract the `Nightgarden_Claude_Ready` folder and open that exact folder in Claude Code (the folder containing the root `CLAUDE.md`).
2. Start **one** new main Claude Code conversation. The project default is the `opus` model alias.
3. In the main conversation, run `/model opus` if the active model is not Opus.
4. Run `/effort auto` to clear any saved fixed effort override for this model, then run `/effort status` to verify. Do not set a fixed global effort or `CLAUDE_CODE_EFFORT_LEVEL` override. In auto mode, the model uses adaptive reasoning; the visible effort label may remain `auto` while reasoning depth adapts to task complexity.
5. Send this one message:

   **Read `CLAUDE.md` and follow its startup protocol. Check whether the other Claude has made changes or has active work, inspect the shared repository and environment, then begin only the currently authorized Stage 1 greybox map if the Roblox editing connection is genuinely available. Keep one main conversation, use internal subagents only when useful, record every meaningful change with an exact timestamp in the single `CLAUDE_WORK_LOG.md`, double-check important work, and preserve all existing controls and decisions.**

## What Claude must do first

- Read the canonical GDD, roadmap, map specification, decisions, project status, all rules, subsystem instructions, coordination files, and the latest work-log entries.
- Check the shared work register and Git state/remote so it does not overwrite work by the other Claude.
- Inspect the actual Roblox Studio/Rojo editing connection. Do not claim the map is built if the authoring connection is unavailable.
- Start only Stage 1: the complete greybox map. Do not start gameplay systems or use ForgeGUI credits.
- Test and independently recheck the map, update the one timestamped work log and project status, present the result, and stop for explicit approval.

## One conversation, internal workers

You speak only to the main Opus conversation. It may use ordinary Claude Code subagents internally; do not use Agent Teams or separate user-facing teammate chats by default. Subagent requests count toward the same Claude usage limits, so delegation must be selective.

## Adaptive effort and Pro usage

The project uses Opus as the main model, Sonnet for implementation workers, and Haiku for lightweight exploration. `/effort auto` clears a fixed effort override so supported models use their built-in adaptive reasoning and model defaults (currently Medium for Opus 5.5, Sonnet 5.5 and Haiku 5.5). The model adapts reasoning per step; it does not necessarily change the visible effort slider on each task. Check `/effort status`. A fixed `CLAUDE_CODE_EFFORT_LEVEL` environment variable overrides `/effort auto`, so ask before changing the user's shell configuration.

The main user's budget assumption is one $20/month Claude Pro plan. Do not use paid API/usage-credit paths or assume pooled accounts without explicit approval.

## Important limitations

This folder contains project documentation/configuration, not an already implemented Roblox game. It does not itself grant Roblox Studio, Rojo, ForgeGUI, Git remote, or other account access. Claude must verify each real connection and report the exact blocker if missing.
