# Nightgarden — Claude Code Instructions (short version)

This file is read on **every message**, so it is kept short to save the user's credits. The full rules, word for word, are in `docs/RULES_FULL.md`. Read the section you need there, never the whole file.

## The game
A farming-and-collection Roblox game where fighting grows out of farming: grow, sell, upgrade, collect pets, steal and defend. **One core loop: Plant → Harvest → Sell → Upgrade** (D-077). Every feature must feed it. Not a farm game with an arena stuck on.

## Where things are
| Need | Read |
|---|---|
| What to do now | `docs/PROJECT_STATUS.md`, **top section only** |
| Build order | `docs/DEVELOPMENT_ROADMAP.md`, table at the top, then only the stage you build |
| How a feature works | `docs/SUCCESS_PLAN.md`, only its section (A1–A10, B1–B10) |
| Fighting | `docs/COMBAT_DESIGN.md` · Pets: `docs/PET_CATALOGUE.md` · Lessons: `docs/TUTORIAL.md` |
| What the user decided | `docs/DECISIONS.md`, newest rows (search for the topic) |
| Stage-done checklist | `docs/best-possible-version.md`, only when finishing a stage |
| Who is working on what | `docs/ACTIVE_WORK.md` and the **last ~40 lines** of `CLAUDE_WORK_LOG.md` |
| Putting code into Studio | skill `.claude/skills/studio-sync` |
| How to save credits (read once per session) | `docs/CREDIT_SAVING.md` |
| Anything else (security, testing, collaboration, ForgeGUI, 3D tools, reports) | `docs/RULES_FULL.md`, the matching section |

**Read only what the task needs.** Use `grep` and line ranges for big files. Do not re-read a file you already have in context.

## Rules that always apply
1. **One stage at a time**, in the roadmap order. The user decides when to start and approves each stage. Current permission: see the top of `PROJECT_STATUS.md`.
2. **Best possible version (D-075):** run `docs/best-possible-version.md` before calling a stage done, and report the score honestly.
3. **Server decides everything valuable** (Coins, items, pets, steals, fights, rewards). Validate every client request (`.claude/rules/roblox-security.md`).
4. **Never invent results.** Report only tests really run (`.claude/rules/testing.md`).
5. **Do not improvise design.** If the docs don't answer it, propose one answer and ask.
6. **Candid advice:** say plainly when you disagree or see a risk, with the reason and a better option.
7. **Not before launch:** Ranked, team fights, Animal Farm, player classes (D-079). **No ForgeGUI credits** before Core Complete.
8. **Inspiration only:** never copy another game's names, art, maps, UI or moves.
9. **Shared repo:** `git pull --ff-only` before work; check `docs/ACTIVE_WORK.md`; log START/COMPLETE in `CLAUDE_WORK_LOG.md` (real timestamp: `date "+%Y-%m-%dT%H:%M:%S%z"`, plus `[Europe/Rome]`); commit and push at the end and confirm it worked. Never force-push, reset or overwrite the other person's work. Details: `docs/RULES_FULL.md` "Shared GitHub sync".
10. After a meaningful change update `PROJECT_STATUS.md` (top), `DECISIONS.md` if something was decided, and the work log. Do not create extra log files.

## Saving credits (user's standing request, 2026-12-18)
Full guide for every Claude on this project: `docs/CREDIT_SAVING.md`.
- **Ask first only when it matters:** if a wrong guess would waste real work or change the design, ask a few short multiple-choice questions before starting. Otherwise take the likely meaning and say so.
- **Then finish the agreed piece in one go.** Don't stop for small confirmations; stage approval still belongs to the user.
- **Short replies.** Plain, simple words (the user is not technical and often uses voice). No long recaps.
- **Send only changes to Studio** (`studio-sync` skill), never whole files when a patch will do. Reuse saved test scripts in `tools/tests/` instead of writing new ones.
- **Subagents** only for separate work that would fill the main chat, or for a fresh review; at most two at once.
- **Keep context small:** compact around 60%. After a break longer than an hour, start a fresh session (the cache has expired, so a long old conversation costs full price again); `PROJECT_STATUS.md` holds everything needed to continue.

## End of a session
Log in `CLAUDE_WORK_LOG.md`, close your row in `docs/ACTIVE_WORK.md`, update the top of `PROJECT_STATUS.md`, push, and tell the user in simple words: what was done, what was tested and how, what is not tested, ForgeGUI credits spent (0), and the one next step.
