# Stage 14 build plan: Guardians, Raiders and defending your farm

**Status: BUILT 2026-12-19 (S19), see D-099.** The user chose to build before the fun test. Question 1 was answered differently: the Guardian **fights** the thief instead of slowing them. The other proposals below were followed, except that the Guardian acts when a grab **begins**. Original text: Written 2026-12-19 while the user slept, so building can begin the moment the user says yes. Source: `DEVELOPMENT_ROADMAP.md` Stage 14, `SUCCESS_PLAN.md` B3, `PET_CATALOGUE.md` sections 3 and 5.

## 1. What the player gets

1. At Level 5 you choose one free fighter, Gravel Hound or Ash Crow, and it fights beside you.
2. Three new eggs (Dusk, Thicket, Tide) hold 27 pets. 16 of them fight. 11 are Workers.
3. A Guardian at home slows thieves, and you can help it from far away with two buttons (Roar and Haste).

## 2. What already exists (we reuse it, we do not rebuild it)

| Need | Already built | File |
|---|---|---|
| One combat controller, hits, blocks, Bond bar, ultimates | Stage 13 | `src/server/Gameplay/Combat/Combat.luau` (`Combat.DealHit`, `Combat.Act`, `Combat.Pick`) |
| Pet moves and ultimates as data plus effect blocks | 2 moves (Grip, Ash Step), 2 ultimates (Pack, Wave) | `Combat/PetMoves.luau` (`PetMoves.Run`, `PetMoves.Ultimate`); data in `Config.Combat.petMoves` and `Config.Combat.ultimates` |
| The pet's body in a fight | Grey placeholder shape | `Combat/BattlePet.luau` |
| Who can be hit, safe hub, Wilds | Stage 13 | `Combat/Zones.luau` |
| Stealing, Ward, protection, drop on hit | Stage 9D | `src/server/Gameplay/Stealing/Steal.luau` (`Steal.Try`, `Steal.HoldSeconds`, `Steal.OnHit`, `Steal.IsRobbed`, `Steal.RaiseWard`, `Steal.Tick`) |
| Owning, equipping, gifts, Level 15 choice | Stage 8 to 11 | `src/server/Gameplay/Pets/Pets.luau` (`Pets.Hatch`, `Pets.Equip`, `Pets.GrantGift`, `Pets.Choose`) |
| Pet data and eggs | 8 Workers, 8 Harvesters, 1 egg | `src/shared/Gameplay/Config.luau` (`Config.Pets`, `Config.Eggs`, `Config.Combat.pets`, `Config.Steal`) |
| Saved tests | 9C-11, stealing, combat, Harvester, movement | `tools/tests/` |

Today the two fighters exist only as **test-yard picks**: they are not saved and give no pets (D-095 item 6). Stage 14 makes fighters real, owned, saved pets.

## 3. The build list, in order

Each item is small. Test it before the next. Numbers go in `Config.luau` only (D-066).

1. **Fighters become real pets.**
   (i) Add `Guardian` and `Raider` pets to `Config.Pets` with the fields class, move and ultimate (taken from `Config.Combat.pets`). (ii) The Battle Pet is read from the player's equipped Guardian or Raider, not from the yard stand. (iii) The first one equipped is the Battle Pet by default; the player may mark another one outside fights. (iv) The yard stand keeps its test picks for testing only.
2. **The free fighter at Level 5.**
   (i) At Level 5 the player sees both pets fight for 5 s and picks Gravel Hound or Ash Crow (`TUTORIAL.md`, "Choose a fighter"). (ii) The server grants the exact pet once, with `Pets.GrantGift`, and records it in saved data so a rejoin never repeats it. (iii) If the player skips, the choice stays open and is offered again next join.
3. **Meadow Egg returns to its full 10 pets.** Add Gravel Hound (16%) and Ash Crow (14%) with the catalogue odds. This replaces the "scaled to 100%" temporary odds.
4. **Dusk, Thicket and Tide Eggs as data.** 27 pets, prices 2,500, 5,000 and 9,000 Coins, opening at Levels 8, 12 and 15, odds exactly as in `PET_CATALOGUE.md` section 5. Odds shown before buying. Check that the egg stall shows all four eggs and locks the ones above the player's level.
   - **Workers (11), farm powers only:** Twilight Toad, Candle Cat, Embercrest Rooster, Twig Squirrel, Fern Fawn, Mushroom Hog, Hollow Woodpecker, Dew Frog, Pearl Swan, Mist Newt, Lagoon Koi. They use the effect kinds that already exist.
   - **Guardians (8):** Burr Hedgehog, Copper Goat, Thornback Boar, Bark Badger, Rootback Tortoise, Nightwatch Owl, Shellguard Crab, Harbor Seal.
   - **Raiders (8):** Soot Weasel, Shade Ferret, Night Heron, Briar Viper, Wildcrown Lynx, Brook Otter, Riptide Eel, Stormtide Gull.
5. **Pet moves: 10 new ones as data plus effect blocks.** Used by these pets: Grip and Ash Step (built), plus the 10 below. Each move is one row in `Config.Combat.petMoves` and uses a block in `PetMoves.luau`. A new animal that reuses a block needs no new code.

| Block (new code) | Moves | Who uses it |
|---|---|---|
| `guard` (a state on you) | **Brace** (next hit thrown back), **Shelter** (blocks next 2 hits, up to 3 s) | Burr Hedgehog, Thornback Boar, Rootback Tortoise |
| `barrier` (a wall part) | **Wall** (3 s wall in front) | Shellguard Crab |
| `shockwave` (a ring that hits) | **Stomp** (slows 2 s), **Ram** (far push, cannot be blocked) | Harbor Seal, Copper Goat |
| `interrupt` | **Screech** (stops an attack that is starting) | Nightwatch Owl |
| `pull` | **Lash** (pulls the enemy closer) | Night Heron, Briar Viper, Riptide Eel |
| `dash` (like `retreat`) | **Slip** (behind the enemy), **Twin Leap** (refills dodge, speed 2 s) | Shade Ferret, Soot Weasel, Brook Otter |
| `buff` (next hit changes) | **Flare** (next hit cannot be blocked, bright warning) | Wildcrown Lynx, Stormtide Gull |

   Not used by these pets and left for Stage 22: Snare, Fade, Upheaval, Mark.
6. **Ultimates: 16 named ones, built in three batches.** The roadmap says every fighter gets its own ultimate. They use 13 kinds. Pack and Wave exist. The 11 new kinds share a few blocks: (i) `sweep` (exists): Charge, Line, Passes. (ii) `marked area` (a warning, then a burst): Crash, Rain, Ring, Quake, Dive, Pull. (iii) `chain`: Flurry, Copies, Rebound. Every ultimate keeps the Stage 13 rules: windup at least 0.7 s, about 25 damage, at most 2.5 s, can be avoided, 45-damage combo cap.
7. **Guardian at home.**
   (i) A Guardian that is equipped and not resting watches the owner's farm. (ii) When a thief finishes grabbing a crop on that farm, the Guardian holds the thief for 2 s (see open question 1). (iii) It then rests 10 s (`Config.Steal.guardian`). (iv) The owner is warned the moment the thief grabs. (v) Two Guardians on one farm hold one after the other, never together. (vi) It works only while the owner is online and the farm is not Warded.
8. **Owner-controlled defence (option B).**
   (i) The theft alert gets two buttons: **Roar** and **Haste**, 30 s cooldown each (`SUCCESS_PLAN.md` B3). The "Fight 1v1" button stays hidden until Stage 15. (ii) Roar makes the Guardian hold the thief for 2 s at once, even if it is resting. (iii) Haste lets the Guardian hold twice within 6 s. (iv) The server checks that the owner has a Guardian out, a live theft on their farm and the cooldown. The owner cannot hit or be hit (existing rule).
9. **Raider help for thieves, with counterplay.** Raider moves already work while carrying (Ash Step, Slip, Twin Leap). Check each one against the carrying limits from D-095 (no slide, dodge 4 s, short movement budget) and keep the thief catchable (carry speed stays 30).
10. **Level 15 choices for Guardian and Raider** (data in `Pets.Choose`): Guardian: hold +0.5 s, rest 8 s, 1 s early warning. Raider: carry speed 31.5, grab 0.3 s faster, pet move ready on grab. They never count in a duel or the Arena.
11. **Raid status and notices.** A small line on screen: "Guardian is holding the thief", "Guardian is resting 10 s", "Roar ready". Plain words, and the same on phone, PC and controller.
12. **Lessons.** "Guardian at home: It slows thieves down!" and "Choose a fighter" from `TUTORIAL.md`, saved in `settings.lessons` like the Stage 16 lessons.
13. **Placeholder looks only.** Each pet is a simple shape with its name, class label and correct timing. No ForgeGUI credits (before Core Complete).

## 4. NOT in Stage 14

- The raid duel, accept screens and overtime: **Stage 15**. Also permanent crop loss, extraction, Phantom Fox alerts and Raid Recovery.
- Arena matches: **Stage 17**. Ranked and team fights: not before launch (D-079).
- Storm to Moonfall Eggs and their pets, and moves Snare, Fade, Upheaval, Mark: **Stage 22**.
- Buying exact fighters with Robux, Essence and releasing pets, pet storage growth: later stages.
- Final art, animation and sound for the pets (art phase).

## 5. Open questions, each with one proposed answer

1. **What does "holds a thief" mean?** The docs say hold about 2 s, but also "no one is helpless more than 2 s" and a Level 15 choice adds 0.5 s. *Proposal:* the thief is **slowed to 20% speed** (not frozen) for 2 s, and still carries. So the 2 s limit is never broken, and chasers can catch up.
2. **When does the Guardian act?** *Proposal:* the moment the thief picks up the crop, and only one hold per theft unless Roar or Haste is used.
3. **How do we measure "stops 1 in 4 thefts" and "about half with help"?** The docs give targets but no definition. *Proposal:* a theft is "stopped" when the thief is caught or drops the crop before reaching their gate. Check it with a bot thief (see tests) and tune hold length and rest only, never the thief's speed.
4. **Guardian and Raider at the same time?** A player may have both out (4 slots, D-073). *Proposal:* yes. Only the Battle Pet fights beside you. Any equipped Guardian guards the farm.
5. **Do Guardians guard a managed farm?** *Proposal:* only the farm owner's own Guardians guard it, even when a Manager stands there.
6. **Remote buttons if the owner has no Guardian out.** *Proposal:* buttons are greyed with the reason "Put a Guardian out first."
7. **What if the player skips the free fighter?** *Proposal:* the choice is offered again at every join until picked. They can still fight with no pet in the Balanced class (`COMBAT_DESIGN.md` 5).
8. **Are all 16 ultimates in Stage 14?** *Proposal:* yes, as data on shared blocks, built in the three batches above. If time runs short, move batch (iii) to Stage 22 and say so.
9. **Combat health and Battle Pet after rejoin.** Combat health is session-only today (D-095 item 7). *Proposal:* keep it that way in Stage 14. Saving it is Stage 15 work.

## 6. Saved tests to write (`tools/tests/`)

One player can run these. Run them with the real save switched off (`ServerStorage.UseTestStore`).

| File | What it checks | Players |
|---|---|---|
| `stage14_pets_server.luau` | All 27 pets exist with the catalogue fields; each egg's odds add to 100; level locks; exact odds roll; Meadow Egg has 10 pets; the 4-slot limit still holds (D-073) | 1 |
| `stage14_free_fighter_server.luau` | Pick once, saved, rejoin does not repeat, bad pick refused, skip offers again | 1 |
| `stage14_moves_server.luau` | Each of the 10 moves: windup, effect, cooldown (Balanced 13 s), cannot use in the hub, 45-damage cap and 2 s helpless limit hold | 1 (dummies) |
| `stage14_ultimates_server.luau` | Each ultimate: damage about 25, windup at least 0.7 s, can be avoided as written, at most 2.5 s | 1 (dummies) |
| `stage14_guardian_server.luau` | Hold time, rest 10 s, Ward interaction, offline owner, two Guardians, Roar and Haste cooldowns and refusals, spam and bad input | 1 with a stand-in thief (needs a new test hook; the 9D hook has no fake owner or thief) |
| `stage14_defence_2p.md` (steps) and `stage14_defence_client.luau` | Real thief and real owner: Guardian slows the thief, owner presses Roar and Haste, thief is stopped about 1 in 4 alone and about half with help (20 tries each), thief leaves mid-hold, owner leaves mid-hold | **2 players** |
| `stage14_cheat_server.luau` | Client tries a fake Roar, wrong owner, shortened cooldown, fake pet id: all refused | 1 |

Also re-run the existing tests: stealing 26, combat 74, 9C-11 66, Harvesters 60, movement 35. Stage 14 must not break them.

## 7. Risks

1. **The biggest block of new content.** 16 fighters, 10 moves, 16 ultimates. *Answer:* build one Guardian and one Raider fully, test them, then copy the method (`PET_CATALOGUE.md` section 8).
2. **The Stage 13 test may change the combat numbers or moves.** *Answer:* do nothing before approval. If the feel changes, update this plan first.
3. **Guardian strength is easy to get wrong.** Too strong and stealing is dead. Too weak and it is pointless. *Answer:* all numbers in `Config.Steal.guardian`, tested with the bot thief, and the user plays it with a friend.
4. **Two players are needed to prove the defence works.** We cannot test it alone. *Answer:* mark it "not multiplayer-tested" until the user or a friend runs the 2-player steps.
5. **The Level 5 choice touches saved data.** *Answer:* it is a new saved flag, versioned and cleaned on load, with a test for old saves (`roblox-security.md`).
6. **Remote buttons are an exploit target.** *Answer:* server checks owner, Guardian, live theft and cooldown; rate limit; no client numbers trusted.
7. **Egg odds are a Roblox paid-random-item topic only if sold for Robux.** Coins only here, so no issue. Do not add Robux odds.
8. **Phones.** Roar and Haste must be large buttons that do not cover the fight. *Answer:* check layout on a phone view before calling it done.

**Best-possible check at the end (D-075):** run `.claude/rules/best-possible-version.md` and report the score. Update `PROJECT_STATUS.md`, `DECISIONS.md` (the answers to section 5) and `CLAUDE_WORK_LOG.md`.
