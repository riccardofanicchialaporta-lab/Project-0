# Nightgarden — Brick-by-Brick Development Roadmap

**Purpose:** This is the mandatory production plan for building Nightgarden from an empty Roblox place into the complete functional game. Claude Code must follow it in order, one small, testable stage at a time.

**Current status:** see the top of `PROJECT_STATUS.md`.

## Approved build order (D-078, D-079, 2026-12-16)

Follow this table from top to bottom. Stage numbers keep their old names so older notes still make sense.

| Order | Stage | What it gives the player |
|---|---|---|
| Done, waiting for approval | 2, 8, 9 and map v2.1 | Saving, eggs, Worker pets, central hub |
| 1 | **Step 0** | Real saving works in Studio (HTTP 401 fixed) |
| 2 | **9A** | A great first five minutes, Perfect Pull, big reveals |
| 3 | **9B** | Four crops, changing shop stock, night and weather |
| 4 | **9C** | Field Guide and reasons to come back |
| 5 | **9D** | Simple stealing and protection |
| 6 | **9E** | Tracking, then the first test with real players |
| 7 | 10, 11 | Pet merging; friends on your farm |
| 8 | 12, **13** | Movement; the fighting. **Strict fun test before going on** |
| 9 | 14, 15, 16 | Guardians and defence; full raids; Harvester |
| 10 | 17 | Casual 1v1 Arena |
| 11 | 22, 23, 24 | Traits and all launch content; social polish; tutorial check, shop, codes |
| 12 | 25, 26 | Full testing; the user approves Core Complete |
| 13 | P0–P9 | ForgeGUI art and sound. No credits are spent before this |
| 14 | Launch | Small public test for 1–2 weeks, then full release |
| Update 1–2 | — | Two crops and an egg; a new weather type |
| Update 3 | **18** | Ranked 1v1 |
| Update 4 | — | Holiday event |
| Update 5 | **20, 21** | Animal Farm |
| Update 6 | **19** | Team fights |
| Later | U1 | Player classes |

**Do not build Stages 18, 19, 20 or 21 before launch.** Launch checks in Stages 22–26 skip anything that belongs to them.

**Critical workflow change:** Claude builds the entire functional core first. ForgeGUI's full visual/audio production pass begins only after the functional core is complete, integrated, tested, and explicitly approved by the user. Do not generate ForgeGUI assets between functional stages.

---

## A. Rules that govern every stage

1. **One stage at a time.** Do not begin the next stage until the current stage passes its exit checklist and the user explicitly approves it.
2. **Functional before beautiful.** During the functional-core phase, use Roblox Parts, simple placeholder models, basic native UI, and temporary/basic animations only. Do not spend ForgeGUI credits or produce final art/audio.
3. **Keep the whole game in mind.** Build each stage so it fits the canonical GDD and the connected farming-and-collection mission. Do not create isolated minigames or incompatible systems.
4. **Every stage ships its own lessons** from `TUTORIAL.md` (D-088). A feature without its lesson is not finished.
   **Small vertical slices.** Where possible, make a small end-to-end example work before adding content. Example: one seed can be bought, planted, grown, harvested, sold, saved, and restored before adding more crops.
5. **Test before reporting.** Separate `implemented`, `tested`, `multiplayer-tested`, `user-approved`, and `visually polished`. For high-impact work, run a second verification pass, inspect the actual diff/runtime behavior, and use an independent read-only `nightgarden-reviewer-high` agent when useful. Never claim a test that was not run.
6. **Preserve working features.** Before edits, check the other Claude's work using `CLAUDE_WORK_LOG.md`, `docs/ACTIVE_WORK.md`, Git status/diffs/recent commits/remotes and remote fetch where available. Inspect dependencies, identify unchanged controls, make the smallest safe change, regression-test affected systems, and use Git checkpoints. Never edit overlapping files concurrently in the same working tree.
7. **Document every meaningful change.** Append a record with an exact ISO-8601 local timestamp (seconds and UTC offset) to the single root `CLAUDE_WORK_LOG.md`; list every changed file, why it changed, tests/results, issues, approval state, Git checkpoint and rollback. Update `docs/PROJECT_STATUS.md`, relevant existing subsystem instructions, `docs/DECISIONS.md` when relevant, and the GDD only when the user approves a design change. Do not create separate CLAUDE/log files for every change; preserve old changelog entries as historical records.
8. **Challenge bad ideas constructively.** If Claude sees a risk, contradiction, technical limitation, security issue, retention issue, platform-policy issue, or better approach, tell the user before implementation. Do not silently change approved decisions.
9. **No speculative scope.** Features marked provisional/open in the GDD must not be silently promoted to approved. Resolve material questions before the affected stage.
10. **No ForgeGUI spend in the functional-core phase.** The current ForgeGUI budget is user-reported as 30,000 total credits across two accounts. Verify live balances before the final presentation phase. Current spend remains 0 unless the ledger proves otherwise.

### Required stage report

At the end of every stage, Claude must provide:
- What was built (specific behaviour, not vague claims).
- Files created/modified.
- Tests actually run and pass/fail results.
- Multiplayer/device tests performed, if applicable.
- Known bugs and deferred work.
- Documentation updated.
- ForgeGUI credits spent (must be `0` during the functional-core phase).
- Stage status: implemented / tested / multiplayer-tested / awaiting user approval / approved.
- The next single permitted stage.

Stop and wait for user approval. Do not begin the next stage while waiting.

---

## B. Functional-core build sequence

The order below is the default dependency order. A stage may be split into smaller sub-stages if that reduces risk. Do not merge stages in a way that skips a test or approval gate. Any reorder requires an explained recommendation and user approval.

### Stage 0 — Repository and project preflight (documentation and setup only)

**Goal:** Confirm the development environment is ready without starting gameplay production.

**Build/check:**
- Inspect the repository, current Roblox place, Rojo/Studio connection if used, Git state, and existing scripts before changing anything.
- Read `CLAUDE.md`, the full GDD, decisions, status, this roadmap, map specification, tooling assessment, and relevant scoped rules.
- Confirm which Roblox place/project is authoritative and where backups/checkpoints live.
- Create or verify a minimal project folder structure and a safe Git baseline only if the repository is ready and the user has authorized it.
- List required plugins/MCP connections and any missing access. Do not install optional 3D tools during this preflight.

**Done when:** Claude has reported the real repository/environment state, identified blockers, and confirmed Stage 1 map-only scope. No gameplay code or ForgeGUI generation is allowed.

### Stage 1 — Full-world map greybox (done and approved, D-062)

**Goal:** Build the actual rough map layout that accommodates the whole planned game, not a random starter island.

Read `docs/MAP_SPEC.md` before building. Greybox only: simple Roblox Parts, neutral colours, basic labels, simple terrain/paths. No ForgeGUI assets, final models, gameplay systems, shop interactions, economy, NPC logic, planting, pets, raids, battles, or progression scripts.

**Map areas to build/reserve:**
- Central spawn and social plaza.
- Individual starter Crop Farm plots, small-to-normal sized, laid out so the intended server population can have personal plots.
- Locked/future Crop Farm expansion footprints visibly adjoining each starter property.
- Future Animal Farm district/entrance and personal property footprints.
- Locked/future Animal Farm expansion footprints and room for pens, production lanes, collection points, and an Animal Merge station.
- Seed shop, egg/pet shop, animal shop, selling market, farm-upgrade/expansion point, pet collection/equipment area, pet merge area, animal merge area, and battle-token/shop placeholder if the final hub layout needs it.
- Arena building with separate Casual/Ranked entry/queue areas and space for team modes; the Arena must be a district of the same world, not the visual centre of the entire game.
- Main roads and pedestrian routes connecting farms, shops, market, social hub, and Arena.
- A farm-to-market resource-transport route with enough open space for later non-ranked cargo skirmishes.
- Clearly marked safe-zone footprints around spawn and essential service/shop areas; exact boundaries remain provisional.
- Friend/visit access points near property entrances (visual placeholder only).
- Broad traversal routes and reserved space for later double-jump, dash, slide, and aerial movement tests; do not implement movement now.
- Tutorial/onboarding display space and room for future leaderboards/social boards.

**Layout constraints:**
- Keep the world compact, legible, and easy to navigate. Avoid an enormous empty map.
- The Crop Farm and Animal Farm must feel like two properties in one connected world.
- The Animal Farm may be visibly locked/closed at the start, but its eventual dimensions and expansion path must be reserved now.
- Farm expansions must grow outward without requiring the plaza, shops, market, or Arena to be relocated.
- The selling market should be reachable from farms by a clear route, with contested travel space separated from safe shop/spawn zones.
- Use modular plot/pen footprints so server capacity and property counts can be tuned later.
- Do not invent final dimensions/server capacity as approved values. Propose measurements, label them provisional, and present them with the map.

**Tests and exit checklist:**
- Spawn point and camera orientation are clear.
- Every reserved zone is reachable by normal walking.
- No unintended holes, obstructions, collision traps, or severe camera blockers.
- Farm plots have clear boundaries and sufficient room for future expansions.
- Shop/market/arena entrances are readable from the main routes.
- A small multiplayer test confirms players do not spawn inside one another or block access.
- Screenshot/video and top-down layout are presented to the user.
- User explicitly approves the greybox map.

**Stop gate:** Do not start Stage 2 until the user approves the map. Do not beautify the map yet. The final ForgeGUI presentation pass happens after the entire functional core is complete.

### Stage 2 — Technical foundation and player data

**Goal:** Establish a reliable, testable foundation for the gameplay systems.

**Build:**
- Clean server/client/shared module structure.
- Config/data definitions for crops, pets, animals, items, levels, trait cards, and rewards (empty or minimal data at first). Do not build player-class data for launch; selectable player classes are post-launch only.
- Server-authoritative service patterns and validated RemoteEvents/RemoteFunctions.
- Player profile loading/saving, schema versioning, safe defaults, failure handling, and session/duplicate-session protection as appropriate.
- Basic Coins and inventory data structures, without building the full shop economy yet.
- Logging, development diagnostics, and a small test harness.
- A basic functional HUD shell to display player state; use native placeholder UI.

**Done when:** Test profiles load/save/rejoin safely; bad client requests cannot grant currency/items; schema changes have a migration strategy; no existing map layout is broken.

### Stage 3 — Crop plots, seed data, and planting

**Goal:** Make the first plantable crop work end-to-end.

**Build:**
- Plot ownership and eligibility.
- Seed definitions and seed inventory.
- Basic seed purchase path or starter-seed grant.
- Plant interaction and server validation.
- Planted-crop state persisted against the correct plot.
- Clear feedback for invalid planting, occupied plots, and insufficient seeds.

Start with one simple crop and a small number of plots. Do not add all crop varieties yet.

**Done when:** A player can obtain one seed, plant it in an owned empty plot, leave/rejoin, and see the same planted crop state without duplication.

### Stage 4 — Crop growth and crop lifecycle

**Goal:** Make crops grow reliably over time.

**Build:**
- Server-timestamp-based growth, not client timers.
- Growth states and clear visual/functional maturity state.
- Crop sizes and a basic mutation framework, initially with a small test set.
- Offline growth with a configurable cap and safe time handling.
- Protection against duplicate maturity/harvest state transitions.

**Done when:** Growth is consistent across clients and rejoin; changing the client clock cannot accelerate crops; crops reach maturity exactly once.

### Stage 5 — Harvesting, inventory, selling, seed shop, and economy

**Goal:** Complete the first satisfying Crop Farm loop.

**Build:**
- Manual harvest interaction.
- Crop inventory and item definitions.
- Selling area/market transaction.
- Coin awards and server-side validation.
- Seed shop purchasing, pricing, and inventory decrement.
- Initial balancing data for a small crop roster.
- Protected/favourited inventory handling where the UI supports it.

**Done when:** Buy seed → plant → grow → harvest → store → sell → earn Coins → buy another seed works without duplication or loss. Save/rejoin and basic multiplayer tests pass.

### Stage 6 — Permanent Player Level, XP, Welcome Boost, and basic unlock framework

**Goal:** Add the account progression foundation used by all later systems.

**Build:**
- Permanent Player Level and XP.
- Server-authoritative XP grants with anti-farming limits.
- Fast early progression goals, with tuning left configurable.
- One-time Welcome Boost for the first 10 active minutes; save eligibility and remaining time, pause on disconnect, never reset on rejoin.
- Level reward framework and locked/unlocked feature flags.
- Display of level, XP bar, next reward, and Welcome Boost status using functional placeholder UI.

Do not invent final XP curves/rewards without approval. Use GDD values as provisional tuning targets only.

**Done when:** XP and levels persist; boost cannot be reclaimed by reconnecting; unlocks cannot be spoofed by clients; first-session progression can be tested repeatedly with development test profiles without changing live-account eligibility.

### Stage 7 — Crop Farm expansion

**Goal:** Let players grow from the starter plot to a larger farm.

**Build:**
- Expansion tiers/plots from approved balancing data.
- Both Player Level and Coin requirements.
- Purchase confirmation and clear display of added plot capacity.
- Preserve all current crops, decorations, and farm data.

Exact dimensions, tiers, gates, and costs must be approved before implementation.

**Done when:** Players can buy an eligible expansion, gain exactly the promised land/capacity, and retain every existing item/crop after save/rejoin.

### Stage 8 — Pet acquisition: eggs, hatching, collection, and inventory

**Goal:** Introduce the collectible pet foundation.

**Build:**
- Pet catalogue/data definitions and rarity metadata.
- Egg purchase using approved earnable currency.
- Hatching flow and deterministic server-awarded pet ownership.
- Pet inventory, equip/unequip, favourite/lock, and basic profile display.
- Initial placeholder pets only.

Any random egg reward must use the approved in-game/paid-random-item policy design and show required odds; do not introduce a paid random purchase casually.

**Done when:** A player obtains an egg, hatches it, owns the correct pet, equips it, saves/rejoins, and cannot duplicate or spoof pets.

### Stage 9 — Worker pets and farming bonuses

**Goal:** Make pets change the Crop Farm in readable, balanced ways.

**Build:**
- Worker pet assignment/slots.
- Role-specific effects (growth, crop size, harvest yield, mutation chance, sale value) from configurable definitions.
- Clear display of active effects.
- Caps/diminishing returns to prevent economy runaway.

**Done when:** Equipping/unequipping a Worker produces the correct server-validated effect, with no stacking exploit and no corrupted crop values.

### Stage 9A — First five minutes, Perfect Pull and reveals

**Goal:** A new player has fun within seconds and knows what to do.

**Build:** everything in `SUCCESS_PLAN.md` A1, A2 and A3, and the lesson system with the first five minutes from `TUTORIAL.md` sections 2–4, 6 and 7.
- First-time start on the player's own farm: ripe crop, fast first planting, one-time trader, fixed first pet.
- Perfect Pull, streaks, group tug for giant crops, and the no-timing setting.
- Egg reveal, mutation burst, Lightpillar, server messages, low-effects setting.

**Keep:** all existing farming, saving, prices and Welcome Boost behaviour for returning players.

**Done when:** the "Done when" tests in A1 and A2 pass with at least 5 new people; rejoining cannot repeat any gift; the server decides every pull.

### Stage 9B — Four crops, shop stock, night and weather

**Goal:** There is a choice to make on every visit to the Seed Shop.

**Build:** Duskgrain, Thornberry and Stormgourd (`SUCCESS_PLAN.md` B1), growth-based XP, stock that changes every 5 minutes, day and night, the four weather types (A5).

**Done when:** each crop is worth choosing in some situation; night and weather match on every server; crops and stock survive rejoining; offline crops get no weather effects.

### Stage 9C — Field Guide and reasons to come back

**Goal:** The second visit has something new to do.

**Build:** all 8 Meadow Egg Workers with favourite crops, the larger pet screen, Field Guide and rewards (A4), return card, daily gift, three daily tasks, leaderboards (A5), friend boost (A8), Farm Worth sign (A9).

**Done when:** every reward can be claimed once only, also after a rejoin or on two servers; a missed day never resets anything.

### Stage 9D — Simple stealing and protection

**Goal:** The twist that makes the game different, in its simplest form.

**Build:** `SUCCESS_PLAN.md` A6 and A7. The hit on a thief is the first Strike from `COMBAT_DESIGN.md`, so it is extended in Stage 13.

**Done when:** the A6 test passes with 4 or more people; leaving, rejoining, lag and spamming cannot copy or lose a crop; players below Level 5 are never involved.

### Stage 9E — Tracking and the first player test

**Goal:** Find out whether people enjoy it before building more.

**Build:** tracking of each first-session step, then a closed test with 10–20 people and simple placeholder art.

**Done when:** the table in `SUCCESS_PLAN.md` Part D is filled with real results and shown to the user. If a goal is missed, fix that first. The user decides when to go on.

### Stage 10 — Pet duplicate merging and Level 1–15 progression

**Goal:** Add long-term investment in individual pets.

**Build:**
- Merge identical eligible pet species into a selected pet.
- Per-pet levels 1–15, separate from Player Level and Animal Farm animal merging.
- Small role-specific incremental boosts.
- At Pet Level 15, present three pet-specific special ability choices; player confirms exactly one permanent choice.
- Lock/favourite and confirmation protection to prevent accidental consumption.

Use the recipe, cost, values and Level 15 choices in `SUCCESS_PLAN.md` B2.

**Done when:** Valid merges produce exactly one level increase; invalid or interrupted merges consume nothing; Level 15 choice is permanent and saved; no duplicates or data loss.

### Stage 11 — Friends, farm invitations, roles, and revocation

**Goal:** Let a player invite friends into an existing personal farm safely.

**Build:**
- Invite/accept/revoke flow.
- Owner, Manager, Helper, Visitor permissions.
- Permission-checked planting/harvesting/collection/defense actions.
- Helpers cannot spend the owner's Coins, remove/sell animals, change ownership, or edit permissions without explicit permission.
- Audit/notification feedback for important actions.

A separate persistent shared co-op farm is not automatically included; it remains a separate future scope decision.

**Done when:** Every permission is validated on the server; revocation takes effect promptly; helpers cannot exploit remotes to access forbidden owner actions.

### Stage 12 — Shared player movement system

**Goal:** Make traversal and combat movement responsive and expressive. Values and controls: `COMBAT_DESIGN.md` sections 4 and 7.

**Build:**
- Standard walk/run and jump feel.
- Double jump.
- Directional side jump/air dash and forward dash-jump.
- Ground slide with controlled momentum.
- Flips as animation/visual variants of appropriate aerial movement.
- Server validation for movement state/cooldowns and reasonable anti-exploit checks.
- PC, mobile, and controller input mapping.

Use placeholder/native animations. Smooth, stylized, responsive movement is required; realistic heavy physics/ragdoll is not the target.

**Done when:** Inputs feel responsive, moves cannot be infinitely chained or exploited, all supported devices have usable controls, and the same movement works in the world and prototype combat spaces.

### Stage 13 — Shared combat foundation: avatar + Battle Pet

**Goal:** Build one reusable combat system for open-world encounters, raids/defense, and Arena, and make it really fun.

> **Build exactly from `docs/COMBAT_DESIGN.md` (D-082).** It wins over the older list below. Build in the order of its section 10 and pass every test there. The user must play it and approve the feel before Stage 14 starts.

**Build:**
- Player-avatar is the directly controlled fighter.
- Selected Battle Pet is an active partner that repositions, assists, and uses a player-activated signature ability.
- Basic attack chain, dodge, block/timed counter, hit validation, hit reactions, controlled knockback, and clear combat state.
- Prototype a concise, responsive battleground action flow using the broad interaction principles of Roblox [STOCKFISH] Chess Battlegrounds as a reference (see GDD Section 9.4.2): immediate basic attack, block, dash/evasion, and readable recovery/counterplay. Build Nightgarden's own avatar-plus-pet style; do not copy reference-game content or distinctive move designs.
- The four-hit combo, the four classes (Balanced, Fast, Heavy, Reach), and two complete fighting pets, Gravel Hound and Ash Crow, with moves, ultimates and animations (D-083, D-085). Moonbond stays only if the Stage 13 test shows it makes fights better.
- Player and pet health persist across encounters.
- Gradual regeneration only after the out-of-combat delay; no magical full reset.
- Battle Recovery for pets defeated in Arena; Raid Recovery for defeated Raiders; no defense cooldown for Guardians that lose while defending. Health still persists for all.
- Basic readable telegraphs, temporary placeholder effects, and test animations.
- Seamless field-combat transition: a player carrying an eligible resource can enter a skirmish in-place, fight, resolve the cargo/raid objective, and resume movement without a disconnected battle mode or loading screen.
- Preserve avatar/pet health, cooldowns, equipped pet, and carried objective through encounter start/end.
- Use the same combat controller/state model that will later power the Arena.

`Pet Link` is replaced by Moonbond. Do not build it separately.

**Done when:** Combat works with two players; hit detection is server-authoritative; health/cooldowns persist; an in-place world-to-combat-to-world flow works without a jarring mode transition; and controls feel responsive enough for a user playtest.

### Stage 14 — Guardian pets, Raider pets, and owner-controlled defense

**Goal:** Make raid roles and defensive choices function. Values: `SUCCESS_PLAN.md` B3. Adds the Dusk, Thicket and Tide Eggs (`PET_CATALOGUE.md`), 37 pets in all.

**Build:**
- Guardian automatic detection/defense at deliberately limited strength.
- Raider assistance/escape abilities with counterplay.
- When the owner's farm is attacked, owner chooses either: (A) fight personally in the raid duel (D-084, built in Stage 15), or (B) stay remote and activate defensive abilities that temporarily empower their Guardian pet(s).
- Remote abilities boost the Guardians; they do not automatically replace the encounter with an unrelated guaranteed win.
- No outside defenders (dropped, D-084). Each Guardian and Raider pet gets its own move, ultimate and animations (`COMBAT_DESIGN.md` 5.4, 5.5).
- Notifications and visible raid status.

**Done when:** Both owner choices work; automatic-only defense is weaker than skilled personal intervention; all effects are server-authoritative.

### Stage 15 — Full crop raids, fights over carried crops, and raid consequences

**Built 2026-12-20 (D-102), waiting for approval.** Left open: carrying your own Giant crop by hand, and the Phantom Fox pet itself.

**Goal:** Connect combat to the Crop Farm economy, growing Stage 9D into full raids. Values: `SUCCESS_PLAN.md` A6 and B3, `COMBAT_DESIGN.md` section 6.

**Build:**
- Anytime crop raids with approved cooldown/protection rules.
- Eligible mature crop capture and physical extraction.
- Permanent crop loss only after successful extraction; stopped raider drops/recoverable crop.
- Attacker/farm protection windows and beginner/offline protections.
- Normal identity notifications and Phantom Fox anonymous public notifications, while server retains real identity for moderation.
- The **raid duel** (D-084): closed 1v1 arena, three layouts, winner takes the crop, 75 s then overtime with closing walls, and very clear accept screens. Rules: `COMBAT_DESIGN.md` section 6.
- Other world fights only around thieves, chasers and carriers of stolen, Giant or Colossal crops, plus the marked Wilds. Normal crops in a bag are always safe (D-080).
- Losing a fight never costs an owned item (D-081).
- Raider pet Raid Recovery after failed/defeated raid; Guardian gets no defense cooldown.

**Done when:** Raid capture/extraction, defense, failure recovery, cooldowns, anonymity, inventory protection, and multiplayer ownership transfer all pass exploit/disconnect tests.

### Stage 16 — Harvester pets and collection automation

**Goal:** Add the fourth pet specialization as a later convenience unlock.

**Build:**
- Harvest All and/or online automated collection for eligible mature crops.
- Storage-full pause and notifications.
- Protected/favourited crop handling.
- All 15 Harvesters and their shop, each with its own ability (`PET_CATALOGUE.md` section 4, D-089). No selling bonus.
- Guaranteed direct purchase route where offered; do not hide the advertised effect behind paid randomness.
- Animal product collection support only after Animal Farm exists and is approved.

**Done when:** Automated collection cannot duplicate or lose items, respects ownership/storage/locks, and does not make manual farming pointless.

### Stage 17 — Arena foundation and Casual 1v1

**Goal:** Formalise deliberate Arena combat using the shared system.

**Build:**
- Arena entry with Casual 1v1. Ranked comes as an update, shown as "coming later" or not at all.
- Casual 1v1 matchmaking/challenge.
- Validate that Arena combat has the responsive, seamless action feel described in GDD Section 9.4.2, while using Nightgarden's own movement, pet partnership, animations, and abilities.
- Loadout selection and pre-match confirmation.
- Match boundaries, start/end, rematch/exit flow.
- Participation rewards and basic results screen.
- No Battle Rating change in Casual.
- Keep the Arena as a physical destination in the same connected Nightgarden experience where practical; do not create a disconnected combat minigame.
- Reuse the exact shared combat controller, movement kit, avatar/pet partnership, animation language, health state, and cooldown model from field encounters.
- Keep transition to match short: loadout/health check, opponent confirmation, brief ready countdown, and start.

**Done when:** Players deliberately enter/leave a match; no accidental Ranked entry; Arena uses the same combat mechanics/state as field fights; the transition feels part of the world; and Casual matches cannot award ranked points.

### Stage 18 — Ranked 1v1, ratings, rewards, and victory milestones

> **After launch (Update 3, D-079). Do not build this before launch.** Values: `SUCCESS_PLAN.md` Part B.

**Goal:** Give competitive players a meaningful rank journey.

**Build:**
- Ranked 1v1 opt-in.
- Opponent-relative rating: more points for beating higher-rated opponents, normal for equal, fewer for lower; losses reverse this relationship.
- Use precise rating difference, not only league label; anti-farm controls for repeat opponents.
- Ranked leagues and profile display.
- Battle Tokens and dedicated Battle Shop with predetermined rewards.
- Victory crate earned through play, with appropriate transparent reward information.
- Lifetime victory milestones at 1, 5, 10, 15, and 20 wins; show progress to the next reward after each match. Later milestones may be added after this first reward track is tested.
- Losing a Ranked match costs rating only, never an item (D-081).

**Done when:** Ratings are server-calculated and persistent, higher/lower opponent logic works as designed, no client can spoof wins/rewards, and the reward cadence feels frequent in playtests.

### Stage 19 — Team Arena and uneven challenge modes

> **After launch (Update 6, D-079). Do not build this before launch.** Values: `SUCCESS_PLAN.md` Part B.

**Goal:** Add social and tactical team competition.

**Build:**
- Equal-team modes: 2v2 and 3v3.
- Uneven custom/challenge modes: 2v1, 3v1, and 3v2.
- Team formation, invitations, ready checks, spawn/team assignment, team UI, spectator/exit flow, win conditions, and team rewards.
- Uneven formats are initially separate custom/challenge modes, not ordinary ranked queue; rating/reward treatment must be decided before implementation.
- Support a highly skilled player winning outnumbered without giving arbitrary damage multipliers; skill, positioning, movement, timing, and pet abilities should matter.

**Done when:** Team assignment and match outcomes are reliable, party disconnects are handled, teams cannot exploit reward/rating systems, and all modes are readable on mobile/controller.

### Stage 20 — Animal Farm unlock and production loop

> **After launch (Update 5, D-079). Do not build this before launch.** Values: `SUCCESS_PLAN.md` Part B.

**Goal:** Build the second distinct farm after the Crop Farm and its main interactions are stable.

**Build:**
- Animal Farm access/unlock through Player Level and its own property footprint.
- Animal shop/egg or animal acquisition.
- Pens, animal placement, production timers, collectible products, storage, and selling.
- Animal Farm expansion path using both Player Level and Coins.
- Offline production with configured cap/limits.
- Placeholder animals/products first, then a small initial roster.

**Done when:** Acquire animal → place → produce → collect → sell → reinvest works and persists; the second farm feels distinct from the Crop Farm.

### Stage 21 — Animal merging, animal raiding, and Animal Farm defense

> **After launch (Update 5, D-079). Do not build this before launch.** Values: `SUCCESS_PLAN.md` Part B.

**Goal:** Make the Animal Farm risky and strategically valuable.

**Build:**
- Animal Merge station and approved matching-animal merge recipe.
- Protected/favourited animal safeguards and clear confirmation.
- Eligible animal capture and physical extraction by raiders.
- Successful extraction permanently transfers ownership of the animal; this intentional risk is a core design decision.
- If stopped before extraction, animal returns to owner.
- Guardian response, owner personal/remote defense choice, protections/cooldowns, notifications, and safe disconnect recovery.
- Decide/implement Robux-purchased animal protection only after resolving the open policy/design question; do not assume.

**Done when:** Animal merging and permanent animal transfer work without duplication, accidental merge loss, or data corruption, and the defense counterplay is fair enough in playtests.

### Stage 22 — Player Level, trait-card milestones, and launch progression integration

**Goal:** Connect all launch systems to one clear, permanent Player Level journey. Traits and the level table: `SUCCESS_PLAN.md` B6. Also adds the last launch crops (B1) and the Storm to Moonfall Eggs, reaching **all 120 pets** (`PET_CATALOGUE.md`). Split the eggs into several small batches.

**Build:**
- Trait-card choices at approved Player Level milestones: three options, at least one new trait where eligible, no more than two upgrades to owned traits, choose one.
- Trait categories can support mobility, farming, defense, raiding, and combat.
- Rank fairness caps/normalization where required.
- Level-gated shop/farm/Animal Farm unlocks and launch reward catalogue.
- Keep Player Level, Battle Rating, individual Pet Level (1–15), and Animal Farm production-animal tier as distinct progression concepts.
- Do not implement selectable Farmer/Raider/Battler player classes in the launch build; those are reserved for Post-launch Update U1. Pet specializations (Worker, Guardian, Raider, Harvester) remain part of launch scope.

**Done when:** All launch unlocks are consistent, permanent progression saves, trait cards do not create an unbeatable combat advantage, and the UI clearly explains the player's next goals. No player-class selection UI or class bonuses appear in the initial release.

### Stage 23 — Social polish and optional cooperative systems

**Goal:** Complete the approved friend experience.

**Build:**
- Full invited-friend roles and permission UI across Crop and Animal Farms.
- Revocation, kick, access audit/notifications, and edge cases for owner leaving/disconnecting.
- No outside raid defenders (dropped, D-084).
- Do not implement a separate persistent shared/co-op farm unless the user explicitly approves that additional scope; inviting a friend to an existing personal farm is the approved baseline.

**Done when:** Friends can help safely without taking ownership or accessing forbidden resources; revocation and ownership are secure.

### Stage 24 — Functional UI completion, onboarding, analytics, monetization

**Goal:** Make all systems understandable and operational before visual production.

**Build:**
- Complete functional placeholder UI for every launch system: farms, seeds, inventory, pets, Animal Farm, raids, invites, combat, Arena, ranks, trait cards, expansion, shops, rewards, and settings. Exclude selectable player classes; they are post-launch only.
- Check the **whole tutorial** now that everything exists, and pass the test in `TUTORIAL.md` section 8, including people who have never played Roblox. Add codes and the weekly Harvest Moon (`SUCCESS_PLAN.md` A5). Shop items and prices: B9.
- Essential accessibility and device controls.
- Analytics events for tutorial, crop loop, pet hatch, raids, defenses, battles, progression, retention, and purchase funnels.
- Monetization from `SUCCESS_PLAN.md` B9, including buying an exact fighting pet and effect packs (D-086). Guaranteed purchases only. Review current Roblox policy first.
- Purchase receipt validation and entitlement persistence.

**Done when:** A new player can understand and use the full core game without developer intervention; purchases and analytics work safely; no final art is required yet.

### Stage 25 — Core integration, security, performance, and full QA

**Goal:** Prove that the functional game works as one connected experience.

**Test:**
- Complete new-player journey and Welcome Boost.
- Crop Farm loop and expansions.
- Pet hatching/assignment/merging/Level 15 choice.
- Friend access and revocation.
- Crop raids, Animal raids, owner defense, raid duel.
- Movement and shared combat in world, raid, Casual and Ranked contexts.
- Arena 1v1, team modes, reward/rank/XP correctness.
- Health persistence, regeneration, Battle/Raid recovery cooldowns.
- Data saves, reconnects, server shutdowns, duplicate requests, and migration.
- Exploit attempts against currency, inventory, farming timers, pet merges, raids, animal ownership, movement, combat hits, XP, ranked points, rewards, and purchases.
- PC, mobile, and supported controller flows.
- Server performance, memory, replication, asset/part counts, and join/leave behavior.

**Done when:** No critical blocker remains; major core loops pass repeatable multiplayer tests; data/purchases are safe; performance is acceptable; the user has been shown the complete functional game and explicitly approves Core Complete.

### Stage 26 — Core Complete approval gate

Claude must present an honest completion report and demonstrate the integrated functional game. List missing features, bugs, untested paths, and deferred content. Do not claim 100% complete if any required core item is unimplemented or untested.

Only after explicit user approval does the project leave the functional-core phase and enter the final presentation-production phase.

---

## C. Final presentation-production phase — ForgeGUI after Core Complete

**This phase begins only after Stage 26 is approved.** This is the user's chosen workflow: complete the functional game first, then do the broad visual/audio production pass. Do not spend ForgeGUI credits during Stages 0–26.

ForgeGUI is the primary production tool for approved visual and audio assets where its current capabilities support the output. Claude remains responsible for briefs, asset tracking, import/integration, optimization, and in-game validation. ForgeGUI does not replace gameplay coding or Roblox Studio.

The lightweight Sculta ecosystem is complementary: Sculta for suitable procedural geometry, BoneDry for suitable rigging/animation workflows, Hullyeah for mesh conditioning/LOD/collisions, Jolteon for previews/rendering, and optional RootCause/HypBR only when justified. If an asset type is not reliably supported, use Roblox-native tools or another tested workflow and explain the limitation.

### Presentation Stage P0 — Art direction and asset inventory
- Review the full functional game and make a comprehensive asset inventory.
- Follow the approved world tone in GDD 1.1.1 (light, cool fantasy: recognisable farm crops and animals with one fantasy twist; not cute or pastel; not full high fantasy).
- Define one cohesive Nightgarden visual style guide: shapes, proportions, palette, materials, silhouette language, lighting, UI style, rarity language, and accessibility/readability.
- Create a priority list and credit budget for the 30,000 user-reported ForgeGUI credits; verify per-account balances before spending.
- Prepare small representative test briefs; present the style direction and budget to the user for approval before batch production.

### Presentation Stage P1 — World/map environment
- Replace greybox map props, shops, plaza, roads, market, Crop Farm environment, Animal Farm environment, and Arena dressing with approved assets.
- Preserve map scale, gameplay paths, safe zones, sightlines, collision, and movement routes.
- Integrate and test each asset in Roblox Studio.

### Presentation Stage P2 — Crop Farm visual assets
- Crop/seed models, stages of growth, mature crop silhouettes, crop sizes, mutations, harvest effects, seed/shop icons, and farm props.
- Keep low-poly/stylized performance budgets and consistent scale.

### Presentation Stage P3 — Animal Farm visual assets (with the Animal Farm update, not for launch)
- Animal models and variants, pens, production stations, eggs/products, merge station presentation, and animal theft/capture feedback.
- Preserve readability of animal rarity, tier, ownership, and production state.

### Presentation Stage P4 — Pet collection and pet models
- Worker, Guardian, Raider, Harvester, Phantom Fox, and battle pet models.
- Egg designs, rarity variants, pet icons, thumbnails, and collection artwork.
- Reuse rigs where suitable; avoid unnecessary unique geometry for every variant.

### Presentation Stage P5 — Rigging, animation, and movement polish
- Pet idle/walk/run/follow/harvest/attack/defend/hit/recover/victory animations.
- Player walk/run/jump/double-jump/side-dash/dash-jump/slide/flip/attack/dodge/block/counter/landing animations.
- Animation blending and transitions.
- Use BoneDry/Sculta only where verified; use Roblox Animation Editor/native workflow if export compatibility is better. Test all animations on actual Roblox rigs and across devices.

### Presentation Stage P6 — Combat and gameplay visual effects
- Pet abilities, hit effects, dash trails, shield effects, attack impact, crop mutations, rare harvests, raid alerts, animal capture/extraction, level-up, card selection, and victory feedback.
- Keep effects readable and restrained; never obscure combat telegraphs or UI.

### Presentation Stage P7 — UI, iconography, branding, and promotional art
- Polish functional launch UI created during the core phase: HUD, crop inventory, seed shop, pets, merging, farm expansion, friend permissions, raid prompts, Battle HUD, ranked screens, trait cards, Animal Farm, settings. Do not create launch class-selection UI; player classes belong to Post-launch Update U1.
- Game icon, thumbnails, loading art, store imagery, and promotional materials.
- Maintain responsive layout and legibility at Roblox-supported screen sizes.

### Presentation Stage P8 — Sound effects and music
- Farm ambience, planting, growth/maturity, harvest, selling, hatching, merging, pet movement, alarms, raid capture/escape, defense abilities, movement, attacks, hits, blocks, victory/defeat, level-up, shop and UI sounds.
- Music themes for farm/social hub, Animal Farm, tense raid encounters, Arena, and special events.
- Match audio to actual timing and actions. Avoid generating unused tracks or repetitive effects.

### Presentation Stage P9 — Integration and final quality pass
- Import all generated assets into Roblox Studio.
- Verify scale, rig/animation compatibility, materials/textures, collision, LODs, memory, draw calls/replication considerations, mobile performance, audio levels, and licensing/provenance.
- Replace placeholders in controlled batches and regression-test the underlying gameplay after each batch.
- Track every asset and ForgeGUI credit in `docs/FORGEGUI_ASSET_LEDGER.md`.
- Present the polished game for user approval before launch preparation.

---

## D. What must not happen

- Do not attempt to build the entire game in one giant Claude Code task.
- Do not skip from map directly to pets or combat; follow dependencies.
- Do not start the next stage without testing and user approval of the previous stage.
- Do not use ForgeGUI for map polish, models, textures, animation, music, or sound effects during the functional-core phase. All ForgeGUI production is deferred until Core Complete is explicitly approved.
- Do not install the optional 3D toolchain during Stage 1. Its evaluation/installation belongs to the final presentation phase unless a concrete, user-approved technical blocker requires earlier use.
- Do not let a visual asset task break or rewrite working gameplay.
- Do not claim the game is complete because a design document is complete.
- Do not invent unresolved numbers or promote provisional suggestions to approved decisions.

**The governing sequence is: map → functional systems, one brick at a time → full core integration and testing → user approves Core Complete → ForgeGUI-led visual/audio production → final integration and polish.**


---

## E. Post-launch content updates (not part of initial launch scope)

### Post-launch Update U1 — Selectable Player Classes

**Status:** Approved as a future update concept; explicitly excluded from the initial release. Do not build this during Stages 0–26 or the initial ForgeGUI launch-polish phase unless the user later changes this decision.

**Purpose:** Add optional player specialization after the launch game has established its core farming, collection, raiding, defense, and combat loops.

**Planned concept:** Players may eventually choose one active player class: Farmer, Raider, or Battler. These are player classes, not pet specializations. Worker, Guardian, Raider, and Harvester pets remain in the launch game.

**Future update work, only after explicit user approval:**
- Reassess the class unlock level; the earlier Level 10 suggestion is provisional, not approved for implementation.
- Finalize small, balanced class-specific bonuses.
- Design class selection, profile display, and switching/respec rules.
- Ensure class bonuses do not make a class mandatory for any core activity or create pay-to-win advantages.
- Update XP/progression, UI, analytics, data schema, and server-authoritative validation.
- Test class balance across farming, crop/animal raiding, owner defense, and Casual/Ranked combat.

**Release gate:** Build only as a separate, explicitly approved post-launch update. Record the update in its own changelog and update the GDD/decisions/status before implementation.
