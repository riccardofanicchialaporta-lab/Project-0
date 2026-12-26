# Nightgarden — Success Plan

**Status: APPROVED by the user on 2026-12-16 (D-078).** This is an official design file. `GAME_DESIGN.md` and `DEVELOPMENT_ROADMAP.md` point here for the details, so each rule is written in one place only.
**Approval covers the plan, not the building.** Each stage still needs the user's go-ahead, a real test and their approval.

**Purpose:** the design had two kinds of holes. Some things popular games do were never planned (Part A). Other things were planned but left undecided (Part B). This file fills both, so a builder does not have to improvise.

**How to read the numbers:** every number is a starting value to test, not a promise. Evidence is in `MARKET_RESEARCH.md`. Design choices here are Claude's proposals unless a decision number (D-…) is shown.

**The core loop does not change (D-077):** Plant → Harvest → Sell → Upgrade → plant something better.

---

# 1. What the user decided (2026-12-16)

| # | Question | Decision |
|---|---|---|
| Q1 | Build order | **Yes:** farm + pets + simple stealing first, then a test with real players, then the rest (D-078) |
| Q2 | What ships at launch | **Farm, pets, stealing, defending, fighting and Casual 1v1.** Ranked, team fights and the Animal Farm come as updates after launch (D-079) |
| Q3 | Own crops on the way to market | **Safe.** Only stolen crops and Giant or Colossal crops are carried by hand and can be taken (D-080) |
| Q4 | Random item loss after losing a fight | **Removed.** The user may look at it again later (D-081) |
| Q5 | Public name | **Still open.** Suggestion: "Nightgarden: Grow & Steal". Do not rename anything until the user chooses |
| + | Fighting | **Must be locked and really good.** The full design is `COMBAT_DESIGN.md` (D-082) |

**Smaller changes accepted with the plan:** the Harvester loses its provisional +5% sale bonus (B2); new players start on their farm instead of the plaza (A1); Perfect Pull, night and weather are added on top of the crop system already built (A2, A5).

---

# Part A. What the hits do, done our way

## A1. The first five minutes

**The full tutorial is `TUTORIAL.md` (D-088).** It holds every step, word and lesson for the whole game. This section keeps the reasons and the main rules.

**Others:** the first reward comes almost at once. Roblox counts players leaving within 60 seconds, and within 61–180 seconds, against a game. Its retention guide says to reach the fun within five minutes.

**Ours:** a first-time player starts **on their own farm**, not in the plaza.

| Time | What happens | What it teaches |
|---|---|---|
| 0 s | Spawn on the farm facing one ripe crop with a bouncing arrow | Where to go |
| ~10 s | First harvest, with a big pop and sound | Harvest |
| ~20 s | Plant 3 seeds. A player's first planting ever grows in 15 s | Plant |
| ~45 s | Harvest them. A travelling trader at the farm gate buys them, once only | Sell |
| ~75 s | The trader gives a free egg. It hatches into a Dusk Rabbit (fixed, not random) | Upgrade |
| ~2 min | Beam to the Seed Shop. The pet runs along | The hub |
| ~5 min | First expansion goal and first Field Guide entry shown | What comes next |
| Level 5 | Stealing is introduced | The twist |

Rules:
- One instruction on screen at a time. Arrows and light before text. No pop-up walls.
- If a step takes more than 10 s longer than usual, show a stronger hint.
- Every step can be ignored. Returning players never see it again.
- The one-time 10-minute Welcome Boost stays (D-025).
- The server grants the trader and ripe crop once and saves that, so rejoining cannot repeat them.

**Done when:** on a test of at least 5 people who have never seen the game, with no help, first harvest comes within 20 s, first Coins within 60 s, first pet within 2 min, and they can say what the game is in one sentence.

## A2. Perfect Pull — a fun main action

**Others:** the main action is fun by itself: a timed throw, an aimed shot, a sneaky grab.

**Ours:** hold the button to pull a crop. A ring closes around it. **Let go inside the glow for a Perfect Pull.**
- Perfect: +20% value for that crop, a bright pop and a rising note. Each Perfect in a row adds 5% more, up to +40%.
- Miss: the normal harvest. A miss never costs anything except the streak.
- One pull takes about 0.8 s. The glow is wide at first and never narrower than 0.15 s.
- Giant and Colossal crops take a tug of three pulls. **Anyone nearby can help.** Helpers get XP, never the crop.
- Works with one button on keyboard, touch and controller. A setting replaces timing with a plain hold that gives a flat +10%.
- Harvester pets never get Perfect, so playing by hand stays worthwhile.
- Security: the server times the pull and decides the result, allowing for lag up to a small limit. The client only says "start" and "let go".

**Done when:** testers harvest a full farm three times and still choose to aim for Perfects.

## A3. Big reveals

**Others:** rare results are a show for everyone nearby.

**Ours:**
- **Eggs:** shake, crack, coloured light by rarity, then the pet. 3 s for Common, 5 s for Legendary, 6 s for Mythic. A Mythic hatch also changes the sky for a moment, for everyone nearby. Can be skipped after the first time.
- **Crops:** size shows while growing. The mutation stays hidden and bursts out when the crop ripens.
- **Signature moment: the Lightpillar.** A Colossal or Rainbow crop sends a pillar of light into the sky that the whole server sees. It tells everyone what you grew, and tells thieves where it is. Protected new players get the pillar without the risk.
- Server message for Epic pets and above, and for Lightpillar crops. At most one message every 20 s.
- Low-effects setting for weak phones. No flashing faster than three times a second.

## A4. The Field Guide — a collection to complete

**Others:** Throw An Egg Into Space has an index of about 111 pets with rewards. Steal An Egg has about 78 pets.

**Ours:** one book with two tabs.
- **Crops:** every crop × 5 sizes × 5 looks (normal, Golden, Rainbow, Electric, Frozen). Eight crops give 200 entries.
- **Pets:** all 120, with a Level 15 star. Rewards at 10, 25, 40, 60, 80, 100 and 120 different pets.
- Unknown entries show as dark shapes with a hint on how to find them.
- An entry counts when the crop reaches your bag, whether grown or stolen.
- Rewards at 5, 15, 30, 60, 100, 150 and 200 crop entries, and for each full egg set: Coins, seeds, titles, farm decorations and, at 100, one guaranteed Epic pet. Never Robux.
- The server grants each reward once.

## A5. Reasons to come back

**Others:** shop restocks, weather, daily gifts, codes, weekly events and updates. Our plan had none.

1. **While you were away:** on return, one card shows what grew and the best find. Growth still stops after 8 hours.
2. **Night falls.** The server has 10 minutes of day, then 3 minutes of night, with a visible countdown. At night each growing crop gets one extra chance to mutate (2%), and Voidbloom only ripens at night. Stealing stays possible at any time (D-006).
3. **Weather**, about every 20 minutes for 3 minutes, the same on every server: Storm (Electric ×5), Frost (Frozen ×5), Gold Haze (Golden ×3), Soft Rain (growth ×1.5). It changes chances and never harms crops.
4. Night and weather only affect crops while their owner is online.
5. **Seed Shop stock** changes every 5 minutes. Common seeds are always there; rarer ones appear sometimes. Stock is per player, so nobody can buy it all.
6. **Daily gift:** seven gifts in a row. Missing a day pauses the row and never resets it.
7. **Three daily tasks** taken from the core loop, such as "Make 10 Perfect Pulls". They take about 10–15 minutes. No task forces stealing or fighting.
8. **Weekly Harvest Moon:** one 30-minute event at the weekend, run twice for different time zones: longer night, more mutations, one special crop for the Field Guide. Announced with a Roblox event page.
9. **Codes:** small Coin or seed gifts for updates and milestones.
10. **Leaderboards:** most Coins earned, best single crop, most crops recovered from thieves. Weekly and all-time, global and friends.

## A6. Simple stealing, early

**Others:** in Steal a Brainrot the base has a short lock, the thief is slowed, the owner is alerted, and hitting the thief sends the item home. Grow a Garden sells theft for Robux; **we never will**.

**Ours, first version (full combat later builds on it):**
1. Walk onto another online player's farm when its **Ward** is down.
2. Hold 2.5 s on a ripe crop. The owner gets a clear alert with your name.
3. Carry it above your head: speed 30 instead of 50, no shop, no teleport.
4. Reach your own farm gate and it is yours.
5. Anyone who hits you once makes you drop it, and it goes straight back to its owner's farm.

The owner can:
- Raise the **Ward**: nobody can enter the crop area for 60 s, then it recharges for 9 minutes (D-147; a 30-minute one is sold).
- Chase the thief. A beam points to the thief while they carry the crop.
- Steal back: for 5 minutes the thief's farm is marked on the owner's screen.

Fairness rules:
- **New players can neither steal nor be stolen from until Level 5.** They are told when this ends.
- Only ripe crops still in the ground can be taken. Never bagged crops, pets, Coins, seeds or bought items.
- After 2 crops are stolen, or after any raid duel, the farm is fully protected for **5 minutes**.
- The same thief cannot steal from the same farm again for 15 minutes.
- Stealing from someone less than half your level gives half value.
- The victim gets the crop's seed back.
- Leaving the game while carrying returns the crop. If the owner leaves, the crop returns and the steal ends.
- Security: the server moves the crop once, as a single step, and checks distance, state and cooldowns.

This is the first piece of the shared combat system, not a separate one. The one hit becomes the first Strike in `COMBAT_DESIGN.md`. From Stage 13 on, its section 6 replaces the one-hit drop rule.

**Done when:** with 4 or more testers, people laugh or chase rather than quit, and no tested exploit copies or loses a crop.

## A7. Protecting people from bullies

- You can only be hit if you are carrying a stolen or giant crop, stealing, defending a theft, in the Arena, or have walked into the marked Wilds.
- The whole central hub is safe outside Arena matches.
- Repeated knockdowns of the same player by the same attacker give nothing after the first in 10 minutes.
- An owner can ban a player from entering their farm, but only for visits. It does not stop fair stealing.
- No emotes or rewards that target a victim.

## A8. Playing with friends

- **Friend boost:** +10% sale income per friend in the server, up to +30%.
- Join a friend from the invite button. Friends who join together get neighbouring farms where free.
- Friends can help tug giant crops from day one. Full helper roles come in Stage 11.
- Private servers are available. Global leaderboards do not count private-server steals.
- **Trading is not in the launch game.** It invites scams and copying bugs. Review it after launch.

## A9. One number to show off: Farm Worth

The sign at every farm shows **Farm Worth**: the value of the ripe crops now in the ground. It goes up as the player improves, visitors can compare it, and it tells thieves who is worth the risk. Protected farms show a shield.

## A10. Being clicked, shared and updated

- **Icon and thumbnails** show the real game: a giant glowing crop, a thief running with it, the owner chasing. Roblox requires a custom thumbnail before it recommends a game. Final art waits for the ForgeGUI phase.
- **Shareable moments:** the Lightpillar, the chase, the Harvest Moon. Each should be clear in a 10-second clip.
- **Updates:** one small update every two weeks and one large update every two to three months. Have three small updates finished before launch.
- **First updates, in order:** (1) two new crops and an egg, (2) a new weather type, (3) Ranked 1v1, (4) a holiday event, (5) Animal Farm, (6) team Arena.

---

# Part B. Decisions the design left open

These answer `GAME_DESIGN.md` section 18. All are starting values.

## B1. Crops

**Changed by D-152 (2026-12-26):** Thornberry, Moonpepper, Glassmelon and Wyrmvine are plants that stay: 9 fruits each, one unit a fruit, seed price 675 / 9,000 / 27,000 / 90,000. The table below shows the old numbers for these four; `Config.Crops` is right. **D-156:** Emberroot 25 s, Duskgrain 30 s, Thornberry 30 s, Stormgourd 60 s.

| Crop | Level | Seed | Growth | Sale per tile | Profit per minute |
|---|---|---|---|---|---|
| Emberroot (built) | 1 | 10 | 2 min | 50 | 20 |
| Duskgrain | 3 | 40 | 4 min | 160 | 30 |
| Thornberry | 6 | 150 | 8 min | 510 | 45 |
| Stormgourd | 10 | 600 | 15 min | 1,650 | 70 |
| Moonpepper | 15 | 2,000 | 25 min | 4,750 | 110 |
| Glassmelon | 20 | 6,000 | 40 min | 13,200 | 180 |
| Wyrmvine | 28 | 20,000 | 60 min | 38,000 | 300 |
| Voidbloom (night) | 35 | 60,000 | 90 min | 105,000 | 500 |

- The first player test needs only the first four. Launch needs all eight.
- Harvest XP becomes 5 + 2.5 per minute of growth, so Emberroot stays at 10. The 400 XP per minute cap must change for long crops: replace it with a limit on harvests per minute.
- Sizes and mutation values stay as built. Night and weather add to them.
- Expansion stays at two tiers (Level 5 / 1,500 Coins and Level 10 / 6,000 Coins). The map has no room reserved for more.

## B2. Pets and eggs

**120 pets in 12 eggs at launch (D-087).** Every pet, egg, price, odds, power, move and ultimate is in **`PET_CATALOGUE.md`**. 45 Workers farm. **Each boosts every crop, and its favourite crop 1.5 times as much.** 30 Guardians and 30 Raiders fight. 15 Harvesters are never in eggs: they are bought directly (D-089). **Mythic is the best rarity**, with 3 of each type.

- Eggs hold 8 to 10 pets. The odds of each egg are in `PET_CATALOGUE.md`, always shown before buying. The best pet in an egg is 1–2%. This replaces the built Meadow Egg odds (40 / 25 / 20 / 11 / 4).
- **Coins are never sold for Robux.** If they were, every egg would become a paid random item under Roblox rules.
- **Merging:** Levels 2–5 need 1 copy each, 6–10 need 2, 11–15 need 3: 29 copies in all. Same species, level-1 copies only, so a trained pet cannot be used up. Cost: 100 Coins × the new level. **Essence** from released pets can replace a missing copy (`PET_CATALOGUE.md` section 5).
- Each level adds 4% of the pet's own starting effect, so Level 15 is +56%. Existing caps stay.
- **Variants, Huge and Egg Luck (D-111, D-123):** a hatched pet can be Shiny, Silver, Gold, Diamond, Ruby, Disco or Rainbow, and separately Huge. Rarer means stronger. Fights fill the Egg Luck bar, which makes the next egg luckier (no dice any more). Numbers and rules: `DECISIONS.md` D-111 and D-123.
- **Level 15 choice, one of three, permanent:**

Each kind of pet has its own set of three. With 120 pets this keeps the choice clear and fair:

| Kind of pet | Choice 1 | Choice 2 | Choice 3 |
|---|---|---|---|
| Worker: growth | Crops grow 10% faster at night | One free instant growth each day | First planting after joining grows twice as fast, once a day |
| Worker: size | Colossal chance is 1.25 times higher | Giant crops take 1 s longer to steal | Small size never appears |
| Worker: yield | Extra-crop chance +5% | 10% chance to get the seed back | Perfect Pulls have a 10% chance of +1 crop |
| Worker: mutation | Weather mutation chances are 1.25 times higher | Night chance 2% → 3% | One crop a day is sure to mutate |
| Worker: sell | +5% sale of mutated crops | +5% sale of Giant and larger | +10% on the first sale each day |
| Guardian | Thieves must hold 0.5 s longer to grab | Back on guard twice as fast after losing | 25% more health on guard |
| Raider | Carry speed 31.5 instead of 30 | Grab takes 0.3 s less | Pet move is ready the moment you grab |
| Harvester | Works 10% faster | Finds 5 free seeds of your best crop each day | Takes mutated crops first |

Guardian and Raider choices never count inside a duel or the Arena.

- **Harvesters (D-089):** 15, never in eggs. Each is bought exactly, with Coins or Robux: Rare from Level 30, Epic 35, Legendary 42, Mythic 50. Prices and abilities: `PET_CATALOGUE.md` section 4. One Harvester works at a time, in a normal pet slot. No sale bonus. Works only while the owner is online. Crop Farm only at launch.

## B3. Full raids and defence (after simple stealing works)

| Question | Answer |
|---|---|
| Protection, limits, beginner rule | As in A6 |
| Guardian alone (D-099) | Fights the thief like a bot. Wins a stolen crop back alone 6% of the time (Level 5: 12%, Level 10: 20%, Level 15: 28%, D-135). Beaten: rests 20 s |
| Owner helping (D-099) | **Defend**: go home at once and fight. From far away: Roar (thief slow for 2 s) and Haste (Guardian faster for 6 s), 30 s cooldown each |
| Owner fighting in person | The **raid duel**: a closed 1v1, winner takes the crop. Rules: `COMBAT_DESIGN.md` section 6 |
| Outside helpers | **Dropped (D-084).** Nobody can help in a raid duel |
| Phantom Fox | Hides the name in the alert. 10-minute cooldown |
| Raid Recovery | 5 minutes |

## B4. Movement and combat

See **`COMBAT_DESIGN.md`**. It holds every move, number, control, fairness limit and test.

## B5. Arena

| Question | Answer |
|---|---|
| Launch mode | Casual 1v1, best of three, 75 s rounds, then overtime (`COMBAT_DESIGN.md` 6, D-103) |
| Health | Full at the start of every round. You leave with the lower of your health before and after (D-103) |
| Battle Recovery | 3 minutes for the beaten pet, Arena only. A rematch is allowed at once (D-103) |
| Ranked (update) | 1v1 only. Start at 1,000. Rating changes by opponent strength, at most 32 points a match |
| Leagues | Bronze under 900, Silver 900, Gold 1,100, Platinum 1,300, Diamond 1,500, Champion 1,700 |
| Seasons | 8 weeks. Rating moves halfway back to 1,000. Lifetime wins never reset |
| Same opponent | Rating counts for the first 2 matches a day |
| Uneven teams | Custom matches only. Participation reward, no rating |
| Trait cards in Ranked | Switched off, so skill decides |
| Victory Crate | Coins 50%, seeds 30%, rare seeds 13%, Dusk Egg 5%, cosmetic 2%. Shown in game. Never sold |

**Battle Tokens** and the Battle Shop arrive with Ranked. Rates and prices are set from real match data when Ranked is built, and shown to the user first.

## B6. Trait cards

- Offered at Levels 10, 20, 30, 40 and 50. Three choices, pick one. Each trait has three ranks.
- One free reset, then 10,000 Coins.
- Never sold for Robux.

| Trait | Rank 1 / 2 / 3 |
|---|---|
| Quick Feet: walking speed outside combat | +3 / 5 / 7% |
| Strong Back: carrying speed | +4 / 7 / 10% |
| Green Hands: growth speed | +3 / 5 / 8% |
| Steady Pull: wider Perfect Pull glow | +10 / 15 / 20% |
| Fair Price: sale value | +2 / 4 / 6% |
| Long Ward: Ward lasts longer | +5 / 10 / 15 s |
| Loyal Guard: Guardian rests less | −1 / 2 / 3 s |
| Light Fingers: faster steal | −0.2 / 0.3 / 0.5 s |
| Second Wind: healing starts sooner | −1 / 2 / 3 s |
| Pet Bond: shorter pet move cooldown | −1 / 2 / 3 s |

**What each Player Level opens:** 3 Duskgrain · 5 expansion 1, stealing, and one free fighting pet · 6 Thornberry · 8 Dusk Egg · 10 Stormgourd, expansion 2 and first trait · 12 Thicket Egg · 15 Moonpepper and Tide Egg · 18 Storm Egg · 20 Glassmelon and second trait · 21 Frost Egg · 24 Cinder Egg · 25 Animal Farm (update) · 27 Hollow Egg · 28 Wyrmvine · 30 Rare Harvesters, Crystal Egg and third trait · 33 Ruin Egg · 35 Voidbloom and Epic Harvesters · 36 Eclipse Egg · 40 Moonfall Egg and trait · 42 Legendary Harvesters · 50 trait and Mythic Harvesters. The XP curve stays as built.

## B7. Friends

Owner plus up to 4 active helpers. Helpers can plant the owner's seeds, and harvest into the owner's bag. They cannot spend Coins, sell, hatch, merge or invite. Managers can also invite and remove helpers. No separate shared farm.

## B8. Animal Farm (an update after launch)

- Unlocks at Level 25 and costs 25,000 Coins.
- Place: a fenced valley outside the Wilds with a gate on each side of the map. It needs its own map proposal and approval before it is built.
- Three matching animals of one tier make one of the next tier, up to tier 5.
- Products keep collecting for 8 hours offline, up to the pen's storage.
- **Animals are never sold for Robux.** That settles whether a bought animal can be stolen.
- At most 1 animal lost per 24 hours. The favourite animal can be locked and is always safe.
- Animal prices, production rates and expansion tiers are proposed with that map, once the crop economy has been tested.

## B9. What we sell

| Item | Starting price | Rule |
|---|---|---|
| Fifth pet slot (D-073) | 299 Robux | Once per player |
| Harvester pets | Rare 399, Epic 699, Legendary 1,199, Mythic 1,999 Robux | The exact pet, never random. Also sold for Coins. The Level is needed either way |
| **Choose your fighter:** buy any exact Guardian or Raider (approved, D-086) | Common 99, Uncommon 149, Rare 249, Epic 499, Legendary 999, Mythic 1,999 Robux | Guaranteed, never random. Every pet sold can also be hatched with Coins. One of each per player |
| **Ultimate and hit effects** for pets you own | 149–399 Robux | Looks only |
| Supporter pack: title, farm decorations, trail | 249 Robux | Looks only |
| Decoration sets | 99–199 Robux | Looks only |
| Private server | 100 Robux a month | Standard Roblox option |

**The line we do not cross:** nothing for sale is stronger than what can be earned by playing. Buying saves time and looks great. It does not buy a win.

Never sold (the Farm Shield, D-147, is the one protection that is): Coins, random eggs, luck, theft, faster Bond bars, rating or trait cards, and no pet that only buyers can have with a higher bonus. The shop prices are starting points. Check them against similar games at Stage 24.

## B10. Saving and safety

New saved data: finished lessons, Essence, up to 300 pets with a class and rarity, Field Guide entries and claimed rewards, daily gift and task state, used codes, steal protection and cooldown times, lifetime totals for leaderboards, settings. Each gets a version number, limits, cleaning on load and one-time grants. The Studio data access problem (HTTP 401) must be fixed before any player test.

---

# Part C. Build order

Each step still needs the user's approval, the best-possible checklist and a real test.

| Step | Contents | Finished when |
|---|---|---|
| 0 | Fix data access. User approves Stages 2, 8, 9 and the map | Progress saves and reloads for real |
| 9A | First five minutes (A1), Perfect Pull (A2), reveals (A3) | A1 and A2 tests pass |
| 9B | Four crops, shop stock, night and weather (A5, B1) | Testers have a reason to choose between crops |
| 9C | Field Guide, return card, daily gift and tasks, friend boost, Farm Worth, leaderboards (A4, A5, A8, A9) | A second visit has something new to do |
| 9D | Simple stealing, Ward and protection (A6, A7) | A6 test passes |
| 9E | Tracking of each first-session step, then a **closed player test** with placeholder art | See Part D |
| 10–16 | Merging, friends, movement, combat, Guardians and raids, Harvester | As in the roadmap. **Stage 13 has a strict fun test** (`COMBAT_DESIGN.md` section 10) |
| 17 | Casual 1v1 Arena | As in the roadmap |
| 22–26 | Trait cards, remaining crops and eggs, Harvest Moon, codes, shop, full testing, Core Complete | As in the roadmap |
| Art phase | ForgeGUI art and sound. No credits are spent before this | As in the roadmap |
| Launch | Small public test for 1–2 weeks, then full release | Part D |
| Updates | Ranked (18), Animal Farm (20–21), Team Arena (19) | A10 order |

# Part D. How we know it works

**Closed test after 9E:** 10–20 people, at least two sessions with 4 or more playing together.

| Measure | Goal | If missed |
|---|---|---|
| Reach first harvest | 95% | Fix A1 before anything else |
| Reach first pet | 80% | Find the step where they stop |
| Still playing after 3 minutes | 70% | Rework the first minute |
| Play 15 minutes or more by choice | 50% | The loop is not fun enough. Do not add features |
| Can say what the game is in one sentence | 80% | Simplify |
| Want to play again after being stolen from | 70% | Soften A6 |

**Small public test:** the share of new players who return the next day. GameAnalytics reports a median of 10.3% for large, established Roblox games. Below 8%, fix before spending on ads. Above 12%, move to full release.

These goals are our own targets, apart from the GameAnalytics figure. No plan can guarantee a hit. This one finds out early and cheaply whether people enjoy the game.

# Part E. Rule against improvising

If a builder needs something this plan and the GDD do not answer, they check the decision log, then propose one answer and ask the user. They may choose alone only when it is small, easy to undo and recorded as provisional.

**Still deliberately open, to be proposed at the stage named:** Battle Token rates and shop prices (Ranked), and Animal Farm prices and map (Animal Farm).
