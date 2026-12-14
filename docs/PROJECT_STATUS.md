# Nightgarden — Project Status

**Last consolidated:** 2026-12-14 (brick-by-brick production roadmap and final ForgeGUI-after-core workflow added; Stage 1 map remains the only authorized implementation task).  
**Implementation status:** No Roblox project files or repository were available to this documentation-generation task. This pack is a ready-to-use project documentation starter, not evidence that any game feature has been implemented.  
**Current stage:** Stage 1 — rough map only.  
**Approval state:** Map not yet built or approved.

## Current task (only permitted implementation work)

Build a rough/greybox Roblox map only. Reserve the planned complete layout:
- Central spawn/social plaza.
- Individual Crop Farm plots.
- Future Animal Farm zone or locked entrance/plot area.
- Seed and egg/pet shop locations.
- Animal shop location (placeholder/locked is acceptable).
- Selling area.
- Pet area.
- Merge station area.
- Battle arena/team queue area.
- Roads and navigation between areas.

Use simple placeholder geometry. Do not build crop planting, animal production, pets, raiding, defense, battles, progression, trait cards, classes, friend permissions, monetization, or production UI during Stage 1.

Do not generate/import ForgeGUI assets or spend any ForgeGUI credits during Stage 1.

See `docs/MAP_SPEC.md` for the complete zone-by-zone layout, exclusions, and map acceptance checklist.

## Stage 1 completion checklist

- [ ] Greybox map exists in Roblox Studio.
- [ ] Spawn flow works.
- [ ] Crop Farm plots are laid out and reachable.
- [ ] Future Animal Farm footprint/entrance is reserved.
- [ ] Shops, selling, pet, merge, and battle areas are reserved.
- [ ] Distances and paths are readable.
- [ ] Player collision and camera/navigation tested.
- [ ] Multiplayer spacing/access tested.
- [ ] Map screenshots/video presented to user.
- [ ] User explicitly approves rough map.
- [ ] After Stage 1 approval, proceed to Stage 2 functional technical foundation.
- [ ] Do not use ForgeGUI yet. ForgeGUI presentation production is deferred until the entire functional core passes QA and the user approves Core Complete.

## Product mission — guide for all future work

Nightgarden is a **farming-and-collection world where combat naturally emerges from what players are doing**. It is not a farming simulator with a disconnected Arena attached. Farming, crop/animal production, collection, pets, property expansion, social play, raiding, defense, exposed-resource encounters, and progression are the living-world foundation. The Arena is the deliberate venue for formal Casual and Ranked competition and must share the same underlying combat language as the rest of the world. Every feature must fit this cohesive experience or be reconsidered.

Claude is expected to be candid and proactive: surface disagreements, suggestions, risks, limitations, and better alternatives with reasons and trade-offs. Do not silently change approved decisions. See root `CLAUDE.md` and `.claude/rules/product-vision-and-candid-advice.md`.

## Design status (not implementation status)

The complete planned game is documented in `GAME_DESIGN.md`. Major planned systems include Crop Farm, Animal Farm, four pet specializations, anytime raiding, owner-controlled defense, optional outside defenders, friend invitations/permissions, open-world non-ranked skirmishes around exposed cargo/active raids, Arena-only Casual/Ranked matches, solo/team and uneven challenge battles, opponent-relative rank progression, frequent victory milestones, persistent player/pet health with out-of-combat regeneration, activity-specific pet cooldowns, permanent Player Levels, milestone trait cards, Harvester pets, and a deferred post-launch Farmer/Raider/Battler player-class update, Welcome Boost, genuinely rare defeat drops, a shared player-and-pet combat model, and objective-based raid fighting. Combat now explicitly uses Roblox [STOCKFISH] Chess Battlegrounds as a feel and seamless-integration reference: concise actions, responsive state transitions, evasive recovery/counterplay, cross-device accessibility, and fights that flow naturally from ordinary world activity. Nightgarden must create its own player-and-pet combat identity and must not copy the reference game's protected creative elements. Field/raid fights resolve in-place; the deliberate physical Arena reuses the same core combat system and remains part of the connected world where practical. A charged ultimate/recovery action and the proposed Pet Link coordinated assist remain prototype candidates, not approved production requirements.

None of these should be reported as implemented merely because the GDD describes them.

## Launch-scope clarification

Selectable player classes (Farmer/Raider/Battler) are deferred to a future post-launch update and must not appear in the initial release. This does not defer the four pet specializations (Worker, Guardian, Raider, Harvester). The earlier Level 10 class-unlock idea is provisional and must be revisited only when planning Post-launch Update U1.

## Open decisions to resolve before implementation

See `DECISIONS.md` and Section 18 of `GAME_DESIGN.md`. Most important:
- Final map dimensions/server capacity.
- Whether Robux-purchased animals are exempt from permanent animal theft.
- Exact raid/protection cooldowns and loss caps.
- Guardian defense probability/effect model and external helper rules.
- Pet slot configuration and Harvester's effect on Animal Farm collection.
- Exact combat controls and battle pet/avatar interaction.
- Exact health regeneration delay/rates and Ranked queue health requirement.
- Exact Battle Recovery and Raid Recovery cooldown durations.
- Exact safe-zone boundaries and open-world attack eligibility for players not carrying exposed resources.
- Exact avatar attack string, Battle Pet assist AI, signature ability input, and whether the proposed Pet Link prototype is worth adopting.
- Exact objective/timer rules for raid capture, interruption, extraction, and open-world cargo encounters.
- Ranked team formats, uneven challenge reward/rating treatment.
- Exact rank formula, leagues, seasonal structure, and crate reward tables.
- Player XP curve, launch level milestones, trait card milestones/catalog/caps. Player-class unlock level, bonuses, and switching rules are deferred to post-launch Update U1 and are not launch blockers.
- Animal merge recipe and offline production cap.
- Co-op farm scope beyond invited access to an existing farm.

## Resource assumptions

- Current main-operator usage assumption: one $20/month Claude Pro subscription. Earlier D-027 subscription note is historical; do not assume pooled or additional paid usage.
- Two ForgeGUI accounts and 30,000 total credits reported by user. Verify per-account balances before spending.
- Stage 1 ForgeGUI spending: 0 credits.

## Mandatory brick-by-brick roadmap

The full ordered build sequence, dependencies, deliverables, tests, acceptance criteria, approval gates, and final ForgeGUI production phase are in `docs/DEVELOPMENT_ROADMAP.md`. Claude must follow it in order. The map zones and layout requirements are in `docs/MAP_SPEC.md`.

**Functional-core phase:** Claude builds and tests each system with placeholders; the user approves each stage. **Final presentation phase:** after the entire functional core is complete and approved, ForgeGUI leads the visual/audio production pass. Do not spend credits before then.

## Session report template

For each actual work session, append to the relevant changelog and report:
- Completed work.
- Tests performed and actual results.
- Files created/modified.
- Bugs/incomplete work.
- Documentation updated.
- ForgeGUI credits spent.
- Current stage and approval status.
- Single next permitted task.

## Claude Code operating setup

- One main Opus conversation; ordinary subagents only when useful. No Agent Teams/separate teammate chats by default.
- Main effort: `/effort auto` so supported models use adaptive reasoning; verify with `/effort status`.
- Sonnet is the implementation worker; Haiku is the lightweight researcher. Agent definitions are under `.claude/agents/`.
- Every meaningful change is recorded with an exact timestamp in the single root `CLAUDE_WORK_LOG.md`. Do not create one new CLAUDE/log file per change.
- Before each task and commit, check `docs/ACTIVE_WORK.md`, the work log, Git state, and shared remote updates for work by the other Claude.
- High-impact work requires independent double-checking and evidence; see `.claude/rules/testing.md`.
