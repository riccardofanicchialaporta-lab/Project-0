# Nightgarden — Decision Log

This file records decisions and their status. The latest approved decision takes precedence. Suggested numerical values remain provisional unless explicitly approved.

## Approved decisions

| ID | Decision | Status / notes |
|---|---|---|
| D-001 | Claude builds functionality; ForgeGUI enhances presentation; user approves every major stage. | Approved, permanent workflow. |
| D-002 | Current first implementation task is the rough map only. | Approved. No other gameplay systems or ForgeGUI spending during Stage 1. |
| D-003 | Maintain multiple focused CLAUDE.md/rule files and a complete GDD, decision log, status file, changelog, and ForgeGUI asset ledger. | Approved. Update after every meaningful change. |
| D-004 | No separate Rebirth system. | Approved correction. Permanent Player Level only; no level reset/rebirth count. |
| D-005 | Trait/ability card choices are integrated into Player Level milestones. | Approved direction. Three options, choose one; at least one new trait when available, at most two upgrades. Exact milestone/card data open. |
| D-006 | Raiding is available anytime, not night-only. | Approved. Cooldowns/protection rules apply. |
| D-007 | Raid notifications identify the raider unless a special anonymous pet ability is active. | Approved direction. Server retains real identity for moderation. |
| D-008 | Rare Phantom Fox (working name) can anonymize public raid notifications/history. | Approved direction. Does not grant invisibility or immunity to detection. |
| D-009 | Crop theft can permanently remove an eligible mature crop after successful extraction. | Approved. A stopped raider loses the crop and it returns to owner. |
| D-010 | Animal Farm raids can permanently steal an eligible animal after successful extraction. | Approved correction. Earlier product-only theft proposal is superseded. |
| D-011 | Farm owner chooses personal defense or remote pet defense. | Approved. Personal defense means owner fights alongside Guardian pet(s); remote abilities empower Guardians. No penalty for intervening. |
| D-012 | Optional outside players may help defend another farm. | Approved as a planned separate feature; owner enable/permission and limits need design. |
| D-013 | Battle entry explicitly offers Casual or Ranked. | Approved. Casual does not change Battle Rating; Ranked can gain/lose it. |
| D-014 | Battle formats include 1v1, 2v2, 3v3 and uneven challenges such as 2v1, 3v1, 3v2. | Approved direction. Uneven formats should initially be custom/challenge, not normal ranked. |
| D-015 | Rank gain/loss depends on opponent rating. | Approved logic: beating higher opponent = more; equal = normal; lower = less. Losing to higher = lose less; equal = normal; lower = lose more. Exact formula provisional. |
| D-016 | Early lifetime win milestones are 1, 5, 10, 15, 20. | Approved. Further milestones may be added later. |
| D-017 | Defeat drops should be genuinely rare. | Approved direction. Proposed raid extra drop 1%, ranked battle 0.5%, casual 0%; exact values provisional. Protected items excluded. |
| D-018 | A successful animal raid may transfer ownership of the actual animal. | Approved; deliberate risk to motivate stronger defense. Safeguards and Robux-purchased animal edge case open. |
| D-019 | Player classes: Farmer, Raider, Battler, with one active class. | Original concept retained for a future update only. Its initial-release timing is superseded by D-052; the earlier Level 10 unlock is provisional and must be revisited. |
| D-020 | Harvester pets are a fourth pet specialization. | Approved direction. Rare, unlock later, automate mature crop collection, with guaranteed direct acquisition possibilities. Specific values provisional. |
| D-021 | Players can invite friends into an existing farm and revoke access. | Approved. Permission details remain to be implemented. |
| D-022 | Animal Farm is a second property/gameplay loop, separate from Crop Farm. | Approved direction. Unlock level 25 suggested but provisional. |
| D-023 | Animal Farm uses animal production, collectible products, selling and merging. | Approved direction. Three matching animals to next tier was proposed, provisional. |
| D-024 | Co-op/shared-farm play is desirable. | Inviting friends into an existing farm is approved; a separate persistent co-op farm is future/open. |
| D-025 | First-time Welcome Boost lasts 10 active minutes and is one-time per account. | Approved direction. Timer pauses on disconnect/rejoin and persists. Values provisional. |
| D-026 | Claude must maintain accurate changelogs and update relevant Markdown files every meaningful session. | Approved, permanent documentation requirement. |
| D-027 | Two Claude Pro subscriptions and 30,000 total ForgeGUI credits are available. | User-reported resources; verify actual balances before use. |
| D-028 | Formal Casual and Ranked battles take place in the dedicated Arena; Ranked requires deliberate opt-in. | Approved clarification. Field/raid combat is separate and never changes Battle Rating. |
| D-029 | Non-ranked open-world skirmishes can occur outside the Arena, including attacks on exposed players transporting harvested or stolen resource bundles toward a seller. | Approved direction. Safe-zone boundaries and attack eligibility for players not carrying resources remain open. |
| D-030 | Player and pet health persists after every encounter and regenerates gradually only while out of combat. | Approved. No instant full heal between fights. Exact regen delay/rates open. |
| D-031 | Battle pets deployed in an Arena defeat receive a Battle Recovery cooldown. | Approved direction; duration provisional. |
| D-032 | Raider pets involved in a failed/defeated raid receive a Raid Recovery cooldown. | Approved direction; duration provisional. |
| D-033 | Guardian pets that lose/fail while defending do not receive a defense cooldown. | Approved clarification. Their health still persists and regenerates naturally. |
| D-034 | Add a shared, skill-based player movement kit: double jump, directional side jump/air dash, forward dash-jump, ground slide, and flips as part of aerial maneuvers. | Approved direction. Available across world/raids/defense/Arena; exact controls, tuning, and cooldowns remain open. No ForgeGUI work until the functional prototype is built and approved. |
| D-035 | Players start with a small-to-normal Crop Farm and expand properties by meeting Player Level requirements and paying in-game Coins. | Approved direction. Crop and Animal Farms have separate expansion paths; expansions add planting plots or animal pens/capacity and other usable space. Exact tiers, prices, and amounts remain provisional. Map must reserve expansion footprints during Stage 1. |

| D-036 | Combat and movement presentation should be smooth, stylized, and responsive rather than realistic/heavy physics-driven. | Approved visual/design direction. Use authored animation, clean blending, readable attack timing, restrained feedback, and server-authoritative hit validation. Exact animations/timing remain to prototype. |
| D-037 | Duplicate copies of the same pet can be merged to level up a selected pet from Level 1 to Level 15. | Approved direction. Each level gives a small role-specific boost. Exact duplicate recipe and boost values are provisional. This is separate from Animal Farm animal merging. |
| D-038 | At Pet Level 15, the owner chooses one of three pet-specific special abilities. | Approved direction. The choice is permanent and can be made only once for that pet. Ability options and exact effects remain open. This is separate from Player Level trait-card selections. |
| D-039 | Prepare the lightweight `wrong-nebula` 3D toolchain for later 3D asset/animation stages. | Approved direction: core candidates are Sculta, BoneDry, Hullyeah, and Jolteon; RootCause and HypBR are optional. Installation is deferred until Stage 1 map approval. These tools are not a full Blender replacement; verify exports in Roblox Studio and preserve licenses. |


| D-040 | Use one shared combat language across raids/defense, open-world skirmishes, and Arena matches. | Approved design direction. Context changes objectives and rewards, not the underlying controls/movement/player-pet combat model. |
| D-041 | Combat is a player-avatar + active Battle Pet partnership. | Approved direction. Avatar is directly controlled; pet follows/repositions, offers readable support, and has a player-activated signature ability. Exact AI/action details need prototyping. |
| D-042 | Raid combat is objective-based, not simply a deathmatch. | Approved direction. Raider must capture and extract an eligible crop/animal; defender wins by interrupting capture or preventing extraction. |
| D-043 | Arena Ranked is entered deliberately through the Arena; open-world and raid fights are never ranked. | Approved and already established; this update clarifies consistent combat flow and keeps Battle Rating exclusive to Arena Ranked. |
| D-044 | Open-world combat should be tied to exposed cargo/active raids and designated contested areas, with protected safe zones. | Approved direction with exact eligibility/boundaries still open. Recommended default: do not make every non-carrying player freely attackable everywhere. |
| D-045 | `Pet Link` coordinated assist is a candidate for combat prototyping. | Proposed only, not approved for production. Test a timed pet assist after a skilled dodge/counter/attack sequence; adopt only if it improves feel without adding excessive complexity. |

| D-046 | Nightgarden's defining mission is a connected farming-and-collection world where combat naturally emerges from farming, collection, resource transport, raiding, defense, social play, and progression. The Arena is the deliberate formal competition venue, not a disconnected arena minigame attached to a farm simulator. | Approved product direction. All major features must fit this cohesive world and use shared combat language across contexts. |
| D-047 | Claude must proactively share honest suggestions, disagreements, risks, technical limitations, and better alternatives with the user. | Approved collaboration rule. Claude must explain rationale and trade-offs, must not silently change approved decisions, and must distinguish facts from assumptions and design opinions. |

## Superseded decisions

| Previous proposal | Superseded by | Reason |
|---|---|---|
| Night-only crop raiding | Anytime raiding with cooldowns | User changed preference. |
| Animal Farm raid only steals uncollected products | Eligible animal itself can be stolen and ownership transfers after extraction | User clarified that losing an animal is an intentional risk that motivates defense. |
| Forever Rebirth / level reset | No Rebirth; permanent Player Level with card choices at milestones | User explicitly removed Rebirth after clarifying the card concept. |
| Automated Guardian defense as the only defense | Owner chooses personal fight or remote Guardian support; optional external helpers | User clarified owner control. |
| Large distant victory milestones (50/100/250/500 as initial track) | Early milestones 1/5/10/15/20 | User wants frequent rewards for short attention spans. |
| Player class selection at launch / Level 10 | Farmer/Raider/Battler class selection deferred to a future post-launch update | Keep launch progression focused; pet specializations remain in the initial game. See D-052. |

## Provisional numerical examples (not final)

- Welcome Boost: 2x crop growth, +50% harvest quantity, 2x Player XP, 2x Pet XP, +50% crop sale income for 10 active minutes.
- Crop/raid cooldown examples: attacker 5 minutes, farm protection 10 minutes, one successful theft per protection window.
- Harvester bonus example: +5% selling value, no stacking.
- **Future post-launch class update only:** earlier class bonus examples (Farmer +5% harvest quantity; Raider 10% faster stealing; Battler +5% Battle XP and 5% shorter cooldown) are unapproved balancing placeholders, not launch requirements.
- Rank point example: win higher/equal/lower +30/+20/+10; loss to higher/equal/lower -10/-20/-30.
- Defeat drop examples: 1% additional eligible drop on raid defeat; 0.5% ranked battle defeat; 0% casual.
- Animal Farm unlock example: Level 25.
- Farm expansion tier examples: all level gates, Coin prices, added crop plots/animal pens, storage, and production capacity.

These must be playtested and/or approved before implementation.

## New provisional movement details

- Double jump: one extra airborne jump, refreshed on landing.
- Side jump/air dash and forward dash-jump: directional variants of one shared air-mobility action/charge to avoid excessive chained dashes.
- Ground slide: short momentum-based grounded slide; slope behavior is subject to testing.
- Flip: primarily an animation/visual variation attached to aerial moves, not a separate damage or long-invulnerability ability.
- No stamina meter is required for the first prototype unless playtesting shows cooldowns alone are insufficient.
- All players get the baseline movement kit; class/card modifiers must remain modest and capped.
- Exact keybinds, mobile/controller layouts, cooldowns, distances, durations, air control, speed caps, and any brief dodge-protection window remain open.
- Whether flip animations should have any additional evasive timing effect beyond the underlying jump/dash movement; keep them animation-only in the first prototype unless testing supports a distinct mechanic.


| D-048 | Build Nightgarden brick by brick using one mandatory staged roadmap, with Stage 1 defining and greyboxing the full actual map before gameplay implementation. | Approved workflow. Each stage has scope, dependencies, tests, acceptance criteria, and a user approval gate. See `docs/DEVELOPMENT_ROADMAP.md` and `docs/MAP_SPEC.md`. |
| D-049 | Defer all ForgeGUI visual/audio production until the complete functional core is implemented, integrated, tested, demonstrated, and explicitly approved by the user. | Approved workflow change. During functional-core stages, use placeholders/basic native UI/temporary animations and spend 0 ForgeGUI credits. After Core Complete, ForgeGUI leads the broad presentation pass; Sculta ecosystem tools complement where useful. Claude integrates and validates assets in Roblox Studio. |
| D-050 | Use Roblox [STOCKFISH] Chess Battlegrounds as a combat-feel reference for concise controls, responsive action flow, block/dash/evasive recovery, and cross-device accessibility. | Approved as inspiration only. Nightgarden must develop its own stylized avatar-plus-pet combat, shared across raids, open-world skirmishes, and Arena. Do not copy chess theme, branding, characters, animations, maps, UI, code, assets, or distinctive move designs. Ultimate/recovery mechanics remain prototype options pending testing and approval. See GDD Section 9.4.2. |

| D-051 | Combat must be seamlessly integrated into the connected Nightgarden world. Field/raid encounters begin and end in-place without an unnecessary separate battle mode; the physical Arena is a deliberate destination but reuses the same combat controller, movement, avatar/pet partnership, health, cooldowns, and animation language. | Approved product requirement. Context changes objective and rewards, not core combat feel. Prefer same connected map/server; any later need for a separate instance requires explanation and user approval. See GDD 9.0.2, Combat instructions, Roadmap Stages 13/17, and MAP_SPEC. |
| D-052 | Defer selectable player classes (Farmer/Raider/Battler) to a future post-launch update. | Approved correction. Do not include class selection, class bonuses, respec UI, or class-based unlocks in the initial release/MVP. The pet specializations Worker, Guardian, Raider, and Harvester remain part of the launch design. Revisit the old Level 10 class unlock when planning the post-launch update. |


| D-053 | Optimize the main user's Claude Code workflow for one $20/month Claude Pro plan, with one main Opus conversation and selective ordinary subagents; do not assume pooled quotas, a second subscription, API billing, or paid usage credits. | Approved operating constraint for the current main session. Earlier D-027 remains as a historical user-reported note and is not authority to assume additional usage is available. See root `CLAUDE.md` and `.claude/rules/single-chat-pro-adaptive-effort.md`. |
| D-054 | Use exactly one shared append-only timestamped work-history file, `CLAUDE_WORK_LOG.md`, for all meaningful changes across Claude sessions/collaborators. | Approved permanent documentation preference. Do not create a new CLAUDE/log file for every change. Existing subsystem `CLAUDE.md` files remain focused instructions; old `docs/changelog/` entries are retained as historical records. Use exact ISO-8601 timestamps with seconds and UTC offset. |
| D-055 | All Claude sessions must check the other Claude's latest work and active task before modifying the shared project. | Approved permanent collaboration requirement. Inspect `docs/ACTIVE_WORK.md`, `CLAUDE_WORK_LOG.md`, Git status/diffs/recent commits/remotes, and fetch remote refs when available; never overwrite another session's uncommitted or remote work. |
| D-056 | Use one main conversational Opus session; ordinary in-session subagents may assist internally, but Agent Teams and separate user-facing teammate chats are disabled by default. | Approved user interaction preference. All user-facing communication and approvals stay with the main conversation. |
| D-057 | Main-session effort should remain on adaptive automatic mode (`/effort auto`) rather than being pinned to a fixed effort setting. | Approved usage/quality preference. Supported models use adaptive reasoning within their defaults (currently Medium for Opus 5.5, Sonnet 5.5 and Haiku 5.5 on the Anthropic API). Choose subagents with role-appropriate model/effort profiles; do not claim the visible effort slider changes per turn. |
| D-058 | High-impact changes require explicit double-checking and evidence before being reported complete. | Approved permanent quality requirement. Re-read the relevant design/decision, preserve unchanged controls, test, inspect diffs/runtime behavior, use independent review when useful, and log results. |
| D-059 | **Ranked Arena matches run on a separate Ranked server**, not on the same server as Casual. Casual, Team and Custom matches stay in the physical Arena inside the connected world server. The in-world Arena keeps a Ranked queue pad that hands players off (teleport) to a Ranked server; they return to the world afterwards. | Approved by the user on 2026-12-14 ("Ranked should be on another server and not the same server as casual"). This is the approved exception to D-051's preference for the same server, for Ranked only. Implementation details (TeleportService/reserved servers, matchmaking, how player/pet health and cooldown state carry across the handoff, return flow) are Open and belong to the Arena stage, not Stage 1. Same combat controller and rules still apply. |
| D-060 | The map is surrounded by a **Wilds combat belt**: a band around the whole world set aside for fighting, filled with placeholder cover walls, ramps, low platforms and trees, closed by a boundary wall. Fight props were also added to the existing clearings and the south open field. | Approved by the user on 2026-12-14 ("The map should be surrounded with props like walls ramps trees where its specifically for people to fight"). Stage 1 greybox geometry only. Combat rules there (who may attack whom, whether it is open PvP, rewards) are Open and must stay consistent with the open-world skirmish rules (never Ranked, never Battle Rating). |
| D-061 | Base player walk speed raised from Roblox's default 16 to **24 studs/s** (StarterPlayer.CharacterWalkSpeed) so players get around the large map faster. | Approved by the user on 2026-12-14 ("Make a player movement faster"). Provisional value: final tuning belongs to Stage 12 (shared movement system), which must keep speed fair across devices and validate it on the server. Farm-to-market trips drop from about 12–18 s to about 8–12 s. |
| D-062 | **Stage 1 full-world greybox (v1.4) approved** as a working prototype. | Approved by the user on 2026-12-14 ("for now, it's a working prototype... I like it as the first thing"). Layout may still be revised in later stages; any change to map structure still needs user approval. |
| D-063 | Stage 2 and Stage 3 are built **in parallel**: the other collaborator builds Stage 2 (technical foundation and player data); this session builds Stage 3 (crop plots, seed, planting). | Approved by the user on 2026-12-14 ("stage three. now my friend will do stage two"). A user-approved exception to roadmap rule A1. Stage 3 codes against the interface in `docs/STAGE2_STAGE3_CONTRACT.md` and uses a temporary data adapter until Stage 2's profile system is merged. Each stage still needs its own testing and user approval. |
| D-064 | **World tone: light, cool fantasy.** Crops, animals, pets and the world are recognisable farm things with a fantasy twist (glow, crystal, ember, horns, markings, night-garden mood). The tone is cool and a bit mysterious, not cute, sparkly or pastel, and not full high fantasy. | Approved by the user on 2026-12-14 ("a little fantasy not too much... cool fantasy"). See GDD 1.1.1. Guides names and design notes now; final visuals are set in Presentation Stage P0. Placeholder names like "Carrot" can stay until then. |
| D-065 | **Crops use fantasy names** in the D-064 tone. The first crop, formerly the placeholder "Carrot", is now **Emberroot** in code (crop id `Emberroot`). | Approved by the user on 2026-12-14 ("yes use fantasy names for the crops"). Other launch crop names in GDD 4.1 are Provisional until Stage 5. |
| D-066 | Build **Stages 4–7** (growth; harvest, inventory, selling, seed shop; Player Level, XP and Welcome Boost; Crop Farm expansion) in this session now, **with placeholder economy and progression numbers**. | Approved by the user on 2026-12-14 ("do stages 4-7 but good. dont rush... yes for now have place holders for the economy"). All numbers live in one Config module and are Provisional: seed price, growth time, sell value, size/mutation odds, XP curve, rewards, boost effects, expansion tiers. Stage 2 remains with the other collaborator, so storage stays temporary until Stage 2 merges. Each stage still needs user approval. |
| D-067 | **Stages 3–7 approved** by the user (placeholder numbers stay provisional). | User, 2026-12-14: "yes aprove". |
| D-068 | **The main session finishes Stage 2** (technical foundation and player data), taking it over from the other collaborator, who has pushed no Stage 2 work. | User, 2026-12-14: "finish stage 2". The collaborator must pull before continuing any Stage 2 work, to avoid two data systems. Supersedes the split in D-063 for Stage 2. |
| D-069 | **Map change: one central hub in the middle of the map** combining the spawn plaza, the shops and services, the Selling Market and the Arena, **surrounded by a ring of player Crop Farm plots**. The Wilds combat belt stays the outer edge. | User, 2026-12-14: the central plaza "where there's all like the shops and like the arena should be combined with the market... in the middle of the map and it should be surrounded by... plots of land". Supersedes the Stage 1 placement of the Market Square (north), Service Row (south-west) and Arena district (south-east). Trade-off noted to the user: shorter farm-to-market trips mean less exposed cargo travel (GDD transport risk). |
| D-070 | Build **Stages 8 and 9** (pet eggs, hatching, collection, inventory; Worker pets and farming bonuses) now with placeholder pets and numbers. **Stop before Stage 10.** | User, 2026-12-14: "complete all stages through 9... do not do 10. do 8 and 9." Eggs cost in-game Coins only (no Robux); odds are shown in game. |
| D-071 | **Stage 8/9 placeholder values (provisional, change freely):** one Meadow Egg for 150 Coins, odds Dusk Rabbit 40% / Stoneshell Turtle 25% / Root Mole 20% / Ember Bee 11% / Lantern Fox 4%, shown on a board at the Egg / Pet Shop and in the pet panel. All five are Worker pets with one farming effect each (growth +10%, size +20%, +1-crop chance 25%, mutations +50%, sale value +10%). **3 pet slots** (GDD 6.7's slot model is still open), max 100 pets. Same-effect Workers stack with diminishing returns (100% / 50% / 25%…) and per-effect caps (growth 30%, size 50%, yield 50%, mutation 100%, sell 25%). Growth/size/mutation are fixed when a crop is planted, yield at harvest, sell at sale, so unequipping never changes an existing crop. | Main session, 2026-12-14, under D-066/D-070 (placeholders allowed). Needs user review before tuning or launch. |
| D-072 | **Map v2.1 (supersedes D-069's ring of 8 lots):** **16 players per server and 16 Crop Farm lots**, four per side, pushed out past an **open PvP field** (from 244 to 404 studs out from the centre, with cover walls, ramps, platforms and trees; combat rules still TBD, never Ranked). An outer road runs in front of the lots; four cross roads link it to the hub. The Wilds belt moves out to 560–630. **The Animal Farm district is removed for now**; the locked Animal Shop and Animal Merge stalls stay in the hub. Where the Animal Farm goes (an off-map area, a separate zone or its own instance) is decided before Stage 20. **Base walk speed 32** (was 24, D-061; provisional until the Stage 12 movement system). Max Players 16 is a Game Settings change the user makes. | User, 2026-12-14 (annotated map): Animal Farm "just delete it for now"; "more space from the center plaza so there is more PVP area"; "max 16 people"; "make players fast". Claude's note: the longer farm-to-hub trip across the PvP field brings back the transport risk that v2.0 had reduced, which fits the mission (combat grows out of farming). Watch new players getting ambushed on their first sale; a short new-player grace period may be needed. |


## Single main conversation and adaptive effort

See `.claude/rules/single-chat-pro-adaptive-effort.md` and `docs/WORK_COORDINATION.md`. The main user-facing conversation is Opus; use only ordinary in-session subagents where useful. Do not use Agent Teams by default. Keep the main effort in automatic mode (`/effort auto`) so adaptive reasoning responds to complexity. Verify actual model/effort status and do not claim the effort slider changes visibly per turn.

## Shared-session and high-impact verification rules

Before each task and before committing, inspect `CLAUDE_WORK_LOG.md`, `docs/ACTIVE_WORK.md`, Git status/diffs/recent commits/remotes, and remote updates when available to see what the other Claude has done. Never overwrite another session's uncommitted work. Important changes require an additional independent verification pass. All durable work history goes in the single root `CLAUDE_WORK_LOG.md`, with exact timestamps; do not create one log file per task.

## Stage 1 provisional map assumptions (Claude choices, pending user approval of the greybox)

Recorded 2026-12-14 by session S1-main-opus. These are labelled assumptions, not approved decisions; they become approved only if the user approves the Stage 1 greybox.

- **A-S1-01:** 8 players per server, so 8 Crop lots and 8 Animal lots (one each per player).
- **A-S1-02:** Crop lot 100×106 (60×60 starter; T1 = two 20×60 strips; T2 = 100×40); Animal lot 150×146 (90×80 starter; T1 = two 30×80; T2 = 150×60). Expansion tiers are footprints only; level/Coin gates remain open.
- **A-S1-03:** Animal Shop and the shared Animal Merge Station sit in the central Service Row (per MAP_SPEC D); each Animal plot also reserves a personal merge pad (per MAP_SPEC C). Both are labelled as such; which one is used is a later-stage decision.
- **A-S1-04 (revised v1.3):** Selling Market moved to a Market Square north of the crop district, beside the locked Animal Farm gate, with two mirrored counters. Every farm→market path crosses a contested approach and none passes through the safe plaza; trips are 12–18 s. This departs from the illustrative MAP_SPEC §3 diagram (market south of the Service Row), which the spec says is an example, not a mandated layout. Superseded: v1.2 south market + Market Road loop, where the shortest cargo path ran through the safe plaza.
- **A-S1-05:** Safe-zone footprints: plaza, Service Row, boulevard, arena forecourt, the two market-counter pockets (visual only).
