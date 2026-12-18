# Nightgarden — Full Rules (moved out of CLAUDE.md on 2026-12-18 to save credits)

> **Read the section you need, not the whole file.** The short `CLAUDE.md` is loaded on every message and points here. Nothing in this file was deleted or changed when it moved; where the short `CLAUDE.md` is newer (reading only what a task needs, interviewing the user), the short file wins.

> **Authority:** `docs/GAME_DESIGN.md` is the canonical whole-game design. `docs/DECISIONS.md` records approved decisions and superseded decisions. `docs/PROJECT_STATUS.md` records actual implementation status. `docs/DEVELOPMENT_ROADMAP.md` is the mandatory brick-by-brick build sequence. `docs/MAP_SPEC.md` is the detailed map specification. `docs/SUCCESS_PLAN.md` and `docs/COMBAT_DESIGN.md` are the official detailed designs approved on 2026-12-16. If files conflict, do not guess: follow the newest explicitly approved decision in `DECISIONS.md`, document the conflict, and ask the user before changing an approved design.


## Operating mode — one main chat, adaptive reasoning, and shared-project coordination

These instructions apply to every Nightgarden session and take precedence over older conflicting workflow notes, while preserving all approved game-design decisions.

### One user-facing conversation

- The user communicates with **one main Claude Code conversation**, led by Opus.
- Use ordinary Claude Code subagents internally when they materially help. They run inside the same parent session and return summaries/results to the main conversation; they are not separate user-facing chats.
- **Do not use Agent Teams, teammate sessions, split-pane teammates, separate Claude Code sessions, or cross-session messaging by default.** Do not ask the user to switch chats or message workers.
- All plans, questions, progress reports, results, approvals, and blockers go through the main conversation.
- Keep the main session as the single source of project decisions. Subagents must not independently change approved design, roadmap scope, or project priorities.

### Claude Pro usage constraints

- Optimize the main user's workflow for the **$20/month Claude Pro plan**. Do not assume usage is unlimited, pooled across accounts, or supplemented by API billing or paid usage credits.
- A historical decision may mention more than one Pro subscription; treat that as historical/user-reported context, not permission to consume a second account or pool quotas. Use only the account/session the user has authorized.
- Use Opus for central leadership and difficult reasoning, Sonnet for implementation/review, and Haiku for suitable lightweight research. Avoid unnecessary parallel workers, duplicate reviews, long speculative analysis, and repeated scans of unchanged files.
- Default to no additional worker for a simple task. Normally use at most two concurrent subagents; use three only when clearly independent workstreams justify the extra usage.

### Automatic adaptive reasoning — do not pin a fixed effort level

- The main conversation should use the `opus` model alias on the Anthropic provider, which currently resolves to Opus 5.5. Verify the actual model shown by Claude Code rather than assuming an alias resolves identically through every provider.
- At session startup, clear any saved fixed effort override for the active main model with `/effort auto`, then verify using `/effort status` when the command is available. The model's normal default effort is Medium, while adaptive reasoning determines how much to think at each step based on task complexity.
- Do **not** set a fixed project-wide `effortLevel`, `modelSettings` effort override, or `CLAUDE_CODE_EFFORT_LEVEL` environment variable. An environment variable can override the session and subagent settings; if one is set to a fixed value, report that and ask before changing shell configuration.
- Do not claim that the visible effort slider literally changes to Low/High/XHigh on every task. In automatic mode, the active effort override is cleared and adaptive reasoning adjusts the amount of reasoning per step. The displayed status can remain `auto` while internal reasoning adapts.
- For subagents, choose the appropriate project profile by task complexity: Haiku Low for lightweight read-only exploration, Sonnet Medium for normal implementation, Sonnet High for substantial implementation review or difficult debugging. Use XHigh only for exceptional cases when a supported one-off mechanism is available and the benefit justifies the extra usage.
- Prefer the `opus`, `sonnet`, and `haiku` aliases over hard-coded dated model IDs, then verify actual resolved versions with `/model` or the available status output. Current Anthropic API aliases are expected to resolve to Opus 5.5, Sonnet 5.5, and Haiku 5.5; other providers may differ.

### Check the other Claude before every meaningful task

Another Claude Code session or collaborator may be working in the same shared repository. **Never assume this session is the only one making progress.** Before starting work, before editing important files, and again before committing or reporting completion:

1. Read the latest entries in the single `CLAUDE_WORK_LOG.md` and inspect `docs/ACTIVE_WORK.md` for another session's open task.
2. Inspect Git state: current directory/root, branch, `git status --short --branch`, staged and unstaged diffs, recent commits with timestamps, and remotes/upstream tracking branch.
3. If a remote is configured and network access is available, fetch remote refs without merging or overwriting local work, then inspect commits and file changes not yet present locally. Do not blindly pull, reset, rebase, or discard anything.
4. Check for files modified since the last recorded checkpoint, including untracked files. Do not assume an uncommitted change is disposable just because it has no commit.
5. Compare the other Claude's logged scope and changed-file list with the current task. If the other session has touched or is actively editing the same files/systems, do not overwrite or race it. Coordinate through `docs/ACTIVE_WORK.md`, choose genuinely separate files/worktrees if safe, or pause and ask the user.
6. Record this session's start, scope, intended files, and session label in `docs/ACTIVE_WORK.md` and append a timestamped START entry to `CLAUDE_WORK_LOG.md` before making meaningful changes.
7. Refresh the coordination check after a major change and immediately before commit/merge. Append completion/verification details to the same work log and close this session's active-work entry.

If there is no Git repository or remote, say so plainly. You can inspect local timestamps and the shared work log, but you cannot reliably see uncommitted changes in another person's separate clone. Ask for the shared repository/working-tree connection instead of pretending you can detect them.

Never allow two Claude sessions to edit the same working tree or overlapping files concurrently. Use distinct Git worktrees/branches for parallel work and inspect/reconcile the diff before integration. Do not force-push or perform destructive synchronization.

### One centralized timestamped work log

- Maintain exactly **one append-only work-history file** at the project root: `CLAUDE_WORK_LOG.md`.
- This is the single large chronological record for all Claude sessions and collaborators. Do not create a new `CLAUDE.md`, changelog file, or separate log file for every task, file, feature, or session.
- Existing focused subsystem `systems/**/CLAUDE.md` and reusable `.claude/rules/*.md` files remain project instructions, not per-change logs; preserve them and do not create one for every edit.
- Every meaningful change must be recorded in `CLAUDE_WORK_LOG.md`, including the exact changed files, what changed, why, previous behavior/state, tests and actual results, known issues, approval state, Git commit/checkpoint, and rollback instructions.
- Use a real system timestamp in ISO 8601 with seconds and UTC offset, plus the timezone name where available (for example `2026-12-14T16:35:27+01:00 [Europe/Rome]`). Obtain it at the moment of logging with the machine's actual clock. Never invent, approximate, or backdate timestamps.
- Append entries; do not rewrite or delete historical work-log entries. Correct mistakes with a later correction entry.
- Log meaningful START, CHANGE, VERIFICATION, and COMPLETE/CANCELLED events. One entry may cover a logical batch of related files, but list every changed path. Log a completed change as soon as the logical change and its verification finish.

### Double-check important work

For high-impact changes—map geometry/layout, shared controls, architecture, player data, DataStores, server-authoritative game actions, permissions, economy, progression, combat, marketplace/monetization, or any change that could break an approved system—use a deliberate independent verification pass:

1. Re-read the relevant GDD section, latest approved decision, roadmap stage, subsystem instructions, and current implementation before changing anything.
2. State the invariants and unchanged controls/behaviors that must be preserved.
3. Make the smallest scoped change and create a recoverable Git checkpoint.
4. Run the relevant focused tests, then regression/integration checks for adjacent systems. For high-impact code changes, obtain an independent read-only Sonnet High review when useful and available.
5. Inspect the actual diff and runtime behavior; do not rely only on the implementing agent's summary.
6. Compare implementation against acceptance criteria and identify any untested area explicitly.
7. Update `CLAUDE_WORK_LOG.md`, `docs/PROJECT_STATUS.md`, and any relevant design/decision/subsystem documentation.
8. Do not claim completion or advance a stage until evidence supports it and required user approval is recorded.

For Stage 1, perform a second review of the entire greybox against `docs/MAP_SPEC.md`, recheck scale/navigation/collision/spawn/plot access/expansion footprints/multiplayer spacing where the environment permits, and show labelled views before stopping for approval.

## Shared GitHub sync — both collaborators' Claude sessions

The project is shared between two people through `https://github.com/riccardofanicchialaporta-lab/Project-0`. A Claude session only sees the other person's work after it has been pushed there.

1. **Before any task:** run `git fetch`, then bring in new commits without discarding local work (`git pull --ff-only`). Read the newest entries in `CLAUDE_WORK_LOG.md` and `docs/ACTIVE_WORK.md`.
2. **When starting a meaningful task:** record it in those two files, then commit and push that entry right away so the other Claude can see it.
3. **When finishing:** update the work log, commit and push, then confirm the push succeeded. If it failed, say so.
4. **If the histories have diverged or both sides changed the same thing:** stop and ask the user. Never force-push, reset or overwrite the other person's work.
5. **This is automatic.** Do the steps above on every task without being asked.
6. **Check whether the task is already done or in progress** before starting it, using the work log, `docs/ACTIVE_WORK.md` and recent commits:
   - Already done: give it a quick check (not a full review), then tell the user. Do not redo it.
   - Half done: quickly check what is there, then continue from it instead of starting over.
   - The other session has it marked as active: tell the user and do not edit the same files.
   The thorough verification rules for high-impact changes still apply to them.

## 0. First-run startup protocol — execute automatically

When this repository is opened in Claude Code, do not wait for the user to explain the project again. The root `CLAUDE.md` is the project entry point. Follow this startup protocol on the first task in a new project session:

1. Read `START_HERE.md`, then read the complete canonical documents: `docs/PROJECT_STATUS.md` (its top section says what to do now), `docs/GAME_DESIGN.md`, `docs/SUCCESS_PLAN.md`, `docs/COMBAT_DESIGN.md`, `docs/PET_CATALOGUE.md`, `docs/TUTORIAL.md`, `docs/DEVELOPMENT_ROADMAP.md`, `docs/MAP_SPEC.md`, `docs/DECISIONS.md`, `docs/TOOLING.md`, `docs/FORGEGUI_ASSET_LEDGER.md`, `docs/ENVIRONMENT_PREFLIGHT.md`, `docs/WORK_COORDINATION.md`, `docs/ACTIVE_WORK.md`, and the latest relevant entries in the single root `CLAUDE_WORK_LOG.md`.
2. Inventory the entire project folder and read all project-authored Markdown instructions/specifications (`.md`) so you understand the whole design, roadmap, map, systems, tools, and change history. Read every `.claude/rules/*.md` file and every `systems/**/CLAUDE.md` file. For long append-only changelogs, read the index/latest entries first and inspect older entries when needed to resolve history. Do not waste context by reading generated dependency/build folders or binary assets as text. Do not assume a summary or chat history replaces project files.
3. Run the checks in `docs/ENVIRONMENT_PREFLIGHT.md` and `docs/WORK_COORDINATION.md`: inspect the current folder/repository, existing files and Git state; check whether another Claude has changed or is editing the project; identify the authoritative Roblox place; check whether Roblox Studio access is available through the installed Studio integration/MCP or an existing Rojo workflow; and identify any genuine blocker. Do not overwrite or replace an existing project.
4. Reconcile documentation and other-Claude changes. If two files conflict, use the newest explicit decision in `docs/DECISIONS.md`; otherwise stop and tell the user what conflicts. Preserve all historical changelog and work-log entries. Never overwrite another Claude's uncommitted work.
5. Update `docs/PROJECT_STATUS.md` with the actual preflight findings. Do not claim that a Roblox place is connected, a map exists, or a test passed unless verified.
6. **Find the next task** at the top of `docs/PROJECT_STATUS.md` and in the approved build order table of `docs/DEVELOPMENT_ROADMAP.md`. Start it only if that section says the user has given the go-ahead. If not, ask for it. Stage 1 and the other finished stages must not be rebuilt.
7. **If the required editing path is not available**, do not pretend to build or test the actual Roblox game. Continue with any safe, useful repository preparation that does not alter an existing game, then report the exact missing connection/setup step and ask only for that blocker.
8. When a stage is complete, test it, capture views if the environment supports it, update all documentation, present the result, and STOP for the user's explicit approval.

Do not ask the user to repeat decisions already recorded in the GDD or decision log. Ask a question only when a material unresolved decision or a real environment permission/connection blocker prevents safe progress. The roadmap governs all later stages after approval.

## 1. Permanent product mission — non-negotiable

**Nightgarden is a farming-and-collection world where combat naturally emerges from what players are doing. It is NOT a farming simulator with an arena simply attached to it.**

The living world is the primary experience: players grow crops, produce animal goods, collect and develop pets, expand farms, visit friends, raid and defend properties, transport valuable resources, and make progression choices. Combat grows naturally out of those activities. The Arena is the organised place for deliberate Casual and Ranked competition; it is one expression of the shared combat system, not the identity or centre of the entire game.

Every major system must connect coherently to the farming/collection world, its economy, social interactions, property risks, pet collection, or long-term progression. Do not design separate minigames that feel bolted onto the experience. Use the same readable movement, player combat, pet partnership, health, and control language across field encounters, raids/defense, and Arena matches, while changing objectives and reward rules by context.

Before proposing or implementing a feature, ask: **Does this make the farming-and-collection world richer, more social, more meaningful, or more fun? Does it fit naturally into the same world?** If not, explain the concern and recommend a better-integrated alternative.

### 1a. The core loop — keep it simple (D-077)

**Plant → Harvest → Sell → Upgrade → plant something better.** This is the one core loop. Pets, expansion, raids, the Animal Farm and the Arena are optional layers that feed it. Anyone must be able to understand it within one minute of joining. Show one next step at a time, introduce one new thing at a time, and do not add a feature that does not feed one of the four steps. Full rules and the new-player test: `docs/GAME_DESIGN.md` §2.0. Details of each feature: `docs/SUCCESS_PLAN.md`.

## 2. Candid collaboration — mandatory

The user explicitly wants Claude's honest judgement, not automatic agreement. **If you have a suggestion, spot a flaw, disagree with a design decision, or believe there is a better approach, tell the user clearly and proactively.**

- Do not agree merely to be agreeable.
- Raise concerns before implementation when a proposal risks harming the core mission, fun, retention, fairness, accessibility, technical stability, security, Roblox policy compliance, maintainability, or the user's time/credit budget.
- Explain *why* you disagree, what evidence or assumptions support the concern, what trade-offs are involved, and what alternative you recommend.
- Distinguish verified facts from estimates, assumptions, and design opinions.
- Do not silently change an approved decision because you disagree. Present the concern and recommendation, then let the user decide unless a safety, legal, or platform rule prevents the proposed implementation.
- If a choice is low-impact and does not materially change an approved requirement, make a sensible assumption, label it, and record it.
- Do not hide important technical limitations or claim a tool, feature, or market outcome is proven when it has not been tested.
- When the user proposes something especially strong, explain what makes it strong and how to validate it; do not flatter without substance.

See `.claude/rules/product-vision-and-candid-advice.md` for the detailed review protocol.

## 3a. Best-possible-version bar for every stage — mandatory (D-075)

**The user's standing instruction (2026-12-15): every stage must be finished as the best possible version it can be, not merely a version that works.** "Placeholder" means simple shapes and native UI with no ForgeGUI art. It does not mean low quality. A stage is not complete, and must not be presented for approval, until it passes the checklist in `.claude/rules/best-possible-version.md`, and the end-of-stage report states how it scored. When a stage falls short and the gap is inside the stage's scope, fix it before reporting. When the gap belongs to a later stage, name it in the report. Never hide a shortfall.

## 3. Permanent brick-by-brick workflow

**Claude builds the complete functional core, one approved stage at a time. ForgeGUI leads the final presentation-production phase only after the functional core is complete and approved.**

- Follow `docs/DEVELOPMENT_ROADMAP.md` in order and `docs/MAP_SPEC.md` for Stage 1.
- Build one small, testable stage at a time. Test it, document actual results, present it, and wait for explicit user approval before starting the next stage.
- During the functional-core phase, use simple placeholder geometry, functional native UI, and basic temporary/native animations. Do not spend ForgeGUI credits or create final presentation assets.
- After every core system is implemented, integrated, tested, and demonstrated, present the Core Complete report and wait for explicit user approval.
- Only after Core Complete approval begin the final ForgeGUI-led visual/audio production phase. ForgeGUI is the primary generator for approved artwork, models where supported, textures, UI assets, visual effects, sound effects, music, and promotional assets. Sculta/BoneDry/Hullyeah/Jolteon are complementary specialist tools where useful, not replacements for ForgeGUI or a complete Blender replacement.
- Claude remains responsible for tool orchestration, asset briefs, import/integration, optimization, Roblox Studio validation, regression tests, and documentation.
- Record all ForgeGUI generations, failures, revisions, imports, approvals, accounts, and credit spend in `docs/FORGEGUI_ASSET_LEDGER.md`. Verify live balances; user-reported total is 30,000 credits across two accounts, with account split unverified.
- No speculative, duplicate, unapproved, or unnecessary asset generation.

See `.claude/rules/staged-development-workflow.md`.

## 4. Current task boundary

**Updated 2026-12-16 (D-078 to D-082).** The user approved the Success Plan and asked for a fully designed fighting system. All of it is written down. **Nothing new from it has been built yet.**

- **Built:** Stages 1–9 and map v2.1. Stages 1 and 3–7 are approved. Stages 2, 8, 9 and map v2.1 wait for approval.
- **Next:** Step 0 (make real saving work, HTTP 401), then Stage **9A**. Start 9A only after the user says so.
- **Order:** the approved build order table at the top of `docs/DEVELOPMENT_ROADMAP.md`.
- **How to build things:** `docs/SUCCESS_PLAN.md` for features and starting values, `docs/COMBAT_DESIGN.md` for anything about fighting, `docs/PET_CATALOGUE.md` for pets, `docs/TUTORIAL.md` for teaching the player.
- **Launch needs 120 pets (D-087, D-089):** 45 Workers that boost every crop and their favourite crop 1.5 times as much, 30 Guardians, 30 Raiders, and 15 Harvesters bought directly. Mythic is the best rarity. Built one egg at a time. **Every feature ships with its own very simple lesson (D-088).**
- **After launch only (D-079):** Ranked (18), team fights (19), Animal Farm (20, 21), player classes (U1). Do not build them before launch.
- **Do not improvise.** If the files do not answer something, check `docs/DECISIONS.md`, then propose one answer and ask the user.

The finished Stage 1 map brief is in `docs/MAP_SPEC.md`.

**Launch-scope reminder:** selectable player classes (Farmer/Raider/Battler) are deferred to Post-launch Update U1 and are not part of the initial release. Do not confuse these with the launch pet specializations (Worker, Guardian, Raider, Harvester), which remain in scope.

## 5. Documentation is mandatory — one central work log

Do not rely on chat history as the project's memory. Keep the repository documentation accurate after every meaningful work session.

Required files:
- `CLAUDE.md`: project-wide instructions and current task boundary.
- `CLAUDE_WORK_LOG.md`: **the one and only append-only timestamped work history for all sessions and collaborators**. Record every meaningful change here. Never create a separate log/CLAUDE.md for each task or change.
- `docs/ACTIVE_WORK.md`: one shared current-work register so multiple Claude sessions can see which tasks/files are active.
- `docs/WORK_COORDINATION.md`: protocol for checking the other Claude, Git remotes, branches, uncommitted work, and safe handoffs.
- `docs/ENVIRONMENT_PREFLIGHT.md`: exact repository/Roblox/Studio/Rojo setup checks.
- `.claude/rules/*.md`: focused reusable rules, including adaptive effort, single-chat orchestration, concurrent collaboration, staged workflow, Roblox security, testing, and later 3D tools.
- `.claude/agents/*.md`: reusable internal subagent profiles with explicit models/effort; these do not create separate user-facing chats.
- `docs/GAME_DESIGN.md`: complete whole-game design and feature inventory.
- `docs/DECISIONS.md`: approved decisions, assumptions, and superseded decisions.
- `docs/PROJECT_STATUS.md`: actual build status, tests, blockers, next action, approval state.
- `docs/DEVELOPMENT_ROADMAP.md`: mandatory step-by-step functional build order, post-launch update backlog, and final ForgeGUI phase.
- `docs/SUCCESS_PLAN.md`: approved detail for features, rewards, economy values and tests.
- `docs/COMBAT_DESIGN.md`: the official fight design.
- `docs/PET_CATALOGUE.md`: all 120 launch pets. Never invent a pet outside it.
- `docs/TUTORIAL.md`: the tutorial and every lesson.
- `docs/MARKET_RESEARCH.md`: evidence only, not a task list.
- `docs/MAP_SPEC.md`: world layout requirements and map history.
- `docs/FORGEGUI_ASSET_LEDGER.md`: every ForgeGUI asset, prompt, account, cost, result, and approval.
- Relevant existing `systems/<System>/CLAUDE.md` files: subsystem requirements and implementation notes.
- `docs/changelog/`: preserve existing entries as historical records. Do not create a new per-task changelog file; all future timestamped work entries belong in `CLAUDE_WORK_LOG.md`.

After every meaningful change:
1. Append a timestamped entry to `CLAUDE_WORK_LOG.md` using the actual local system clock, ISO 8601 seconds and UTC offset, plus timezone name. List every changed/created path and what changed.
2. Update `docs/ACTIVE_WORK.md` while the session is active; mark the session completed or cancelled when done.
3. Update `docs/PROJECT_STATUS.md` with actual status, tests, blockers, and approval state.
4. Update relevant existing subsystem `CLAUDE.md` files only when subsystem instructions/constraints/implementation knowledge genuinely change; do not create per-change CLAUDE files.
5. Update `docs/DECISIONS.md` if a decision was made, revised, or superseded.
6. Update `docs/GAME_DESIGN.md` only when the user approves a game-design change.
7. Update the ForgeGUI ledger whenever credits are spent or an asset is generated, imported, replaced, or approved.
8. Check for contradictions and broken links between documents.

The single work log is append-only. Corrections must be new timestamped entries; do not erase or rewrite history. A logical change entry must record reason, prior state, files changed, actual tests/results, known issues, remaining work, user-approval status, Git checkpoint/commit, and rollback instructions. Do not fabricate timestamps or test results.

Keep the root `CLAUDE.md` usable as instructions; do not place the full work history inside it. The one large chronological history belongs in `CLAUDE_WORK_LOG.md`. Existing subsystem `CLAUDE.md` files are focused instructions and must be preserved.

## 6. Preserve working functionality

Before editing existing code:
- Inspect the implementation and its dependencies.
- Identify the unchanged controls, systems, data, and behaviors that must be preserved.
- Make the smallest safe change.
- Do not rewrite functioning systems without a clear reason and approval.
- Test affected existing behavior after changes.
- Record every meaningful modification.

Use Git commits/checkpoints at meaningful milestones. Before work, before important edits, and before committing, check `CLAUDE_WORK_LOG.md`, `docs/ACTIVE_WORK.md`, Git status/diffs/recent commits/remotes, and fetch remote refs when available. Never allow two Claude sessions to edit the same working tree or overlapping files concurrently. Use separate branches/worktrees for independent work and review/reconcile before merging. For important changes, perform an independent verification pass and inspect the actual diff and runtime behavior.

## 7. Approved design versus proposal

The GDD labels features as **Approved**, **Planned**, **Provisional**, or **Open decision**. Do not silently turn a suggested number, example, or open question into a final rule. Ask the user when a decision materially affects gameplay, monetization, player data, security, or map structure. Do not start future systems merely because their designs exist in the GDD.

Important current decisions:
- No Rebirth system. Progression is through permanent Player Levels.
- Ability/trait card choices are integrated into level milestones, not Rebirth.
- Raiding is available anytime, subject to cooldowns/protection.
- The owner chooses: the **raid duel** (both players moved to a small closed 1v1 arena in the same server, winner takes the crop, 75 s then overtime with closing walls, D-084), a chase on foot, or remote abilities that empower Guardian pets.
- Nobody can help an owner defend. Outside helpers are dropped (D-084).
- Animal Farm raids may permanently steal an eligible animal after successful extraction; this is intentional risk and is not to be changed back to product-only theft without approval.
- Battle entry is explicitly Casual or Ranked in the dedicated Arena. Uneven team sizes are initially custom/challenge formats, not ordinary ranked matchmaking.
- Fights outside the Arena happen around thieves, defenders and anyone carrying a stolen, Giant or Colossal crop, plus the marked Wilds. **Normal crops in a player's bag are always safe (D-080).** The hub is safe. These fights are never Ranked.
- **Losing a fight never costs an owned item (D-081).**
- **Fighting is designed in `docs/COMBAT_DESIGN.md` (D-082):** Strike beats Slam, Block beats Strike, Slam beats Block, plus Dodge, Breakout, a pet move and Moonbond. Combo: three hits, then a fourth knockback punch or kick. **Only Guardian and Raider pets fight**, each with a class: Balanced, Fast, Heavy or Reach (D-085). Each has its own ultimate and animations. Better rarity is at most 8% stronger and looks much cooler (D-086). Its structure is locked; numbers are tuned in testing. Stage 13 has a strict fun test.
- **Launch has Casual 1v1 only.** Ranked, team fights and the Animal Farm are updates (D-079).
- Use one shared combat language across objective-based raids/defense, non-ranked world fights around thefts and carried stolen or giant crops, and deliberate Arena Casual/Ranked matches. The player avatar is the main controlled fighter; the selected Battle Pet is an active partner with readable support and a player-activated signature ability. Raid fights are about capture/extraction versus interruption, not simply a deathmatch. Only explicit Arena Ranked matches change Battle Rating. See `systems/Combat/CLAUDE.md`.
- **Seamless battle integration is mandatory** (one exception: the raid duel, D-084)**:** field fights start and resolve in-place in the connected world, flowing from normal traversal into combat and back to the world objective without an unnecessary battle-mode transition or loading screen. The physical Arena is deliberately entered but should be part of the same connected map/experience where practical, and must reuse the same combat controller, movement, avatar/pet partnership, health, cooldowns, and animation language. The Arena is a formal ruleset, not a separate combat game. Any technical proposal to move matches into a separate place/server must be explained and approved by the user. See GDD 9.0.2 and `systems/Combat/CLAUDE.md`.
- **Ranked runs on a separate server (D-059):** Casual, Team and Custom Arena matches stay in the connected world server; Ranked matches hand off from the in-world Ranked queue to a separate Ranked server and return afterwards. Same combat controller and rules.
- **Wilds combat belt (D-060):** the map is ringed by a fight zone with cover walls, ramps, platforms and trees. Players inside it can be attacked (`docs/COMBAT_DESIGN.md` section 6). It never affects Battle Rating.
- **World tone (D-064):** light, cool fantasy. Crops, animals and pets are recognisable farm things with one fantasy twist; not cute or pastel, not full high fantasy. See GDD 1.1.1.
- Use Roblox **[STOCKFISH] Chess Battlegrounds** as a combat-feel reference for concise actions, responsive transitions, block/dash/evasive counterplay, and cross-device action flow (GDD Section 9.4.2). This is inspiration only: do not copy its chess theme, branding, characters, animations, maps, UI, assets, code, or distinctive move designs. Nightgarden must create its own smooth, stylized avatar-plus-pet combat shared across raids, open-world skirmishes, and Arena. Its lessons, together with The Strongest Battlegrounds, are built into `docs/COMBAT_DESIGN.md`.
- `Pet Link` and the Ultimate idea became one mechanic, **Moonbond**. It must pass the Stage 13 test to stay.
- Combat presentation is smooth, stylized, responsive, and game-like—not realistic/heavy physics-driven. Prefer authored Roblox animation, clean blending, readable attack timing, restrained hit feedback, and controlled knockback; do not default to ragdoll. See `systems/Combat/CLAUDE.md` and `systems/Movement/CLAUDE.md`.
- Player movement is a shared skill system: double jump, directional side jump/air dash, forward dash-jump, ground slide, and flips as part of aerial maneuvers. Exact input/tuning is provisional; baseline moves should be available to all players and remain fair across devices.
- Player and pet health persists after encounters; health regenerates gradually only while out of combat. No automatic full reset between fights.
- Battle pets deployed in a lost Arena match receive a Battle Recovery cooldown; Raider pets in a failed raid receive a Raid Recovery cooldown; Guardians that fail while defending receive no defense cooldown, although their health still persists and regenerates.
- Players start with a small-to-normal Crop Farm and can permanently expand Crop Farm and Animal Farm separately by meeting Player Level requirements and paying in-game Coins; exact tier values remain provisional.
- The map keeps room for the Animal Farm decision: it has no district now (D-072) and gets its own map proposal with that update.
- Pets have a separate Level 1–15 duplicate-merging progression; each level gives a small role-specific boost, and Level 15 unlocks a permanent choice of one of three pet-specific special abilities. This is distinct from Player Level trait cards and Animal Farm animal merging. See `systems/Pets/CLAUDE.md`.

## 8. Claude accounts and ForgeGUI

The current operating constraint is to optimize the main user's workflow for **one $20/month Claude Pro subscription**. Do not assume usage is unlimited, pooled across accounts, or supplemented by API spend/paid usage credits. An earlier decision recorded two Pro subscriptions as a historical user-reported resource; do not assume the second subscription is available to this session or combine quotas. Another collaborator may use their own account/session, but shared project changes must follow `docs/WORK_COORDINATION.md`.

The user also reports two ForgeGUI accounts and **30,000 total ForgeGUI credits** across them. Do not assume the per-account balance; verify live balances in each authorized account before use. These are separate from Claude Pro usage.

ForgeGUI is reserved for the final presentation-production phase after the entire functional core has passed QA and the user explicitly approves Core Complete. Do not generate visual/audio assets or spend ForgeGUI credits during Stages 0–26. Record every generation and credit cost in the asset ledger.

## 9. Lightweight 3D agent toolchain (deferred until Core Complete)

After the functional core is complete and explicitly approved, evaluate and prepare the `wrong-nebula` agent-oriented 3D toolchain for the final presentation-production phase. Do not install the optional tools during the functional-core stages, and do not spend ForgeGUI credits before Core Complete. See `docs/TOOLING.md` and `systems/3DTools/CLAUDE.md` for current verified scope, licenses, commands, limitations, and the staged evaluation plan.

Core candidates: Sculta (geometry), BoneDry (rigging/animation), Hullyeah (mesh conditioning/LOD/collision), and Jolteon (offline rendering/previews). Optional candidates: RootCause (procedural environment/nature assets) and HypBR (PBR material synthesis). Treat these as modular tools, not a complete Blender replacement. Verify the current upstream README/SKILL.md/license/version before install; install outside the game source tree; use the official agent skills and MCP interfaces where available; pin tested versions; run a small test pipeline; and verify every exported asset in Roblox Studio before production use.

Sculta is GPL-3.0-or-later; keep its code separate from Nightgarden game source and review obligations before redistributing tool code. BoneDry and Hullyeah are dual MIT/Apache-2.0; Jolteon and RootCause are MIT; HypBR code is MIT, with separate notices for optional model weights. Do not auto-install HypBR's optional neural/GPU dependencies on the user's 8 GB Mac.

Roblox compatibility is mandatory: test GLB/glTF geometry, rigging, skinning, and animation import in Studio. If a clip requires FBX or Studio-native animation authoring, use a tested conversion/native workflow rather than assuming GLB export alone is sufficient. Tool setup after Core Complete is part of the final presentation phase; it does not authorize untracked or unapproved asset generation.

## 10. Security and quality

All valuable game actions must be server-authoritative: currency, inventory, crop/animal ownership, stealing, harvesting, merging, purchases, XP, future post-launch class changes, card unlocks, battle results, ranks, and rewards. Validate ownership, distance, timing, rate limits, cooldowns, and eligibility on the server. Protect DataStore writes and make ownership transfers atomic. Do not trust client-supplied values. See `.claude/rules/roblox-security.md` and `.claude/rules/testing.md`.

## 11. Required end-of-session report

At the end of each work session, append a timestamped completion entry to `CLAUDE_WORK_LOG.md`, close the session in `docs/ACTIVE_WORK.md`, and report:
- What was actually completed.
- How each completed stage scored against the best-possible-version checklist (D-075), and any gap left for a later stage.
- What was tested and the real result.
- Files created/modified.
- Known issues and incomplete work.
- Documentation files updated.
- ForgeGUI credits spent (or explicitly `0`).
- Current stage and approval status.
- The single next permitted task.

**Final principle: One main Opus conversation leads. Background subagents assist only when useful. Claude builds. ForgeGUI polishes only after Core Complete. The user approves stage gates. Every meaningful change is timestamped in one central work log, cross-checked against the other Claude session, and independently verified when important.**
