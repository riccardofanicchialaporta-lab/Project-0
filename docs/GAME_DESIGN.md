# NIGHTGARDEN — Master Game Design Document

**Document purpose:** Canonical, whole-game design reference for the Nightgarden Roblox project. This document describes the intended complete experience, including systems that are not yet implemented. It is not permission to build all systems immediately.

**Current development stage:** Stage 1 — rough map only. See `PROJECT_STATUS.md`.

**Design status labels**
- **Approved:** Explicitly selected by the user in the project conversation.
- **Planned:** Part of the intended game direction, but not yet implemented.
- **Provisional:** Suggested balancing value or implementation detail that needs testing/approval.
- **Open decision:** Must be decided before the relevant feature is implemented.

---

# 1. High concept and identity

Nightgarden is a multiplayer farming, animal-production, pet-collection, crop/animal-raiding, cooperative-defense, and skill-based battle game.

Players build a productive Crop Farm, later unlock an Animal Farm, collect specialist pets, protect their property, raid other players, and compete in solo and team battles. Permanent Player Levels, trait cards, battle ranks, milestones, and exclusive rewards provide launch progression. A selectable player-class system (Farmer/Raider/Battler) is reserved for a future post-launch update, not the initial release.

**Core identity:** Build your farms. Collect powerful pets. Protect what you grow. Raid other players. Fight with skill. Progress and customize your character.

## 1.1 Product mission — the defining design principle

**Nightgarden is a farming-and-collection world where combat naturally emerges from what players are doing. It is not a farming simulator with a disconnected Arena attached.**

The primary experience is the living world and its connected activities: growing and selling crops, producing and collecting animal goods, hatching and developing pets, expanding properties, visiting and helping friends, raiding and defending farms, carrying valuable resources, and progressing through levels and trait choices. These activities naturally create conflict, cooperation, risk, and reasons to improve.

The Arena is the organised destination for players who deliberately want formal Casual or Ranked competition. It is important, but it is one expression of the same combat system—not a separate game bolted onto a farming simulator. Open-world skirmishes, crop/animal raids, farm defense, and Arena matches must share the same underlying movement, player controls, player-and-pet combat partnership, health persistence, animation language, and readable combat rules. Their objectives, eligibility, and rewards can differ by context.

**Product test for every major feature:** Does it enrich the farming-and-collection world, make its economy or social relationships more meaningful, create interesting risk/reward, support pet/player progression, or make the shared world more fun? If a feature feels like an unrelated minigame, redesign it so it emerges naturally from the world or leave it out.

## 1.1.1 World tone — light, cool fantasy (Approved direction, D-064)

**Approved by the user on 2026-12-14.** Nightgarden is a real farming world with a **light fantasy** twist. The fantasy is cool, not cute: a bit mysterious, a bit dangerous, with confident shapes and a night-garden mood. It is not sparkly, pastel, overly sweet or babyish, and it is not full high fantasy either.

How this applies:
- **Crops** stay recognisable as farm crops, each with one fantasy twist: a glowing vein, an unusual colour, a crystal or ember detail, a strange shape. The existing mutations (Golden, Rainbow, Electric, Frozen) fit this direction; Rainbow should read as prismatic or striking, not cute.
- **Animals** stay recognisable farm animals with a fantasy edge: horns, armour-like plates, glowing eyes or markings, elemental hints. They are not cartoon-cute or plush-style.
- **Pets** follow the same rule, and can lean slightly further into fantasy because they fight.
- **World:** the moonlit or night-garden mood, lanterns, glowing plants and ancient stone fit. Avoid candy colours and fairy-tale cuteness.
- **Keep it light:** players should always see a farm first and the fantasy second. The game stays age-appropriate and readable, with no gore or horror.

During the functional-core phase this guides **names and design notes only**. Placeholder geometry and the working name "Carrot" stay as they are. Final fantasy crop/animal names, visuals and the style guide are set in Presentation Stage P0 (art direction), which must follow this section.

## 1.2 Design principles

1. Easy to understand in the first few minutes; meaningful depth over time.
2. The core identity is a connected farming-and-collection world. Raiding, defending, social play, resource transport, and Arena competition emerge from that world; the Arena is not a disconnected attachment or the game's sole focus.
3. Each system should connect to the shared economy and collection/progression loop.
4. Player skill must matter in combat and defense; higher stats should not guarantee victory.
5. The first 10 minutes should be rewarding, with a one-time new-player boost.
6. Raiding should be exciting and risky, but rules must be clear and counterplay must exist.
7. Valuable purchases and permanent progression must be protected from accidental or opaque loss.
8. Build and test functionality before spending ForgeGUI credits on presentation.
9. Keep the first playable release small; expand only after the core loops are fun and stable.
10. Movement should be expressive and skill-based, useful in ordinary traversal, raids, defense, and Arena combat while remaining readable and fair across devices.
11. Combat should connect the economy and social systems: raiding is objective-based theft, exposed cargo can create non-ranked field skirmishes, and the Arena provides deliberate formal competition.
12. Use one shared player-and-pet combat language across contexts so players learn one system and apply it in different situations.

# 2. Main game loops

## 2.0 The core loop — one loop, simple enough for anyone (D-077)

> **Plant → Harvest → Sell → Upgrade → plant something better.**

In a player's words: *"I grow crops, sell them, and use the Coins to get pets and a bigger farm, so I can grow better crops."*

This is **the** core loop. Everything else is an optional layer that feeds it, and a new player can ignore every layer and still have fun:

| Layer | How it plugs into the core loop | When a player meets it |
|---|---|---|
| Pets | An upgrade: they make the farm better | After the first sales |
| Farm expansion | An upgrade: more soil | Once they have the Level and Coins |
| Raiding and defending | Another way to get crops, and a reason to protect yours | After the farm loop is familiar |
| Animal Farm | The same loop with animals: raise → collect → sell → upgrade | Later unlock |
| Arena | A place to test the pets and skills the farm paid for | Optional, any time |

**Rules for every stage:**
1. A brand-new player understands the loop **within one minute**, without reading a wall of text.
2. The screen always shows **one** next step, in plain words.
3. Introduce **one new thing at a time**. Hide or lock the rest until it matters.
4. A new feature must feed one of the four steps. If it needs its own explanation of why it exists, simplify it or leave it out.
5. **Test:** someone who has never seen the game plays for five minutes with no help, then says what the game is in one sentence. If they cannot, the stage is not clear enough.

Sections 2.1–2.4 describe the detail of each layer. They are not four equal loops for a new player to learn.

## 2.1 Crop Farm loop

Buy seeds → plant → grow → harvest → sell → reinvest in seeds, upgrades, pets, and farm capacity. Worker and Harvester pets add specialization and convenience. Mutations and crop sizes create collection and value variation.

## 2.2 Animal Farm loop

Acquire animals → place in pens → animals produce goods over time → collect and sell goods → buy/merge animals → improve production and defenses. Animal Farm adds a distinct production-and-merging loop rather than copying the Crop Farm.

## 2.3 Raiding loop

Find an eligible online farm → enter → select an eligible mature crop or animal → capture/steal it → carry it out → escape successfully to transfer ownership. Defenders can intervene personally or empower their Guardian pets remotely. Optional outside helpers may join if the owner has enabled assistance.

## 2.4 Battle loop

Choose Casual or Ranked → select mode and team → select battle pet/loadout → fight in real time → earn coins, XP, tokens, crates, milestones, or rank points depending on mode and result.

# 3. World, map, and property structure

## 3.1 Map scope

**Stage 1 must build a greybox/rough map only.** The map should be compact and readable, not a huge open world.

Reserve space for:
- Central spawn and social plaza.
- Individual Crop Farm plots.
- A future Animal Farm zone or unlockable entrance/plot area.
- Seed shop.
- Egg/pet shop.
- Animal shop (can remain a placeholder/locked location in Stage 1).
- Selling area.
- Pet collection/equipment area.
- Animal Merge station area.
- Battle Arena and team queue area.
- Roads, paths, signs, and safe navigation between locations.
- A clear farm-to-selling route with room for future exposed-resource open-world skirmishes.
- Sufficient open traversal space, broad paths, and room for future ramps/low obstacles so the shared movement kit can be used without redesigning the map. The greybox should reserve space only; do not build a movement tutorial or implement movement abilities during Stage 1.
- Clearly delineated safe-zone footprints around spawn and essential service/shop areas; exact boundaries are provisional.
- Space for future tutorial/onboarding and notification UI.

The user's supplied screenshot is a visual/gameplay reference for animal production pens, production drops, collection, Buy 1/5/25 pads, Auto Collect, and a Merge station. It is inspiration only; do not copy the screenshot or another game's layout/assets.

## 3.2 Multiple farms

**Planned:** Players begin with a Crop Farm. A later Player Level milestone unlocks a separate Animal Farm. Level 25 was suggested as an example, but is **provisional** and must be approved before implementation.

Each farm has its own function, layout, production state, upgrade path, and raid/defense eligibility. A farm-selection interface may let players switch between properties.

## 3.3 Farm expansion and capacity progression

**Approved direction:** Players begin with a small-to-normal-sized Crop Farm rather than a huge property. As they gain Player Levels and earn Coins, they can purchase permanent farm expansions. Expansion eligibility requires both the relevant level threshold and the required in-game Coin payment. Level alone does not automatically grant the land; Coins alone cannot bypass the level requirement.

Crop Farm expansions should visibly add usable land and more planting capacity, such as additional crop plots and room for future farm equipment or production stations. Expansion should feel like a meaningful progression reward and give players a reason to reinvest their farming income.

The later-unlocked Animal Farm has its own expansion path. Animal Farm expansions should add more usable space, animal pens, animal capacity, and room for additional production/collection stations. Players should be able to grow from a modest starter animal property into a substantially larger animal operation.

Expansion rules: 
- Crop Farm and Animal Farm expansion progress are tracked separately.
- Each expansion tier has a minimum Player Level and a Coin price. Both requirements must be met.
- Purchasing an expansion permanently unlocks the associated land/capacity for that property.
- Expansion tiers should be visible before purchase, with the level requirement, Coin cost, and added capacity clearly shown.
- Farm expansion is purchased with earned in-game Coins; no Robux requirement is part of this design decision.
- Expansions must preserve existing crops, animals, decorations, and farm data. They must not reset or delete existing property contents.
- The owner controls expansion purchases by default. Invited friends/managers must not spend the owner's Coins or purchase expansions unless the owner has explicitly granted that permission.
- Farm expansions may add room for more planting plots, animal pens, storage, and production stations. Additional pet-equipment slots or worker limits are separate balance decisions and must not be silently bundled into land purchases.

**Provisional:** Exact starting dimensions, number of expansion tiers, level thresholds, Coin prices, plot/pen additions, storage increases, and whether expansions unlock in fixed order or allow a choice. These values must be designed and playtested before implementation.

**Stage 1 map impact:** The greybox must reserve expansion footprints around the starting Crop Farm and the future Animal Farm. Use visible placeholder boundaries/locked expansion sections so the initial layout can grow without relocating the central plaza, shops, selling area, or Arena. Do not implement purchase logic or unlocks during Stage 1.

# 4. Crop Farm

## 4.1 Basic farming

Players buy seeds, plant them in available plots, wait for growth, harvest mature crops, and sell produce for Coins. Each crop should have a seed price, growth duration, selling value, crop category, possible size, and mutation possibilities.

Initial release target: approximately four or five crop types. This is a scope target, not a requirement to generate a large content catalogue before the loop works.

**Crop names use fantasy names (Approved, D-065), in the light, cool fantasy tone of 1.1.1.** Each name hints at a real crop plus one fantasy twist. **Emberroot** (Basic, an ember-glowing root) is the first crop and is implemented in Stage 3. The rest of the launch set below is **Provisional**: names and categories may change when the crops are designed in Stage 5.

| Name | Category | Idea |
|---|---|---|
| Emberroot | Basic | Root vegetable with a faint ember glow (implemented) |
| Duskgrain | Basic | Dark wheat that shimmers at night |
| Thornberry | Fruit | Berries on a spiny, armoured bush |
| Stormgourd | Rare | Heavy gourd with crackling blue veins |
| Voidbloom | Special | Black flower with a glowing core |

## 4.2 Crop categories

Initial conceptual categories:
- Basic: inexpensive and fast-growing.
- Fruit: higher value and potentially multi-harvest in a later update.
- Rare: longer growth and higher value.
- Special: unusual properties, uses, or mutations.

## 4.3 Crop sizes

Small, Normal, Large, Giant, and Colossal are proposed size bands. Larger crops should be visually impressive and worth more. Worker pets and crop type can influence size. Exact probabilities and multipliers are provisional.

## 4.4 Mutations

Initial concepts: Golden, Rainbow, Electric, and Frozen. Mutations alter visuals and value; some can be affected by weather or Worker pets. Exact odds and effects are provisional. Paid random outcomes must not be added without reviewing current Roblox requirements and restrictions.

## 4.5 Growth and offline progress

Crop growth should use server-controlled timestamps and continue while the player is offline, subject to a configured cap. Offline growth must not allow client time manipulation or duplicate harvests.

# 5. Animal Farm

## 5.1 Core loop

Players acquire animals and place them in production pens. Animals periodically create collectible products. Players collect and sell products, purchase more animals, and merge matching animals into higher tiers.

Conceptual animals/products:
- Chicken → eggs.
- Cow → milk.
- Sheep → wool.
- Bee → honey.
- Duck → feathers.

Each animal may have rarity, tier, production interval, product type/value, capacity, and visual variant. Exact animal roster and numerical values are provisional.

## 5.2 Production and collection

Animal products appear at designated collection points. Players manually collect them or use eligible automation once unlocked. Offline production may be allowed with an explicit cap and storage limit; exact offline rules are provisional.

## 5.3 Animal merging

A Merge station combines matching animals into a stronger/higher-tier animal. Three identical animals of the same tier → one next-tier animal was proposed as a starting rule; this is provisional until tested. Show the resulting animal and cost before confirmation. Favourite/locked animals must not be consumed accidentally.

## 5.4 Animal theft

**Approved direction:** Unlike an earlier proposal that protected the animals and allowed only product theft, the intended Animal Farm raid can steal the actual animal. The raider captures an eligible animal and must physically extract it from the farm. If the raider escapes successfully, ownership permanently transfers. If stopped before successful extraction, the animal returns to its owner.

This is intentionally high stakes and should motivate investment in defense. Add clear warnings, counterplay, eligibility rules, protection/cooldowns, and safe handling of disconnects. Exact maximum losses and cooldowns are provisional. Beginner farms and offline farms should be protected.

**Open decision:** Whether animals directly purchased with Robux are exempt from permanent theft has not been explicitly decided. Do not implement this edge case without user approval and a policy review.

# 6. Pets

Pets are meaningful gameplay units, not only cosmetic followers. Four specializations are planned.

## 6.1 Worker pets

Improve Crop Farm production. Concept examples:
- Bee: mutation chance.
- Rabbit: crop growth speed.
- Turtle: crop size.
- Mole: harvest quantity.
- Fox: selling value.

## 6.2 Guardian pets

Protect farms during raids. They can patrol/detect intruders, approach or interrupt thieves, and use defensive behavior. The owner can also activate defensive abilities remotely to empower the Guardian pet.

## 6.3 Raider pets

Assist the owner when raiding: faster capture interaction, improved carrying, distraction/decoy, or escape assistance. These are candidate abilities; ensure counterplay and do not guarantee success.

## 6.4 Harvester pets

A rare specialist that automates harvesting mature crops. The player can use a Harvest All interaction and/or online automatic collection. Harvester pets should unlock later and have guaranteed direct acquisition routes using earnable currency and/or a clearly disclosed Robux purchase; random paid acquisition is not required.

Initial ideas: +5% selling value on eligible pet-harvested goods; one active Harvester bonus per player; no offline automatic harvesting; stop when storage is full; respect locked/favourited crops. These values/rules are provisional. Extending the same collection system to Animal Farm goods is a planned possibility, not yet finalized.

## 6.5 Rarity, duplicate merging, and pet progression

Concept rarity tiers: Common, Uncommon, Rare, Epic, Legendary, Mythical. Higher tiers may have stronger or more unusual abilities, but lower-tier pets should remain useful. Pets may earn XP through their activities; advanced evolution can come later.

### 6.5.1 Duplicate pet merging

**Approved direction:** Players can merge duplicate copies of the same pet species to level up one chosen copy. This is a separate system from merging production animals in the Animal Farm: pet merging improves a companion's level and abilities, while Animal Farm merging creates higher-tier production animals.

- Pet levels run from Level 1 to Level 15.
- Merging duplicate copies of the same pet raises the selected pet by one level, subject to the merge recipe and eligibility checks.
- Each level provides a small, incremental improvement to the pet's relevant role-specific performance or ability. A Worker pet should improve its farming specialization; a Guardian its defensive specialization; a Raider its raiding specialization; and a Harvester its collection specialization. Do not apply a blanket boost to every statistic.
- Level 15 is the maximum pet level.
- At Level 15, the owner is shown three special-ability choices designed for that pet. The owner selects exactly one.
- The selected Level 15 special ability is permanent for that pet. The choice cannot be rerolled or changed after confirmation.
- Show a clear preview of all three abilities and require explicit confirmation before the permanent selection.
- Duplicate pets consumed by a merge are removed only after server validation and successful transaction processing.
- Favourite/locked pets, equipped pets, pets currently assigned to a raid/defense/battle, and pets otherwise protected by an active state must not be consumed accidentally.
- Preserve the selected pet's ownership and identity through the merge. Prevent duplicate grants, partial merges, and item loss if a transaction fails.

**Provisional/open:** Exact duplicate count or merge recipe per pet level, whether copies must have matching rarity/variant, the incremental bonus at each level, Level 15 ability options for each pet, and any merge cost. These values must be tuned and approved before implementation. Do not assume a pet merge uses the same recipe as Animal Farm animal merging.

### 6.5.2 Pet levels are separate from Player Levels

Pet Level (1–15) is individual to each pet. Player Level remains the player's permanent overall progression. Player trait-card choices at Player Level milestones are a separate system from a pet's Level 15 special-ability choice. There is no Rebirth system.

## 6.6 Anonymous Raider pet

A rare Phantom Fox (working name) can anonymize a Raider's identity in public raid notifications/history. The defender still receives a clear attack warning. The raider remains physically visible/detectable; the ability does not make them invisible or immune to Guardians. The server retains true identity for moderation and anti-cheat. Cooldown and rarity are configurable.

## 6.7 Pet slots

**Approved (D-073, 2026-12-15):** a player can have **4 pets out at once**, and the cap is **shared by every role** (Worker, Guardian, Raider, Harvester): there are no role-specific slots. **One extra slot can be bought with Robux** (5 at most; the purchase is built in Stage 24 with the rest of monetization). Players can **swap any pet at any time**, with no equip cooldown. Whether Harvester pets ever get extra slots of their own is still open.

*Superseded suggestion:* three initial slots (two general/farming specialists and one defense/raiding specialist).

# 7. Raiding and farm defense

## 7.1 Availability

**Approved:** Raiding is available at any time. There is no mandatory night-only raid phase. Visual day/night ambience may exist, but does not gate raids.

## 7.2 Crop raids

A raider can target eligible fully grown crops. The raider begins a capture interaction and must carry the crop out. On successful extraction, the mature plant is permanently removed from the defender's farm and ownership/value transfers according to the raid rules. If stopped before extraction, the crop is returned.

## 7.3 Animal raids

The target can be an eligible animal. The raider captures and extracts it. On successful escape, animal ownership permanently transfers; otherwise it returns. This loss is intentional to make animal defense meaningful.

## 7.4 Limits and protection

Earlier balancing examples included attacker cooldown around 5 minutes, post-theft farm protection around 10 minutes, one successful theft per protection window, online farms only, and temporary beginner protection. These are **provisional values**, not locked numbers. The final rules must avoid repeated harassment and protect new players.

## 7.5 Notifications and anonymity

Normal raid notifications identify the attacker, e.g. "Player123 is attempting to raid your farm." Phantom Fox can replace the public identity with "An unknown raider is attempting to raid your farm." The defender is always told a raid is happening. Keep private server moderation records accurate.

## 7.6 Owner-controlled defense choices

When the owner's farm is attacked, the owner chooses one of two primary responses:

**Option A — Fight personally:** The owner enters the fight and personally fights the raider alongside their best equipped Guardian pet(s). The owner uses movement, attacks, dodges, and defensive/pet abilities.

**Option B — Remote defense:** The owner stays remote and activates defensive abilities that temporarily increase the Guardian pet(s)' chance/effectiveness of stopping the raider. The owner is supporting the pet defense, not receiving an automatic guaranteed win.

The owner must not be penalized for intervening. Active owner defense should be more effective than relying on unattended automatic pets. Automatic Guardian defense alone should have a comparatively low chance of stopping a raid; high-quality pets still have a meaningful chance, never a guarantee.

## 7.7 External player assistance

**Planned optional feature:** Other players may be allowed to help defend someone else's farm. This is separate from the owner's own choice. The owner should be able to control whether assistance is enabled/requested. Limit helpers per raid to avoid overwhelming attackers. Successful helpers may receive Defender XP and game-funded rewards. Exact mechanics and rewards remain provisional.

# 8. Friends and farm access

**Approved direction:** Players can invite friends to their existing farm and remove/revoke access at any time. This is not a requirement to replace each player's personal farm with a shared farm.

Simple permission roles are proposed:
- Owner: full control.
- Manager: specified management/invitation privileges.
- Helper: plant, harvest, collect permitted products, and assist defense.
- Visitor: view/visit and optionally assist in permitted defense activities.

Visitors/helpers must not be able to transfer ownership, remove/sell the owner's animals, spend the owner's personal currency, change permissions, or take protected items. The server validates every permission.

A separate dedicated co-op/shared farm may be considered later. The first social implementation should prioritize inviting friends into an existing farm. A four-member cap was only a suggestion and is not locked.

# 9. Battles and combat

## 9.0 One combat system, three gameplay contexts

**Design goal:** Fighting must feel like a natural extension of farming, raiding, transporting goods, and pet collection—not a disconnected minigame. Use one shared combat language, movement kit, health model, pet-partner model, and readable animation style across the game. The context changes the objective, eligibility, and rewards; it should not feel like the player is learning a completely different combat system each time.

The three main combat contexts are:

1. **Raid / farm-defense combat:** An objective-based encounter attached to a crop or animal theft. The raider is trying to capture and extract a specific asset; the defender is trying to interrupt the capture or stop the raider escaping. The encounter should be resolved by the raid objective, not simply by forcing every player to fight until a health bar reaches zero.
2. **Open-world skirmishes:** Non-ranked, spontaneous fights in exposed parts of the shared world. A key intended case is a player transporting harvested or stolen resource bundles toward a seller. The exposed carrier can be attacked and must decide whether to fight, evade, or reach a safe service area. Open-world skirmishes never alter Battle Rating.
3. **Arena matches:** Deliberate, formal Casual or Ranked matches entered through the Arena. Ranked always requires explicit opt-in. The Arena is where players go for structured competition, team matchmaking, rank progression, and battle-specific rewards.

### Consistent flow between systems

- Farming creates valuable crops and animal products.
- Carrying an exposed valuable bundle creates risk on designated contested routes.
- Raiding creates an objective-based fight around capturing and extracting crops or animals.
- Farm owners can personally intervene, empower Guardian pets remotely, or permit outside helpers.
- Players who want an organized contest deliberately enter the Arena and choose Casual or Ranked.
- Battle rewards feed into the wider game through Coins, Battle Tokens, XP, exclusive rewards, and lifetime win milestones.

Do not make fighting mandatory for every farming action. Do not force a player into Ranked because of an open-world attack or raid. Preserve protected/safe areas and make combat eligibility understandable before a fight begins.

## 9.0.1 Recommended player-and-pet combat partnership

The avatar is the primary player-controlled fighter. The selected Battle Pet is an active combat partner, not merely a cosmetic follower and not an autonomous unit that wins the fight by itself.

Recommended prototype structure:
- The player directly controls movement, basic attacks, dodges, blocks/counters, target positioning, and timing.
- The selected Battle Pet follows and repositions intelligently around its owner and the current target.
- The pet provides a small, readable assist action when appropriate and has one signature ability that the player deliberately activates.
- Pet abilities should provide different tactical roles—damage, interruption, protection, mobility, control, or support—not all simply add more damage.
- Pet AI must be predictable and readable. It should not constantly attack off-screen, steal control from the player, or create unavoidable chain-stuns.
- Pet health, cooldown, and recovery state persist according to Section 9.12–9.13.

### 9.0.2 Seamless battle integration — mandatory product requirement

Battles must feel like a natural continuation of ordinary Nightgarden gameplay, not a separate minigame pasted onto the farming world. This is a core product requirement, not merely an animation preference.

**World-to-combat continuity:**
- In a raid, defense, or eligible open-world skirmish, combat begins in the world where the encounter happens. Do not send players through a separate battle menu, loading screen, or unrelated match instance just to start a field fight.
- The player should flow from normal locomotion into combat without an abrupt mode change: running with a crop bundle, spotting a threat, turning/dodging, attacking, blocking, commanding the pet, and returning to the objective should use the same controls and character/pet state.
- Preserve the player's position, direction, current health, pet health, ability cooldowns, movement state where appropriate, and carried objective through combat transitions. Do not magically heal, reset, unequip, or respawn the combat partner when an encounter starts or ends.
- When the encounter resolves, return control naturally to the world. The player should be able to resume escaping, selling, harvesting, defending, or moving without an unnecessary scene transition.
- Use small, contextual feedback (threat alert, target/cargo indicator, health display, objective status) rather than replacing the entire screen with a disconnected combat interface.
- Combat should emerge from meaningful world activity: defending a farm, intercepting a thief, protecting exposed cargo, helping a friend, or responding to an eligible challenge. Do not make every player freely attackable everywhere; preserve the approved eligibility and safe-zone rules.

**Arena continuity:**
- The Arena remains a deliberate destination in the same connected Nightgarden experience. Players physically visit or interact with the Arena entrance/board and explicitly choose Casual or Ranked.
- The Arena is a formal ruleset and matchmaking space, but it uses the same avatar controller, movement kit, attack/block/dodge actions, Battle Pet partnership, animation language, health model, and cooldown rules as field combat. It must not feel like an entirely different combat game.
- Keep the transition into an Arena match short and legible: loadout/health check, opponent/team confirmation, brief ready countdown, then the match. Avoid unnecessary loading screens or teleporting to a separate Roblox experience. Casual, Team and Custom matches use the arena space within the current connected map/server. **Ranked matches run on a separate Ranked server (D-059, approved 2026-12-14)**, reached from the in-world Arena's Ranked queue with a short handoff and a return to the world afterwards.
- For the Ranked server, and if any other separate server or instance later proves necessary for matchmaking, exploit prevention, or performance, preserve player/pet state and make the transition brief and coherent. Claude must explain the trade-off and obtain user approval before changing the connected-world design.
- Match boundaries, scoring, timers, team composition, and Ranked rules may differ from field combat; the underlying combat feel and controls must remain consistent. Only explicitly selected Arena Ranked matches change Battle Rating.

**Acceptance criteria:**
1. A player can move from ordinary traversal into an eligible field fight without a loading screen or separate battle-mode transition.
2. A raid fight remains focused on capture/extraction versus interruption, and the world objective continues to matter during combat.
3. When the fight ends, the player returns to the same world activity with health, pet health, cooldowns, and cargo handled according to the persistent-state rules.
4. Arena matches are deliberately entered, physically integrated into the world where practical, and use the same combat controller and presentation.
5. The same action language is usable on PC, touch, and controller.
6. Playtests confirm that combat feels like part of the farming/collection world rather than a disconnected arena minigame.

**Prototype candidate — Pet Link:** After a well-timed dodge, block/counter, or clean attack sequence, a brief opportunity may open for the player to command a coordinated pet assist. The exact timing window, whether it uses a small meter or a simple timing window, and each pet's link move are **provisional**. Test this in a small prototype before approving it as a permanent system. The goal is to make the player and pet feel like a team and reward execution, not add another complicated progression bar.

## 9.1 Purpose

Players fight to earn Battle Tokens, coins, XP, exclusive eggs/seeds/cosmetics/titles, win milestones, and competitive rank. Some rewards should be battle-exclusive so farming alone is not the most efficient route to every reward.

## 9.1 Purpose

Players fight to earn Battle Tokens, coins, XP, exclusive eggs/seeds/cosmetics/titles, win milestones, and competitive rank. Some rewards should be battle-exclusive so farming alone is not the most efficient route to every reward.

## 9.2 Player choice: Casual or Ranked

When opening the Arena, the player explicitly chooses:
- **Casual:** practice/fun; no Battle Rating gained or lost. May still provide modest participation rewards, subject to anti-farming rules.
- **Ranked:** competitive match; Battle Rating can increase or decrease, with rank-based rewards.

Never place a player into Ranked without an explicit choice.

## 9.3 Match formats

Planned formats:
- 1v1.
- 2v2.
- 3v3.
- Uneven custom/challenge formats: 2v1, 3v1, 3v2.

A highly skilled player should have a chance to beat multiple opponents. Uneven matches should not automatically be treated as fair standard ranked matches. Use custom challenges or a separately balanced ruleset, clear player consent, adjusted rewards, and matchmaking safeguards.

## 9.4 Arena combat mechanism

**Approved direction:** Formal Casual and Ranked fights take place in the dedicated Battle Arena. Players must deliberately enter the Arena and choose Casual or Ranked; a player must never be placed into Ranked automatically.

The intended combat concept is real-time action: the player controls their Roblox avatar and fights alongside their selected battle pet. The avatar provides direct player skill expression; the pet contributes its own style and special ability.

### Shared movement kit

**Approved direction:** Give all players a distinctive movement kit that makes traversal and combat more expressive. The same core movement should work in the shared world, during raids/defense, and in Arena matches. Movement is part of the skill ceiling, not just cosmetic flair.

Core moves:
- **Double jump:** One additional jump while airborne; the extra jump refreshes after landing.
- **Directional side jump / air dash:** A short left/right burst in the air to evade, reposition, or change attack angle.
- **Forward dash-jump:** A forward burst combined with a jump to close distance, escape, or cross gaps. It should share the same underlying air-dash charge/cooldown as the side jump rather than becoming an unlimited extra dash.
- **Ground slide:** A short, momentum-based slide while moving on the ground. It can help evade attacks and pass beneath suitable low obstacles; slopes may naturally extend or alter momentum if that proves reliable.
- **Flip:** A forward, backward, or side flip animation can accompany a double jump or directional air maneuver. Treat the flip primarily as a readable movement animation/variation, not a separate source of damage or prolonged invulnerability.

Keep the system understandable: double jump, one directional air-mobility action, and one grounded slide. Do not add a large stamina system in the first prototype unless testing demonstrates that cooldowns alone cannot prevent ability spam. Dash/slide cooldowns, distances, slide duration, air control, jump strength, and flip variants are provisional and must be tuned in a playable prototype.

Movement abilities should create opportunities through timing, momentum, positioning, and evasive movement. They must not grant long or unconditional invulnerability. Any brief dodge-protection window, if needed after testing, must be short, clearly communicated, and server-validated. Attacks should have readable tells and opportunities to punish predictable movement.

Baseline movement moves should be available to all players early; do not lock basic double jump, side jump/dash, or slide behind a paid product or high level. Future player classes (post-launch only) and launch trait cards may offer modest movement-related specializations, but they must respect strict caps so no player becomes impossible to catch or hit.

### Combat actions

Keep the first prototype understandable and responsive. Core action set:
- **Basic attack string:** A short, readable combo that can be interrupted or avoided; avoid long automatic combo-locks.
- **Dodge / evade:** Use the shared dash, side jump, or slide to avoid attacks and reposition.
- **Block / timed counter:** A defensive action with a timing reward; avoid indefinite blocking.
- **Pet command:** Deliberately activate the selected pet's signature ability.
- **Position and target:** Choose spacing, approach angle, target, and when to disengage.
- **Double jump and flips:** Use the shared movement kit; flips are primarily animation/readability, not free damage or long invulnerability.

Design readable controls for PC, mobile, and controller/console. Mobile needs clear, accessible action buttons; controller layouts must not require awkward simultaneous inputs. Test the same movement and combat language in open-world skirmishes, raid pursuit/defense, Casual Arena, Ranked Arena, and team modes. Winning should depend on timing, positioning, target choice, movement mastery, cooldown management, teamwork, and skill—not simply pet rarity or spending.

### Combat objectives by context

| Context | Attacker's objective | Defender's objective | Competitive consequence |
|---|---|---|---|
| Crop/animal raid | Capture an eligible crop/animal and extract it successfully | Interrupt capture or stop extraction so the asset returns | Raid outcome only; no Battle Rating change |
| Exposed cargo skirmish | Intercept an eligible exposed carrier or defend your own cargo | Escape to a safe service area or defeat/disengage the attacker | Open-world outcome only; no Battle Rating change |
| Arena Casual | Win the agreed match format | Win the agreed match format | No Battle Rating change |
| Arena Ranked | Win the agreed ranked match format | Win the agreed ranked match format | Battle Rating changes by opponent rating |

Raid fights are objective-based: the attacker does not win merely by damaging the owner, and the defender does not need to permanently defeat every enemy if they can interrupt the theft or stop extraction. Arena fights use the Arena match's explicit win condition. Open-world skirmishes use the exposed-cargo/encounter objective and never silently become ranked.

### 9.4.1 Combat presentation and animation style

**Approved direction:** Combat should feel stylized, smooth, responsive, and game-like rather than realistic, heavy, or physics-driven. The player should feel in control of their movement and attacks. Do not aim for realistic body simulation or constant ragdoll physics.

Presentation requirements:
- Use clean, readable animation transitions and responsive input-to-animation timing.
- Use stylized anticipation, active attack windows, and recovery so attacks feel impactful but remain readable and counterable.
- Blend locomotion and action states where appropriate (idle, walk/run, jump/fall/land, dash, slide, attacks, block/counter, hit reaction, stun, and defeat).
- Use controlled visual feedback such as brief hit-stop, restrained camera shake, clear VFX, and well-timed sound; do not obscure combat readability.
- Prefer authored animation and deliberate knockback over unpredictable physics impulses. Ragdoll may be reserved for an occasional stylized finishing/defeat effect only if it tests well.
- The avatar and selected battle pet should have coordinated but distinct animation states. Pet attacks must have clear tells, hit windows, and recovery.
- Support the shared movement kit: double jump, directional side jump/air dash, forward dash-jump, ground slide, and flips as aerial-move animations.
- Preserve the same visual language in open-world skirmishes, raid/defense encounters, and Arena matches.
- Test timing, animation readability, and control responsiveness on PC, mobile, and controller. Do not claim the combat feel is complete based only on script tests; it must be playtested.

**Technical direction:** Prefer Roblox-native Animator/AnimationTrack workflows and native animation assets for gameplay. External modeling/animation tools are optional content-production helpers, not a requirement for the core combat controller. Keep hit validation and combat outcomes server-authoritative while presenting responsive animations locally.

### 9.4.2 Combat reference: Chess Battlegrounds (inspiration, not a template)

The user identified Roblox's **[STOCKFISH] Chess Battlegrounds** by LocoStudios as a reference for both responsive battleground-combat feel and the way battles should integrate smoothly into play. The user specifically wants Nightgarden to learn the feeling of battles flowing naturally out of the experience, rather than feeling like a disconnected minigame. The public Roblox experience description lists a compact action set: primary punch, Ultimate Mode, block, dash, and a dash/evasive recovery input while ragdolled. The listing also states that the experience is playable on PC, console, and mobile. This verifies the published controls and device statement; it does not independently prove the game's internal architecture or subjective seamlessness. The requested seamless integration is the user's gameplay observation and product direction.

**What Nightgarden should learn from the reference:**
- A small, understandable set of actions that players can use quickly without studying a complicated control scheme.
- Responsive transitions between attacking, blocking, dashing, being hit/knocked down, and recovering.
- Defensive counterplay: players should have a meaningful response to pressure rather than being trapped in long unavoidable hit sequences.
- A high-energy battleground rhythm that is readable in both solo and group fights.
- Controls that can be mapped consistently to keyboard/mouse, touch, and controller.
- Battles that flow directly out of normal movement and world activity, with no unnecessary mode switch for field encounters; formal Arena matches are deliberately entered but still use the same core combat system.
- A powerful special/ultimate moment can be explored, but it must fit Nightgarden’s player-and-pet partnership and must not add clutter or overpower ordinary combat. This is a prototype option, not yet an approved mechanic.

**How Nightgarden must make it its own:**
- Keep Nightgarden’s smooth, stylized arcade direction and its shared player-avatar + Battle Pet partnership.
- Use Nightgarden’s own movement kit (double jump, directional side jump/air dash, forward dash-jump, slide, and flips) as the foundation for evasion and positioning.
- The player remains the primary fighter; the selected pet contributes readable support and one player-activated signature ability.
- Keep a concise core action set: basic attack/combo, block or timed counter, dodge/dash, and pet ability. Any ultimate meter, ragdoll escape, or additional action must be prototyped and approved before becoming permanent.
- Preserve the same combat language across crop/animal raids, exposed-cargo skirmishes, and deliberate Arena Casual/Ranked matches. The objective and consequences change by context, not the underlying controls.
- Keep combat accessible on PC, mobile, and controller. Do not copy Chess Battlegrounds’ chess theme, branding, characters, animations, maps, assets, interface, code, or distinctive move designs. Take inspiration from the broad interaction principles only.

**Prototype acceptance tests:**
1. A player can move directly from locomotion into an attack, block, dash/dodge, jump, slide, or recovery without awkward state-locks.
2. Inputs feel responsive under ordinary network conditions; server validation still determines hits and outcomes.
3. Players can escape or counter pressure through timing and movement; no long unavoidable stun-lock chains.
4. Pet support complements the avatar instead of fighting for control or filling the screen with unreadable effects.
5. The same core actions work in a raid encounter and an Arena duel.
6. PC, mobile, and controller users have equivalent access to the important actions.
7. The user reviews playable footage before the combat style is considered approved.

**Reference link:** https://www.roblox.com/games/99178169007202/Chess-Battlegrounds (current listing title may appear as “[STOCKFISH] Chess Battlegrounds”).

## 9.5 Open-world skirmishes outside the Arena

**Approved direction:** Players can encounter non-ranked combat outside the Arena. A key example is a player carrying a harvested or stolen resource bundle toward a seller; another player may attack them in an exposed part of the world, creating a spontaneous field skirmish. Combat can also occur during active raids and pursuit.

Open-world skirmishes are not Ranked matches: they do not change Battle Rating, do not count as Arena Ranked wins, and do not award Ranked league points. Their consequences come from the raid/transport objective and the applicable genuinely rare defeat-drop rules.

**Recommended fairness rule, pending final approval:** Make exposed resource carriers and active raiders visibly eligible targets in designated contested routes/areas. Protect the central spawn, essential shops, selling interaction area, and other clearly marked safe zones. Players who are simply walking around with no exposed cargo should not be freely attackable everywhere by default; this would make ordinary farming and navigation frustrating. The exact safe-zone boundaries and whether to offer optional consensual duels outside the Arena remain open decisions.

A player under attack should receive clear feedback and be able to understand why they are vulnerable. Do not allow attacks inside protected service interactions or make safe-zone exits ambiguous. The Arena remains the only place to queue for formal Casual or Ranked matchmaking.

## 9.6 Team coordination

For team modes, players coordinate target selection, defensive abilities, pet roles, and timing. Teams should have readable teammate indicators and clear team health/status UI. Uneven challenges should emphasize the stronger side's skill and the outnumbered player's ability to use positioning/cooldowns.

## 9.7 Battle rewards

Wins: participation coins + victory bonus + more Battle Tokens + Player XP + pet XP + Victory Crate (where eligible) + positive rank points in Ranked.

Losses: modest participation coins/tokens + Player XP/pet XP. Ranked losses reduce Battle Rating. Casual losses do not change Battle Rating. Do not make players lose permanent pets or valuable owned inventory as ordinary battle stakes.

Victory Crates are earned through gameplay. Possible rewards: Coins, seed bundles, rare seeds, eggs, special harvest items, cosmetics. Show reward odds clearly. Do not sell Robux-funded random reward crates in the initial design; direct guaranteed purchases are simpler.

## 9.8 Battle Tokens and Battle Shop

Tokens purchase specific, displayed rewards such as exclusive battle eggs, rare seed bundles, pet skins, titles, and cosmetics. Exact prices and token rates are provisional. The Battle Shop must provide visible next goals and not rely only on random rewards.

## 9.9 Lifetime victory milestones

Make early milestones frequent to keep progress visible:
- 1 victory.
- 5 victories.
- 10 victories.
- 15 victories.
- 20 victories.

Later milestones can extend to 30, 40, 50 and beyond. These are lifetime wins, not reset by season. Count eligible modes transparently and prevent win-trading/repeated-opponent abuse. After each match show current wins, next milestone, and progress toward its reward.

## 9.10 Ranked rating logic

**Battle Rating changes only in explicitly selected Arena Ranked matches.** Open-world skirmishes, raid fights, raid-defense fights, and Casual Arena matches never change Battle Rating.

Rank points should consider opponent rating:
- Beat a higher-rated opponent: gain more points.
- Beat an equal-rated opponent: normal points.
- Beat a lower-rated opponent: fewer points.
- Lose to a higher-rated opponent: lose fewer points.
- Lose to an equal-rated opponent: normal loss.
- Lose to a lower-rated opponent: lose more points.

Earlier example values (+30/+20/+10 and -10/-20/-30) are illustrative only. Use rating difference, not just displayed league labels, to calculate fair changes. Prevent abuse through repeated matches with the same opponent. Ranked matchmaking should prefer reasonable matches.

Potential leagues: Bronze, Silver, Gold, Platinum, Diamond, Champion. League thresholds and season structure are provisional.

## 9.11 Win/lose drops

The user wants defeat drops to be genuinely rare. Earlier suggested starting values were 1% additional eligible drop chance on raid defeat and 0.5% on ranked battle defeat; casual battles 0%. These are provisional and must be playtested and disclosed.

Only eligible common consumables or a small coin pouch may be affected. Protect permanent pets, Robux-purchased items, rare/special seeds, eggs, ability cards, and permanent progression. Separately, a stolen crop/animal being carried is naturally dropped/recovered if the raider is stopped; that is the raid objective, not the random defeat-drop roll.

## 9.12 Persistent player and pet health

**Approved:** Player and pet health persists across encounters. Finishing a raid, open-world skirmish, or Arena battle must not instantly reset health to full. If a player or pet ends a fight damaged, that same health value carries forward.

Players and pets recover health gradually by waiting while out of combat. Health regeneration pauses or is disabled while actively fighting, being attacked, participating in a raid/battle, or otherwise flagged as in combat. Use a short out-of-combat delay before regeneration begins so players cannot instantly disengage and heal mid-fight. Exact delay and regeneration rates are provisional.

The UI must show current health and recovery progress. Do not silently restore health between matches or encounters. Arena eligibility/recovery rules must be visible to the player.

## 9.13 Pet cooldowns depend on the activity

Cooldowns are role/activity-specific:
- **Battle pets:** Pet(s) committed to an Arena battle that end in defeat receive a Battle Recovery cooldown and cannot be selected for another Arena fight until it expires. Exact duration is provisional. A winning pet keeps its remaining health but does not receive a defeat cooldown unless another approved rule requires it.
- **Raider pets:** If the raider loses or is stopped in a raid, the Raider pet(s) assigned to that failed raid receive a Raid Recovery cooldown and cannot assist with another raid until it expires. Exact duration is provisional.
- **Guardian pets:** Guardian pets that are defeated or fail while defending their owner's farm do **not** receive a defense cooldown. Their health still remains at the value reached during defense and must regenerate naturally while out of combat.

These rules do not erase pet ownership or permanently remove a pet. Cooldowns must be server-authoritative, visible in the UI, and saved if they persist across sessions. A pet's current health and cooldown state must not be reset by unequipping, re-equipping, swapping farms, teleporting, or rejoining.

# 10. Permanent Player Level and progression

## 10.1 No Rebirth

**Approved:** There is no separate Rebirth system. Do not add a Rebirth button, rebirth count, rebirth reset, or rebirth-based card selection. Player Level is permanent and never resets.

## 10.2 XP sources

XP may come from legitimate farming actions, harvesting, discovering mutations, successful raids, successful defense, completed battles, wins, and daily/weekly challenges. Winning battles grants more XP than losing, but losses may provide modest participation XP. Prevent macro/AFK/repeated-action farming.

## 10.3 Early progression

Levels 1–5 should be very fast; 6–10 fast; 11–20 still rewarding; progression gradually slows later. Targets discussed: Level 5 around the first 10 minutes for an engaged player, Level 10 around 30–45 minutes. These are playtest goals, not guaranteed progression times.

## 10.4 One-time Welcome Boost

First-time players receive a one-time 10-minute active gameplay boost on their first-ever session. Suggested effects:
- 2× crop growth speed.
- +50% harvest quantity.
- 2× Player XP.
- 2× Pet XP.
- +50% crop selling income.

It activates automatically once, pauses on disconnect/rejoin and resumes with saved remaining time. It cannot reset or be purchased. It does not increase battle damage/health, raid success, Guardian effectiveness, anonymous raid effectiveness, or random reward/egg rarity odds. Boost values are provisional and should be tuned.

## 10.5 Level rewards and unlocks

Levels unlock features, seeds, pets, farm upgrades, cosmetics, and milestone rewards. Launch milestones may include seed/egg/cosmetic rewards and a later Animal Farm unlock (Level 25 suggested). Player class selection is explicitly excluded from the initial release and reserved for a future post-launch update. The earlier Level 10 class-selection idea is not a launch requirement; the unlock level for the future update must be revisited before implementation. Exact launch reward table remains provisional.

# 11. Ability / Trait Cards integrated into Levels

Ability cards are a permanent progression system tied to selected Player Level milestones. They are **not** tied to Rebirth.

At specified milestones, show three card choices and let the player choose one permanent trait or upgrade.

Card-generation rules:
- Offer at least one new trait whenever an unowned eligible trait remains.
- Offer no more than two upgrades to traits the player already owns.
- Player selects exactly one of the three.
- Owned traits can be upgraded through levels (e.g. Speed I → Speed II).
- Cards have rarity and upgrade caps.
- If all eligible base traits are owned, offer valid upgrades/advanced variants rather than duplicate base cards.

Concept trait categories:
- Mobility: movement speed, jump, dash, carry movement.
- Farming: crop growth/harvest capacity (careful with economic balance).
- Defense: detection, shield/cooldown, Guardian support.
- Raiding: capture speed/escape (must preserve counterplay).
- Combat: cooldowns, movement, ability utility.

Ranked combat must be balanced so accumulated trait bonuses do not make high-level players unbeatable. Exact milestone levels, cards, values, rarities, upgrade caps, and respec rules are open/provisional.

Player trait cards are separate from individual pet progression. Each pet can independently be merged with duplicates of the same species up to Pet Level 15, then permanently choose one of three pet-specific special abilities. See Section 6.5. Do not combine the two card/trait systems.

Direct purchase of a named card/upgrade with earned Gems or a guaranteed Robux purchase may be considered. Do not implement paid random card rolls without a current policy review.

# 12. Future post-launch update: Player Classes

**Not part of the initial release.** The player-class choice is deferred to a future post-launch update. Do not build, expose, or advertise selectable Farmer/Raider/Battler player classes in the launch version. This deferral applies only to the player's selectable class system; it does **not** remove the launch pet specializations (Worker, Guardian, Raider, Harvester), which remain part of the core game design.

When the post-launch class update is approved for development, the intended concept is that a player chooses one active class:
- Farmer: modest crop/harvest/mutation specialization.
- Raider: modest raid capture/escape specialization.
- Battler: modest combat progression/cooldown/XP specialization.

The previous Level 10 unlock suggestion is provisional and must be reconsidered before implementation. Only one class may be active at a time. The first selection/switching model, earned-Gem respec rules, and cooldown remain open. Classes must be meaningful but not overwhelming. Avoid large untested damage multipliers (e.g. 1.3×) that undermine balance. Class changes must not erase trait cards.

**Post-launch acceptance principle:** classes should add specialization without making the base game feel incomplete or forcing players to choose a class to enjoy farming, collecting, raiding, defending, or Arena combat.

# 13. Harvester automation and monetization

Harvester pets are rare and unlock later. They collect eligible mature crops automatically while the owner is online and/or via a Harvest All action. Proposed +5% selling bonus is provisional and should not stack. Stop when storage is full and respect protected/favourited crops. Offline automatic harvesting is currently excluded from the proposal. Guaranteed acquisition may be available through in-game currency/Gems and a clearly described direct Robux purchase. The player must know exactly what is being purchased.

# 14. Friends, invites, co-op

Invite friends to an existing personal farm and revoke access at any time. Permissions should distinguish Owner, Manager, Helper, and Visitor. Helpers may carry out permitted farming/collection and assist with defense, but cannot take ownership, remove/sell animals, spend owner's personal currency, or change permissions. A separate dedicated co-op farm may be considered later; do not conflate it with inviting a friend into an existing farm.

# 15. Monetization principles

Possible monetization: VIP/convenience, farm cosmetics, pet cosmetics, storage, emotes, guaranteed specialist pets, direct guaranteed trait purchases, and visual bundles. Avoid pay-to-win combat/raiding advantages. Do not use paid random reward systems without checking current Roblox rules and region-specific restrictions. The player must see exactly what a deterministic purchase provides. Never make Robux-purchased items vulnerable to an unannounced random defeat-drop system.

# 16. Data, multiplayer, and security requirements

All valuable state and actions must be server-authoritative:
- Player currency and inventory.
- Crop growth/harvest/sale.
- Animal production/collection/merge.
- Farm access/invitations/permissions.
- Raids, capture, escape, and ownership transfers.
- Guardian and defensive ability cooldowns.
- Player movement state, air-jump/dash charges, slide/dash cooldowns, and movement validation (for example through a server-authoritative MovementService).
- Pets and loadouts.
- XP, levels, trait cards, unlocks, and separate Crop/Animal Farm expansion tiers. Future player-class changes are server-authoritative when the post-launch class update is implemented.
- Battle matchmaking, outcomes, tokens, crates, rating, and milestones.
- Welcome Boost eligibility and remaining time.

Use validation, distance checks, cooldowns, rate limits, atomic transfers, idempotent reward processing, and persistent data safeguards. Never trust a client to declare a successful raid, harvest, purchase, merge, or battle result.

# 17. First release and staged development

**Launch-scope exclusion:** selectable player classes (Farmer/Raider/Battler) are not part of the initial release. Keep them documented as a future post-launch update. Pet specializations are not deferred.

The full functional build sequence is defined in **`docs/DEVELOPMENT_ROADMAP.md`**. That document is mandatory and breaks the game into ordered, testable stages, from repository preflight and the complete greybox map through Crop Farm, pets, raiding/defense, movement/combat, Arena, Animal Farm, progression, monetization, and full multiplayer QA.

The exact content and acceptance criteria for the first map stage are defined in **`docs/MAP_SPEC.md`**.

The required production sequence is:

**Map greybox → functional gameplay systems, one brick at a time → full core integration/testing → explicit user approval of Core Complete → ForgeGUI-led visual/audio production → asset integration and final polish.**

During the entire functional-core phase, use placeholder geometry, functional native UI, and basic temporary/native animations. Do not generate ForgeGUI assets or spend ForgeGUI credits between functional stages. The user has specifically chosen to finish the functional core first and then use ForgeGUI for the broad presentation-production phase.

At every functional stage, test, document, present, and wait for explicit user approval before moving forward. A design document does not mean the feature is implemented. A script being written does not mean the feature is tested or complete. See `PROJECT_STATUS.md` for the one currently authorized task.

## 17.1 Final ForgeGUI presentation phase

After the functional core has passed Stage 25 QA and the user explicitly approves Stage 26 Core Complete, ForgeGUI becomes the primary tool for the broad visual/audio production pass: environment art, models where supported, textures, UI artwork, icons, visual effects, audio, music, and promotional assets. The Sculta/BoneDry/Hullyeah/Jolteon ecosystem is complementary for suitable geometry, rigging/animation, mesh optimization, and previews. Claude remains responsible for Roblox integration, optimization, testing, asset provenance, and credit tracking. See `docs/DEVELOPMENT_ROADMAP.md`, `docs/TOOLING.md`, and `docs/FORGEGUI_ASSET_LEDGER.md`.

# 18. Open decisions before relevant implementation

Do not silently invent final values for:
- Animal Farm unlock level.
- Final crop/animal raiding cooldown and protection windows.
- Maximum targets stolen per protection window.
- Robux-purchased animal protection from theft.
- Exact guardian automatic-defense odds and remote ability effects.
- Whether/how external helpers join a raid defense and their rewards.
- Final pet slot rules and Harvester slot behavior.
- Harvester access level, purchase price, +5% bonus, and whether it collects Animal Farm products.
- Pet duplicate merge recipe (copies required per level, rarity/variant compatibility, Coin/material cost), incremental role-specific boost values, and the three Level 15 special-ability choices for each pet species.
- Exact combat controls (avatar + pet recommended), movement input mapping for PC/mobile/controller, double-jump strength, directional air-dash/side-jump range, forward dash-jump behavior, slide duration/friction/slope handling, flip animations, ability cooldowns, damage, and team UI.
- Exact out-of-combat health regeneration delay/rates and whether Ranked Arena queue requires full player/pet health.
- Exact Battle Recovery and Raid Recovery cooldown durations; confirm cooldown applies to pets deployed in the losing encounter as specified.
- Exact safe-zone boundaries and whether players not carrying resources may be attacked in exposed contested areas.
- Which team modes are Ranked versus Casual/custom.
- Uneven match rating/reward formulas.
- Ranked league thresholds/seasons and exact point changes.
- Victory Crate odds and reward tables.
- Exact drop odds and eligibility after playtesting/policy review.
- Player Level XP curve and milestone table.
- Trait card milestone levels, catalog, rarity weights, values, caps, respec, and purchase model.
- **Post-launch only:** player-class unlock level, class bonuses, class switching price/cooldown, and respec rules. These are not launch blockers and must not enter the initial release.
- Co-op farm size, role capabilities, and whether a separate shared farm exists beyond invited access.
- Animal merge recipe and tier progression.
- Offline animal production and storage caps.
- Detailed map dimensions and player/farm capacity.
- Crop Farm and Animal Farm expansion tier count, level gates, Coin prices, land/plot/pen additions, and whether any storage or production capacity is bundled with each tier.

---

# 19. Current non-negotiable development rule

**Claude builds the functionality. ForgeGUI enhances the presentation. The user approves every major stage before moving forward.**

The current task is Stage 1: rough map only. Reserve the complete intended layout, including Crop Farm and future Animal Farm space. Use placeholder geometry. Do not build game systems or spend ForgeGUI credits. Test and present the map, then stop for explicit user approval.
