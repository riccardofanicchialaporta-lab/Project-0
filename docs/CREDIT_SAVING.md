# Saving credits — for every Claude on this project

Both collaborators are on limited Claude plans. Follow this on every task, without lowering quality (D-091).

## Before working
- **Ask first only when it matters:** when a wrong guess would waste real work or change the design. Otherwise take the likely meaning and say so.
- **Read only what the task needs.** `docs/PROJECT_STATUS.md` top section, then only the roadmap stage and `SUCCESS_PLAN.md` section you build. Use `grep` and line ranges; never read big files whole. Full rules: `docs/RULES_FULL.md`, one section at a time.
- **Don't re-read** a file already in the conversation.

## While working
- **Batch the work.** Do a whole agreed piece in one go; don't stop for confirmations already given.
- **Studio: send only changes.** Skill `.claude/skills/studio-sync`: `python3 tools/studio_patch.py --lines` makes a patch with only the changed lines; run each part in the Edit datamodel; check with `tools/tests/checksums.luau` against `python3 tools/sync_gameplay_to_studio.py --checksums`. Tiny fixes: `multi_edit`.
- **Reuse saved tests** in `tools/tests/` (`stage9a_server.luau`, `stage9b_server.luau`, …). Add one per new stage instead of rewriting tests each time.
- **Subagents** only for separate work that would fill the main chat, or for a fresh review; at most two at once.
- **Short replies** in plain words. No long recaps.

## Session habits
- **Fresh session after a break of more than an hour.** The cache expires, so a long old conversation is billed in full again. `PROJECT_STATUS.md` holds everything needed to continue.
- **Start a new session when the conversation gets long** (around 60% of context), after logging and pushing.
- **One stage per session is a good size.** Finish it, log it, push it, then start the next one fresh.

## Settings only the user changes
- Turn off connectors this project doesn't use (ElevenLabs, Vercel, Supabase, Canva, Google Drive, Calendar, Metricool, Mobbin, Apify, Higgsfield…).
- The GateGuard hook adds extra steps; the user may turn it off. Claude never does.
