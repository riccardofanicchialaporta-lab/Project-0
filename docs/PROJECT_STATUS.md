# Nightgarden — Project Status

## START HERE — where we are and what is next (2026-12-26, 14:35)

> **Newest work, waiting for the user (S32, D-157):** his recorded walk through the game: new shop, season page, egg page, main screen plates and plaza stands. Built, tested on PC and on a simulated Galaxy A06. **Open:** his yes to upload the sheet with 25 new icons (until then the old house, fountain, egg, bag and shop pictures stay); a real phone; two players; real purchases (nothing is on sale yet).

> **Before that, also waiting (S31, D-155 and D-156):** Common crops grow in at most 30 seconds, Uncommon 45, Rare 60, and all crops also while the player is offline; the game is made for phones first (lighter plants, automatic low effects, always sideways, a tidier phone screen, tap to plant). Measured on a simulated Galaxy A06 with 16 full farms. **Open:** a real phone; the numbers of D-152 to D-156.

> **Before that, also waiting for the user (S31, D-151 and D-152):** every attack and ultimate of the 60 fighting pets has its own look; planting works like the garden games: click the soil, four crops are plants that stay and grow fruit again, a shovel. Built, tested and seen in the game. **Open for the user:** the numbers of D-152 (9 fruits, seed prices, how rare). A field now holds 12 plants (D-153); fields, eggs and Harvesters cost 1.5 times as much for it. **Not run again:** the saved fight, Harvester, social and season tests (their server code did not change, except the harvest path, which has its own new checks).

> **Before that, also waiting (S30, D-147 to D-150):** new attacks, ultimates with cutscenes, fight bar, hatching, lucky punch; paid Farm Shield and Teleport Pass. Built, tested and seen in the game (numbers in the work log). **Open:** the user creates the two new shop items (rows 21 and 22 of `docs/CREATE_SHOP_PRODUCTS_TASK.md`) and may change their prices; one full run of all saved tests; duels and 2v2 with real players and the cutscenes. Studio: saved as version 376, equal to the repo, not published.

> **Finished and waiting for the user: `docs/FIX_PLAN.md`** (sections 1 to 12) **and the new look (D-146).** Session S29. State:
> - **Built, seen in the game and tested:** all 12 sections (decisions D-137 to D-145). Two and three real players: combat timer 32/32, Arena 21/21 and 28/29, raid 1v1 59/59, friends 70/72 (the two misses were a giant crop, the test is corrected). Smooth floor: 46 of 46 stretches, filmed from the side.
> - **Full run of all one-player tests on 2026-12-25 with the new look:** all 35 groups passed. One check in `stage9b` (restock time) missed once in the long run and passed twice alone; it probably hit the exact second of a restock.
> - **Not done:** `stage23_friends` again with three players (only the test was corrected); `movement_client` still has its known misses (its fake jump key does nothing; jump, double jump and dash checked with real keys); real phone and real controller.
> - Studio: saved as version 355, test store off, test folders and the map backup removed. To test again, put `tools/tests/kit` and the tests back with the `studio-sync` skill.

> **New look (D-146, 2026-12-25):** the user loved the sample, so every screen of the game now has it: menus, shops, pop-ups, HUD, signs, fights, hatching, tutorial, on PC and phone. Seen one by one in the game on PC and iPhone 13; `stage24_ui` 98/98 on PC. To change the look: `UiKit`, `Art`, `Icons`; new pictures: `tools/art/README.md`. `docs/look_v9/` holds game screenshots: do not commit it.

**The game in one line:** grow crops, sell them, upgrade your farm and pets, and steal from or defend against other players.

| | |
|---|---|
| **Built** | Stages 1–17 (with 9A–9D and the 9E tracking) and 22–24, map v2.1, pet variants (D-111), Egg Luck from fights, 3D hatching and the new interface (D-123, D-124), fighting and movement up to D-109 |
| **Approved** | Stages 1, 3, 4, 5, 6, 7 |
| **Waiting for the user's approval** | Stages 2, 8, 9, 9A, 9B, 9C, 9D, 10–17, 22, 23, 24, map v2.1, D-111 |
| **Next in the build order** | Stages 25 and 26 (full testing, Core Complete). Do not start before the user says so |
| **Not before launch** | Stages 18–21 |
| **Studio** | Saved, equal to the repo, **not published**. Save version 409 |
| **ForgeGUI credits spent** | 6,400 (4 images). Account 1 has 1,106 left until 2027-01-13; one image costs 1,600 |
| **Finish plan** | Everything in `docs/FINISH_PLAN.md` that Claude can do is built and tested (`docs/MISSING_LIST.md`). What is left needs the user, see below |

**Next steps (the user)**
1. Play it, approve or list changes. (Guardians alone now win 6% of thefts at pet Level 1 and 28% at Level 15, D-135.)
2. Pick the background music, and share the folder `sounds` in Studio so our own sounds can be uploaded (`docs/SOUNDS.md`).
3. Riccardo's Claude creates the shop products and badges: `docs/CREATE_SHOP_PRODUCTS_TASK.md`. Until then every shop item says "Not available yet".
4. Before launch: Max Players 16, `Config.Seasons[1].start` = launch day, choose the name (10 ideas in `MISSING_LIST.md`), publish.

**Not tested yet**
- Real people online, a real phone, a real controller, weak devices.
- Real Robux purchases, the game pass on join, a real server shutdown during a purchase.
- Two Arena courts at once (4 players), 8 duels at once, Harvest Moon on the real clock.
- The people tests: 9E closed test (10–20 people), Stage 13 fun test, TUTORIAL section 8.

**Known gaps**
- Our own sounds wait for the upload (`docs/SOUNDS.md`); music: the user chooses it (D-131). All product and badge numbers are 0 until they exist on Roblox.
- Heavy's stun after a full combo is only 0.45 s. Damage numbers are provisional.
- After a double jump the feet sink for about 2 frames. Once in a test the character was put back at the spawn during a profile reset; it did not happen again in 10 more tries.

**Before running saved tests:** set `ServerStorage.UseTestStore` to true, because saving in Studio is real. The tests are not in the place: `python3 tools/tests/make_studio_file.py` makes one file to insert into ServerStorage. Afterwards delete the folder and set UseTestStore back.

**Still open for the user:** the game's public name, carrying your own Giant or Colossal crop by hand (`DECISIONS.md`), pet names (`PET_CATALOGUE.md`), and Claude's provisional numbers and rules in D-089, D-092, D-093, D-095, D-096, D-110 to D-114.

Older stage reports with every test result: `docs/archive/STATUS_HISTORY.md` (search it by stage or D-number). **Keep this section under about 45 lines:** replace old news here and move finished reports to that file.

Everything below is history, oldest parts first. If it disagrees with this section, this section wins.

---

## Old task: Stage 1 map (finished, kept as history)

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

- [x] Greybox map exists in Roblox Studio.
- [x] Spawn flow works (single client).
- [x] Crop Farm plots are laid out and reachable.
- [x] Future Animal Farm footprint/entrance is reserved.
- [x] Shops, selling, pet, merge, and battle areas are reserved.
- [x] Distances and paths are readable (walk times in MAP_SPEC §8).
- [x] Player collision and camera/navigation tested (single client).
- [~] Multiplayer spacing/access — geometric check only; multi-client playtest NOT run.
- [x] Map screenshots presented to user (`docs/stage1_views/`); no video.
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

## Open decisions to resolve before implementation (old list)

**Settled on 2026-12-16 by D-078 to D-082.** What is still open is in `GAME_DESIGN.md` section 18.

See `DECISIONS.md` and Section 18 of `GAME_DESIGN.md`. Most important:
- Final map dimensions/server capacity.
- Whether Robux-purchased animals are exempt from permanent animal theft.
- Exact raid/protection cooldowns and loss caps.
- Guardian defense probability/effect model and external helper rules.
- Harvester slot behaviour (base slot rule settled by D-073) and Harvester's effect on Animal Farm collection.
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

For each actual work session, append to `CLAUDE_WORK_LOG.md` and report:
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
- Which helper to use: `.claude/rules/single-chat-pro-adaptive-effort.md`. Agent definitions are under `.claude/agents/`.
- Every meaningful change is recorded with an exact timestamp in the single root `CLAUDE_WORK_LOG.md`. Do not create one new CLAUDE/log file per change.
- Before each task and commit, check `docs/ACTIVE_WORK.md`, the work log, Git state, and shared remote updates for work by the other Claude.
- High-impact work requires independent double-checking and evidence; see `.claude/rules/testing.md`.


## Stage 3 — crop plots, seed, planting (2026-12-14T18:44:21+01:00, session S3-planting-opus) — implemented and tested, awaiting user approval

Built in parallel with Stage 2, which is being done by the other collaborator (D-063).
- **Plots:** each joining player gets a free Crop Plot lot (lowest number first). An owner sign shows "<name>'s Farm".
- **Tiles:** 6 planting tiles (12×12, 3×2) inside each starter area, with a "Plant Carrot" ProximityPrompt.
- **Seeds:** one crop, Emberroot (renamed from Carrot, D-065), with a one-time starter grant of 3 seeds.
- **Server checks:** owner, data loaded, distance, tile free, seeds available, rate limit, type/bounds/NaN on every input.
- **Saving:** planted state is saved per player and tile through `FarmingDataAdapter` (temporary storage until Stage 2's profile system).
- **Feedback:** notices for every outcome. Prompts are hidden on other players' farms and on occupied tiles.
- **Code:** `src/server|shared|client/Farming/`. Installed in Studio with matching checksums for all 6 files. Place version 14 (not published).

**Tests (Studio playtest, server-side test hook plus a real client prompt):**
- 11/11 cases pass: too far, bad index (0, 7, 1.5, string, NaN, inf), bad crop, nil plot, someone else's plot, plant ok (seeds 3→2, sprout shown), occupied, rapid repeat rate-limited, plant until 0 seeds, no seeds, leave-and-rejoin.
- After rejoin: same plot, same 3 crops, 0 seeds, starter seeds not granted again.
- Client: own empty tiles prompt-enabled, own planted tiles disabled, 0 prompts enabled on other lots.
- A real prompt hold reached the server and returned the no-seeds notice.

**Not tested:**
- Real DataStore persistence across a true rejoin. Studio API access is off (error 7), so data stayed in memory. The user must enable Game Settings → Security → "Enable Studio Access to API Services".
- Two players at once.
- Mobile/console prompts.

**Known limits:**
- Temporary storage has no session locking. Stage 2 provides that.
- The sprout text shows "planted" only; growth is Stage 4.

## Stages 4–7 — growth, harvest/sell/shop, Player Level and Welcome Boost, Crop Farm expansion (2026-12-14T21:45:21+01:00, session S47-gameplay-opus) — implemented and tested, awaiting user approval

Approved to build with placeholder numbers (D-066). Every number is in `src/shared/Gameplay/Config.luau`. The Stage 3 code moved from `src/*/Farming` into one Gameplay area: `src/server/Gameplay/{Data,Farming,Economy,Progression}`, `src/shared/Gameplay`, `src/client/Gameplay`.

**What a player can do now:** join, get a farm with 3 Emberroot seeds and a 10-minute Welcome Boost, plant, watch crops grow, harvest, sell at the Market Square, buy seeds at the Seed Shop, level up, and buy the Tier 1 expansion at Level 5.

- **Stage 4, growth:**
  - Uses server timestamps (`plantedAt`/`readyAt`), so client clocks can't speed it up.
  - Visual stages: Seed, Sprout, Growing, Mature, with a timer label.
  - Size (Small–Colossal) and mutation (Golden/Rainbow/Electric/Frozen) are rolled once at planting; the mutation shows only when mature.
  - Offline growth is capped at 8 h. A clock running backwards is ignored.
  - A crop matures and is harvested exactly once.
- **Stage 5, economy:**
  - Harvest by prompt: 2 per crop, 3 with the boost.
  - The crop inventory stacks by crop, size and mutation, with favourites.
  - "Sell all" at either Market Square counter keeps favourites. Seed Shop: buy 1 or 5 for 10 Coins each.
  - Native placeholder HUD: Coins, seeds, crop list with favourite stars.
- **Stage 6, progression:**
  - Permanent Player Level and XP (plant 5, harvest 10, mutation +25), capped at 400 XP per minute.
  - Curve `60 + 40×(L−1)`: Level 5 at 480 XP, Level 10 at 1,980.
  - Level rewards are granted once (L2/3/4/5/7/10), and unlock flags come from level.
  - Welcome Boost: once, new profiles only. Counts down only online and is saved. Gives 2× growth, 2× XP, +50% harvest and +50% sales.
  - HUD shows level, XP bar, next reward and boost time.
- **Stage 7, expansion:**
  - Tier 1: +4 side tiles, Level 5 and 500 Coins. Tier 2: +6 back tiles, Level 10 and 2,000 Coins.
  - Bought at the Farm Expansion stall through a server-issued, single-use, 30 s offer and a Buy/Cancel dialog. Everything is checked again on Buy.
  - New tiles appear, and the "LOCKED" ground labels for owned tiers hide. Existing crops are kept.

**Tests (Studio playtests, server test hook plus real client prompts):**
- Stage 4 (12): boost halves growth; Seed→Sprout→Growing→Mature at the right times; Ready label; mutation shown only when mature; harvest refused before ready and allowed only once; offline cap (10 h away pushes ready time by exactly 2 h); a 30 s absence changes nothing.
- Stage 5 (16): sell math (3 × 25 × 1.5 = 112); nothing-to-sell; favourite kept on sell; Golden Giant valued at 375; buy rejects bad amounts, bad seed, low Coins and rapid repeats; Coins and seeds update correctly. Real prompts: harvest +2 crops, sell +50 Coins, buy −10 Coins/+1 seed.
- Validation (9): string or NaN plot/tile, tile 0/1.5/99, unknown crop, someone else's plot, locked expansion tile, too far, occupied.
- Stage 6 (9): unboosted XP and growth after the boost ends; Level 4 rewards granted once (+3 seeds, +75 Coins, `rewardsGrantedThrough` = 4); per-minute XP cap; rejoin keeps everything and doesn't re-grant the boost or starter seeds.
- Stage 7 (13): blocked below Level 5 and below 500 Coins; forged offer id and wrong types rejected; real prompt → dialog "Buy Tier 1: side fields for 500 Coins?" → Buy → charged once (600→100), 4 tiles unlocked with working prompts, labels hidden; crops kept; plant on a new tile; Tier 2 blocked at Level 5; rejoin keeps the tier; other lots unaffected.
- Client: harvest prompt only on ripe own crops, plant prompt only on own empty unlocked tiles, nothing on other farms.
- **Independent review** (read-only reviewer): no Coin or crop duplication path and no client validation gap. It found weak spots in the temporary save layer, now fixed:
  - Memory fallback is limited to Studio; live errors make the player read-only.
  - A rejoin waits for the pending leave-save, which is retried 3 times.
  - The dirty flag is no longer cleared during a save.
  - The boost is set before the first save, and idle players are saved every 5 minutes.
  - The expansion level gate reads the tier's own level.
  A regression run after the fixes passed 11 of 11 with no script errors.
- Code installed in Studio with matching length and hash for all 11 files. Place saved as version 20 (not published). View: `docs/stage1_views/14_s47_farm_hud.jpg`.

**Not tested:**
- Real DataStore saving: Studio API access is still off. The user must enable Game Settings → Security → "Enable Studio Access to API Services".
- Two or more players on one server.
- Mobile/console UI and prompts.
- Balance and feel: all numbers are placeholders.

**Known limits:**
- Temporary storage has no session lock across servers (Stage 2's job, per the contract). It is test-only and must not ship.
- XP-cap windows reset on rejoin (minor).
- Placeholder native UI; no ForgeGUI.
- Max Players is still 60; players 9 and up get no farm (they see a notice).

**Approval state:** Stages 3–7 implemented and tested — **awaiting user approval.** Stage 2 is still with the other collaborator. ForgeGUI credits spent: 0.

## Map v2.1 and review fixes (2026-12-14T22:46:27+01:00, session S2-8-9-map-opus) — tested, awaiting user approval

**Map v2.1 (D-072):**
- 16 crop lots behind an open PvP field, an outer road, and the Wilds belt at 560–630. No Animal Farm district. Walk speed 32.
- Built in Studio from the generator, which is now also kept as `ServerStorage.DevTools.BuildGreybox` (server-only, never sent to players; source hash matches the repo).
- Result: 981 parts, 16 lots, no AnimalFarmDistrict. Playtest: walk speed 32, lot 1 assigned at (-252, -455) on the outer ring, planting works there.
- **User action:** set Max Players to 16 in Game Settings (scripts can't set it).

**Independent review (Sonnet, read-only) of Stages 2/8/9:** no Critical or High findings, and no way for a client to gain Coins, pets or effects. Fixed:
- Pets of a species this server doesn't know (from a newer update) are kept in `pets.unknown` and saved back, instead of being deleted.
- Lock takeover waits about 2 minutes (24 tries) instead of 30 s, so the old server's final save can land.
- A final save that fails 3 times is now logged as an ERROR.
- A shutdown save that already released the lock is not repeated, so there is no false "session lost" warning. The shutdown save is wrapped in pcall.
- The Welcome Boost is granted on the saved "granted" flag, not on "new profile", so a crash before the first save can't lose it.
- Guard added for a load that returns no record.
- The pet panel only rebuilds when the pets change, so clicks aren't swallowed by the every-second boost update.

Tests (Studio, mock store): 21 checks, all pass. They cover:
- walk speed and planting on the new map;
- hatch and equip;
- unknown pets kept, written back and still there after a rejoin;
- the failed final save logged as ERROR;
- the boost granted from the flag;
- a clean rejoin with no error and no "lost" message.

All 17 Studio scripts match the repo. Place saved as version 26.

**Open, needs the user's decision:**
- **Slot swapping (review finding 1):** growth, size and mutation are fixed at planting, yield at harvest and sell at sale. A player can swap pets between those moments and get all five effects from 3 slots. **Resolved 2026-12-15 (D-073):** the user chose free swapping with no cooldown; slots are now 4 shared plus a Robux 5th.
- Not fixed (low risk, noted): there is no per-profile save lock, so overlapping saves can land out of order (autosave corrects it within 60 s). Pets over the cap are dropped in arbitrary order; that can't happen until merging or rewards exist.

## Stage 2 finish, map v2.0, Stages 8–9 (2026-12-14T22:37:46+01:00, session S2-8-9-map-opus) — implemented and tested, awaiting user approval

**Stage 2 (D-068), player data foundation:**
- `Data/ProfileStore.luau`: one record per player in `Nightgarden_PlayerData_v1`, key `u_<UserId>`. Records carry a schema version and a session lock.
  - If another server holds a lock, Load waits and retries, then takes the lock over after about 2 minutes (at once if the lock is older than 5 minutes).
  - A save that finds another server's lock stops saving and kicks the player, so there are never two live copies.
  - Load errors, data from a newer version, and corrupt records all open read-only and are never overwritten.
  - Autosave runs every 60 s and refreshes the lock; leaving and server shutdown save and release it.
- `Data/Schema.luau`: version 2; the v1→v2 migration adds pets.
- `Data/MockDataStore.luau`: in-memory store used only in Studio with API access off, so the same code runs in tests.
- `Log.luau`: server diagnostics.
- `PlayerDataBridge`: still the only data API for gameplay. It sits on top of ProfileStore and cleans every section on load (including the new pets section).
- Catalogue placeholders for later stages (`Animals`, `TraitCards`, `Items`) are in Config.

**Map v2.0 (D-069):** the plaza, shops, Selling Market and Arena are one central hub, ringed by a road and the 8 crop lots. The Animal Farm district and Wilds belt are unchanged in role. Generator: `tools/stage1_greybox/build_greybox.luau` (903 parts).

**Stage 8 (eggs and pets):**
- The Meadow Egg costs 150 Coins and is bought and hatched with a prompt at the Egg / Pet Shop. An odds board sits above the counter.
- Pet panel (Pets button, or the prompt at Pet Collection): list, Equip/Unequip, Lock.
- 4 slots shared by every role, plus 1 slot that can be bought with Robux later (saved field `pets.extraSlots`; purchase in Stage 24), max 100 pets (D-073). Equipped pets follow the player as labelled placeholder balls.
- Five placeholder pets (D-071).

**Stage 9 (Worker effects):**
- Bonuses: growth, size, +1-crop chance, mutation chance and sale value.
- Same-effect pets stack with diminishing returns, with a cap per effect.
- Each bonus is fixed when it applies (at planting, harvest or sale). The HUD shows the active bonuses.

**Tests (Studio, one player, in-memory store because API access is off):**
- Pets: 33/33 (hatch, odds boundaries, rate limit, slots, bad input, effects, stacking/caps, followers, UI state).
- Farming loop with pets on a rotated lot: 13/14. The one failure was the test calling SessionId without a player; it passed when rerun correctly.
- Data safety: 23/24. Covered:
  - lost session (no overwrite);
  - locked → wait → takeover;
  - v1 migration;
  - stale lock;
  - newer schema;
  - corrupt record;
  - 3 load errors → read-only;
  - recovery;
  - save failure then retry;
  - junk pet data cleaned.
  The one failure was the 60 s autosave taking the injected save error during the suite; 3/3 passes in isolation.
- Stages 3–7 regression on the new map: all pass, including the expansion bought through the real client remote. Earlier failures were test setup (XP per-minute cap and an expired boost), not code.
- Client panel checked by reading the UI and by a screenshot (`docs/stage1_views/16_stage8_9_pets_ui.jpg`).
- Two bugs found and fixed while testing:
  - a type-cast parse error in Pets;
  - the Studio "API access off" error text didn't match, so the in-memory store never took over.

**Not tested:** real DataStore (API access off), two servers at once (the lock was tested with simulated foreign records), 2+ players, mobile/console, balance.
**Studio:** all 17 scripts match the repo (length and hash). Place saved as version 24.
**Next permitted task:** user review/approval of Stages 2, 8, 9 and map v2.0. Stage 10 is not authorized.

## 2026-12-15 — Best-possible-version pass (D-075, D-076)

- New standing rule: every stage must pass `docs/best-possible-version.md` before it is reported.
- An audit of Stages 2–9 and map v2.1 found no Critical or High issues. Weak areas were feel, onboarding, cross-device and tuning; they were fixed and playtested:
  - next-step HUD and a green beam to your farm;
  - tutorial board;
  - +Coins/+XP popups and sounds;
  - clearer pet and expansion info;
  - 44 px buttons and UI scaling;
  - rescue seeds;
  - retuned placeholder prices (D-076).
- Studio API access is on, but DataStore calls return HTTP 401, so Studio uses the in-memory store. Real saving is still untested.
- Open: no 2+ player test, no committed test script, Max Players 16 (user setting).

## 2026-12-16 — Core loop and market research (D-077)

- **Core loop:** now written as one loop in GDD §2.0, with rules in `CLAUDE.md` §1a and the best-possible-version checklist. By reading the code, the in-game next-step line and tutorial board already teach the same loop. It has not been tested on a real new player.
- **Market research:** `docs/MARKET_RESEARCH.md`. Biggest gaps: slow first minute, plain main action, no collection index, no reasons to return, and no stealing until Stage 15. The user decides what to build.
- **Studio data access (HTTP 401): NOT FIXED.** Studio was not connected in this session. Real saving is still untested.
- **Approval state:** unchanged. Stages 2, 8, 9 and map v2.1 await approval. Stage 10 not started. ForgeGUI credits: 0.

## 2026-12-16 — Success Plan written, awaiting approval (D-078)

- `docs/SUCCESS_PLAN.md` proposes everything the market comparison found missing, values for the open decisions, and a new build order. **Nothing in it is approved or built.**
- The user decides five questions (section 1 of the plan). Approved parts then move into the GDD, roadmap and decision log.
- Still open: Studio data access (HTTP 401); approval of Stages 2, 8, 9 and map v2.1.
