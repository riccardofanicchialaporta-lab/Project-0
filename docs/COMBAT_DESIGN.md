# Nightgarden — Combat Design

**Status:** the official fight design (D-082, updated 2026-12-16 by D-083 to D-086: four-hit combo, four classes inside Guardian and Raider pets, better pets slightly stronger and cooler, an ultimate per fighting pet, and the raid duel). The user asked on 2026-12-16 for the core fighting to be "locked" and really good, inspired by The Strongest Battlegrounds and Chess Battlegrounds.
- **Changed by D-105 (the user's video, 2026-12-20): the combo has six moves, not four.** Two overhand punches, a high kick, a roundhouse, a jump kick, then the air ball. "Fourth hit" further down always means the last hit, number 6.
- **Changed by D-108 (user, 2026-12-21):** new move set from the user's own filmed moves (jab, cross, hook, body shot, palm strike, air ball) and snappy timing again, about 0.3 s per hit.
- **Changed by D-107 (user, 2026-12-20):** smoother, slower fighting like the user's video: about 0.5 s per hit with a quick swing and a slow follow-through, whole-body moves, hit reactions on every body, helpless limit 3.3 s. Fights last longer.
- **Changed by D-100 (user, 2026-12-19):** three ways to end a combo, Full Bloom, Meteor and wall hits. See section 4 and `FIGHT_FEEL_PLAN.md`.
- **Locked:** sections 1–6, the structure of the fight. Do not change it without the user's approval.
- **Tunable:** every number. Change numbers during testing and record them.
- **Final say:** the user plays the Stage 13 prototype and approves how it feels. No document can prove that a fight is fun.

This file replaces section B4 of `SUCCESS_PLAN.md`. Principles and history are in `GAME_DESIGN.md` section 9.

---

## 1. The idea in one sentence

**Your pet decides how you fight: a few simple buttons, a six-hit combo, one clear guessing game, and one huge ultimate that belongs to that animal.**

Anyone can join a fight on their first day. Getting good takes weeks. A better pet helps a little. Skill decides.

## 2. What we learned, and what we make our own

| From | Lesson | Our version |
|---|---|---|
| The Strongest Battlegrounds | Three hits, then a fourth that sends the enemy flying. Jumping changes the last hit | The same simple rhythm, with our own moves |
| | Every character has its own style and ultimate | Every fighting pet has a class that sets your style, and its own ultimate |
| | Players can use a special dash to get up early | Breakout |
| | A big powered-up moment everyone waits for | Moonbond, shared with your pet |
| | Newcomers complain of being bullied | A hard limit on helpless time, and no reward for hunting weak players |
| Chess Battlegrounds | Five simple controls on PC, phone and console | The same actions on every device |
| | Fights that flow out of normal play (the user's own observation) | A theft becomes a fight on the spot |

Take these principles only. Never copy names, characters, move sets, animations, effects, maps, interface or sound.

**What makes ours different:** the pet beside you shapes how you fight, and there is a real reason to fight: someone is running away with your crop.

## 3. The guessing game

```
Strike  beats  Slam     (a quick hit stops the slow jump attack)
Block   beats  Strike   (hits bounce off)
Slam    beats  Block    (breaks the guard)
```

**Dodge** avoids any of them if timed well, but has a cooldown. Every fight is about reading what the other player will do next. The training dummies teach all three rules in about a minute.

## 4. The actions

Players fight with **punches and kicks**. Hands and feet glow in the colour of the Battle Pet. No weapons.

| Action | What it does | Starting values |
|---|---|---|
| **Combo** | Five quick hits (left jab, right cross, left hook, low body shot, left palm strike; D-108), then **the sixth: the ending** | Damage by class, section 5. First hit lands 0.14 s after pressing |
| **Last hit, standing** | **Air ball (D-104):** both palms push and a small ball of air flies out. The target is stunned on its feet | 12 damage, reaches 6 studs further than a punch, 0.8 s stun, 5 studs back. With Full Bloom: the old launch, 18 studs, about 5 high |
| **Punch anywhere** | Click with nobody there, also in the hub: you punch the air and the combo goes on (D-104) | 0.12 s wait after hits 1 to 5 in the air. In the hub it hits nobody |
| **Last hit, Jump held** | Uppercut: straight up. The attacker may follow and hit once in the air (**Meteor**) | 10 damage, 14 studs up, 1.1 s helpless. Meteor 8 damage |
| **Last hit, in the air** | Down slam: into the ground where they stand. Breaks a block | 12 damage, 0.3 s wind-up |
| **Full Bloom** | Stop after the fifth hit, wait for the glint on your fist, then press. The same skill as Perfect Pull on the farm. Holding or mashing the button never gives it | 6th press 0.42 to 0.62 s after hit 5 starts (D-108). +3 damage, throws 1.4 times as far, +0.1 Bond |
| **Wall hit** | A launched body meets a wall | +4 damage, 0.4 s longer on the ground |
| **Slam** | Strike while in the air as hit 1, 2 or 3. Knocks the target down where they stand and breaks a block | 12 damage, 0.45 s clear wind-up |
| **Dash Strike** | Every dash forward ends in a punch by itself (D-127). Dash and jump: no punch | 10 damage, 3 when blocked, 0.2 s after the dash begins |
| **Block** | Stops hits from the front. Walking is slower | Takes 30% damage. A Slam breaks it at once. Normal hits break it on the **8th**, so one full combo never does. Broken: 1 s stunned |
| **Perfect Guard** | Block just before a hit lands | 0.2 s window. No damage, attacker staggers 0.6 s |
| **Dodge** | A quick burst in any direction, on the ground or in the air | 2.5 s cooldown, first 0.15 s cannot be hit |
| **Double jump, side jump, flips** | Shared movement kit (D-034, D-104). A twice or D twice: a flat dash to that side, no flip and no hop (D-127), on the ground or in the air. Dodge back: a backflip. No slide any more | The side dash shares the dodge cooldown |
| **Pet move** | Your Battle Pet uses its special move | 15 s cooldown |
| **Breakout** | Press Dodge while knocked down to spring up safely | 20 s recharge, 0.5 s cannot be hit |
| **Moonbond and the ultimate** | The big moment, when the bond is full | Section 5 |

In the guessing game of section 3, "Strike" means any hit of the combo.

**Fairness limits that always apply:**
- No player can be helpless for more than **3.3 seconds** in a row (was 2 s; changed by D-107 so a whole combo, about 3 s, can hold), whatever hits them and however many people attack.
- One combo, with pet and ultimate included, does at most **45 damage**. Then the target is released and cannot be hit for 0.5 s.
- A knocked-down player gets up after 1 s without pressing anything.
- Every attack has a visible wind-up and a sound. Nothing hits from off-screen without a warning.
- Attacking and missing leaves a short opening. Pressing wildly loses to waiting and answering.

**Health:** players **110**. A full six-hit combo does 30–37, so an even fight should last roughly 20–40 s.

**Pace (changed by D-097, 2026-12-19: walk 32 in safe zones, 16 elsewhere, carrying 10; the text below is the old 50-speed plan):** normal speed is 50, too fast for close fights. After a hit is given or taken, both players ease to **34** and return to 50 three seconds after the last hit. Carrying a stolen or giant crop is 30, so a chaser can always catch up.

## 5. Fighting pets, classes and ultimates

**Only Guardian and Raider pets fight (D-085).** Worker and Harvester pets are farm pets. They never fight and have no ultimate. In a fight they stay at home.

One equipped Guardian or Raider is marked as the **Battle Pet**. The first one equipped is marked automatically. Either type can be used in any fight. What makes them different:
- **Guardian:** protects the farm by fighting thieves while out (D-099). Its moves are about stopping and holding.
- **Raider:** its move works while carrying a stolen crop. Its moves are about getting in and getting away.

**Nobody is left without a fighter:** at Level 5, when stealing opens, every player chooses one free pet: **Gravel Hound** (Guardian) or **Ash Crow** (Raider). Both are Balanced. With no fighting pet equipped, you fight in the Balanced class without a pet move or ultimate.

### 5.1 Four classes

Every Guardian and every Raider belongs to one class. **The class of your Battle Pet sets your fighting style.** The buttons never change, so learning one class teaches them all.

| Class | Style | Five hits + last | Time between hits | Reach | Pet health | Special |
|---|---|---|---|---|---|---|
| **Balanced** | Good for beginners | 4, 4, 4, 5, 5 + 12 = 34. Last: air ball | 0.30 s | 8 | 90 | Pet move cooldown 13 s |
| **Fast** | Quick and aggressive | 3, 3, 4, 4, 4 + 12 = 30. Last: air ball | 0.27 s | 8 | 70 | Dodge cooldown 2.2 s |
| **Heavy** | Slow and strong. Holds its ground | 5, 5, 5, 5, 5 + 12 = 37. Last: air ball | 0.34 s | 8 | 120 | Block breaks on the 9th hit, not the 8th |
| **Reach** | Keeps distance with long kicks | 4, 4, 4, 4, 4 + 12 = 32. Last: air ball | 0.32 s | 10 | 80 | The third hit pulls the target in a little |

- Classes are meant to be equally strong. If one wins clearly more, tune its numbers. Only rarity makes a pet stronger.
- The class is shown with a word and an icon on the egg board, in the pet list and before every fight.
- The Battle Pet cannot be changed during a fight. Outside fights, swapping stays free (D-073).

### 5.2 Better pets are a bit stronger and much cooler (D-086)

| Rarity | Added damage and pet health | How it looks |
|---|---|---|
| Common | 0% | Clean hits with a soft glow |
| Uncommon | +2% | Coloured glow on hands and feet |
| Rare | +4% | Trails on every hit, small burst on the fourth |
| Epic | +6% | Aura around you and the pet, large burst on the fourth, bigger ultimate effects |
| Legendary | +8% | Its own fourth-hit animation, an entrance before the fight, and an ultimate that turns the whole arena to moonlit night |
| **Mythic** (D-089) | +10% | Everything above, twice as big, the sky changes during its ultimate, and its own music moment |

- **Since D-105** a whole combo does more (30 to 37) but also takes longer. With a pet, three full combos can be enough to win (it was four). The 2 s helpless limit shortens the stun after a whole combo: measured 0.82 s Fast, 0.70 s Balanced, 0.60 s Reach, 0.45 s Heavy. The numbers in the next point are from before D-105.
- **Why 8% and not more:** a Legendary Balanced combo does about 30 instead of 28. With the pet's light hit included, **every class needs four full combos to win, at every rarity, Mythic included**. A Mythic Heavy combo with the pet's hit does about 36, so it still needs four. That is why player health is 110. **Since D-100** a combo with both a Full Bloom and a wall hit does 7 more, so a player who lands those can win in three combos. That rewards skill and is the same for every rarity. Recheck this sum whenever damage or health changes.
- Looks never change timing, reach or the area a move hits. What you see is always fair to read.
- In a chase or the Wilds, pet level also helps. Rarity and level together never add more than 20%. In duels and the Arena only rarity counts.
- Ranked (update): suggested without any rarity bonus, so the ladder stays pure skill. The user decides then.

**In a fight:** the pet stays beside the target and adds a light hit (3 damage) to each fourth hit. It never attacks on its own. At zero health it rests until it has healed to 30%, and the player can fight on alone.

### 5.3 Moonbond and the ultimate

The **Bond bar** is the only extra bar on screen. It fills from landing fourth hits, Perfect Guards, stopping a thief and well-timed pet moves. It also fills slowly when you take damage, so the losing player gets a comeback chance.

1. **Press the Moonbond button when it is full.** A moonlit flash, and your pet grows into a huge spirit for 8 seconds. You take 15% less damage, and each fourth hit is followed by a light spirit strike (+4).
2. **Press it again to use that animal's ultimate, once.** The spirit then fades. If you never press it, the ultimate is lost.

Rules for every ultimate:
- **25 damage for a Common pet up to 38 for a Mythic one** if it hits fully (D-150). Epic pets and up begin with a short cutscene in which nobody can move or be hit (D-149). A clear wind-up of at least 0.7 s with its own sound.
- It can be dodged, and each one has a weakness the other player can learn.
- It is a short show, at most 2.5 s. The camera is never taken away from the player being hit.
- The 2-second and 45-damage limits still apply, whatever the rarity.
- Afterwards the pet rests and cannot use its move for 10 s.

Expected about once per player in an even fight. The bar empties after 30 s without fighting. It never fills faster for Robux, level or rarity. **Moonbond must earn its place:** if Stage 13 testers have more fun without it, show the user and ask.

### 5.4 The 60 fighting pets

**`PET_CATALOGUE.md` lists every pet (D-087):** 30 Guardians and 30 Raiders, 14 to 16 in each class, each with its pet move and its own named ultimate. It also explains the 20 kinds of ultimate and how to avoid each one.

- All 60 ultimates have their own name, look, sound and animation. Three pets share each kind, so players learn 20 answers, not 60.
- New fighting pets always use one of the four classes. A new kind of ultimate or pet move needs the user's approval.
- Workers and Harvesters have no class, pet move or ultimate.

### 5.5 Animations

**Each class (player), 4 sets:** (no fighting stance, D-106) five hits, last hit, Slam, Dash Strike, block, Perfect Guard, Breakout.
**Shared by all:** dodge, double jump, flips, getting hit, knocked down, getting up, winning, losing.
**Each fighting pet:** idle, run, light hit, pet move, growing into the spirit, ultimate, getting hit, resting. Plus one matching player animation for the ultimate, because you perform it together. Legendary pets also get their own entrance and fourth hit.
**Farm pets:** idle, run and a small farming animation only.

- D-098: the first shared set (22 animations, one for all classes) was made with Roblox Studio's AI animation tool. See `src/shared/Gameplay/AnimationIds.luau`.
- During the functional stages, use simple original animations made with Roblox's own tools. They must already have the right timing, because timing is gameplay. Final animation and effects come in art stage P5 and P6 and must keep that timing.
- Animals with similar bodies share one skeleton (12 body types, listed in `PET_CATALOGUE.md` section 6). Moves still differ.
- All animations are our own. Never copy or trace ones from another game.

## 6. How fights happen in the world

1. **A theft is the main reason to fight.** The owner is warned as soon as the thief grabs a crop.
2. **The owner chooses:** press **Fight** for the raid duel below, or chase the thief on foot. Guardians at home fight the thief either way (D-099).
3. **The chase.** A beam shows the thief, who must reach their own farm gate. The thief drops the crop when a fourth hit or Slam lands on them, their guard breaks, or they take 30 damage since picking it up. It goes straight home. **The thief is 30% slower with a crop, walking and running (D-102).**
4. While carrying, the thief cannot hit or block. They can dodge (4 s cooldown), jump and use the pet move. Dropping the crop on purpose sends it home and frees their hands.
5. **Who can be hit:** thieves, people chasing a thief, anyone carrying a stolen or giant crop, people in an Arena match, and people inside the marked Wilds. Nobody else. The hub is always safe.
6. During a chase, other players may hit the thief but nobody may hit the owner. **During a duel, nobody can help or interfere.**
7. **Losing a fight in the world:** you lie down for 3 s, then stand up at your own farm with 30 health, which grows back. **You lose nothing you own** (D-081).
8. **Healing** starts 8 s after the last hit, at 4% a second (D-030).
9. Beating the same player again within 10 minutes gives nothing.

### The raid duel (D-084, approved by the user 2026-12-16)

**The owner accepts, and both players are moved at once to a small closed arena for a 1v1. The winner gets the crop.**

| Question | Rule |
|---|---|
| Accepting | A large **Fight 1v1** button for 8 s after the grab, as long as the thief has not reached their gate. See "Making it clear" below |
| The move | A short moonlit fade, about 1 s. The duel grounds are in the same server, hidden away from the map, so there is no loading screen |
| The duel ground | About 90 × 90 studs with walls all around. Empty middle, plus a few props: 2 low walls, 1 ramp, 1 platform, 3 trees. Same layout for both sides. Three layouts at launch, picked at random |
| Start | 3-second countdown with both pets, their classes and the words **WINNER TAKES THE CROP**. Both have full health (110) and rested pets. The Bond bar starts empty. Nobody heals during a duel |
| Length | **75 s, then overtime until someone wins.** There is no draw and no win on points |
| **Overtime** | A bell, the word OVERTIME, and the walls slowly close in from 90 × 90 to 20 × 20 studs over 30 s. Props sink into the ground and the walls gently push players inward. Once the area is smallest, both lose 3 health a second, so it always ends. If both fall at the same moment, the owner wins |
| **Owner wins** | The crop goes home, plus 10% of its value in Coins (at most 5 times a day) and Defender XP. The thief cannot steal for 5 minutes |
| **Thief wins** | The crop is theirs, placed in their bag. The owner gets the seed back (A6) and loses nothing else |
| Afterwards | Both return to their own farms. Each has the lower of their health before the duel and after it, so a duel is never a free heal |
| Helpers | **None.** The idea of outside helpers is dropped |
| The owner's farm meanwhile | Fully protected during the duel and for **5 minutes** after, win or lose |
| Leaving the game | Counts as losing, for either player |
| Strength | Only rarity adds a little (5.2). Pet level and trait cards do not count |
| Not wanting to fight | Never forced. Owners can ignore the button, chase on foot, or switch duel offers off in settings |
| Same two players | At most one duel every 15 minutes, because of the A6 rule |
| Many at once | Up to 8 duels in one 16-player server |

Why both the chase and the duel: an owner who is far away or likes fair fights takes the duel. An owner standing nearby can simply catch the thief. The chase also stays because it is easy for new players and fun to watch.

**Making it clear.** Nobody may enter a duel without understanding it.

| Who and when | What they see |
|---|---|
| Thief, first time they try to steal | One card with pictures: "If you steal, the owner can challenge you to a 1v1. Win: keep the crop. Lose: it goes back." It must be confirmed once |
| Thief, every grab | Small line: "The owner can challenge you!" |
| Owner, every theft | "**NAME is stealing your Giant Stormgourd!**" with two buttons: **Fight 1v1** (winner takes the crop) and **No, I'll chase**, and an 8-second ring |
| Owner, first time | Under the buttons: "You will be moved to a small arena. If you lose, you only lose this crop." |
| Both, before the fight | The countdown screen described above |
| Both, after | One screen: who won, where the crop went, and "Your farm is safe for 5 minutes" for the owner |

Short words, large buttons, pictures before text, and the same layout on phone, PC and controller. Doing nothing never starts a duel.

**Your own giant crop (not built, see the open question in DECISIONS):** if you are knocked down while carrying your own Giant or Colossal crop, the attacker may pick it up and it then counts as stolen. If nobody does within 10 s, it goes back to your bag.

**Arena, Casual 1v1:** best of three rounds, 75 s each, equal full health at the start of every round. Rounds are part of one match, so this does not break the no-free-healing rule: you leave with the health you had at the end. When a round runs out of time, the same overtime as in the raid duel decides it.

How it is built (Stage 17, D-103): a board at the Arena opens "Find a fight" and a list of players to challenge (Level 5 and up). Both must say yes within 15 s. While you wait in line you may go on farming. Two courts (68 x 68) stand on the Arena's own floor, with low walls, so everybody can watch; nobody else can enter or hit. Both fall at the same moment: the round is played again, at most twice, then it can be a draw. Leaving or resetting loses the match. Afterwards: Rematch or Leave, and you return to the place you came from. Your farm is safe while you fight. Numbers: `Config.Arena`.

**Pet strength:** see 5.2. A better pet helps a little, and skill decides.

## 7. How it must feel

- Your own action starts on screen at once, within about 0.1 s of pressing. The server confirms the hit.
- Every hit has: a tiny pause (about 0.05 s), a clear sound, a short flash, a number and a small push. Finishers have more of each. Camera shake is small and can be switched off.
- Phones and controllers get gentle aim help: turn toward a target within 10 studs and about 35 degrees. PC gets less.
- Holding Strike continues the combo to the last hit, so phones need no fast tapping.
- Smooth and stylised. No heavy ragdoll, no realistic physics, no blood.
- Only health, dodge, pet move and the Bond bar are shown, and only during a fight.

| | PC | Phone | Controller |
|---|---|---|---|
| Strike | Click | Large button | RT |
| Block | F | Button | LB |
| Dodge / Breakout | Q | Button | B |
| Jump | Space | Standard jump button | A |
| Side dash | A twice / D twice (D-104) | Dash button while steering sideways | B while steering sideways |
| Pet move | R | Button | Y |
| Moonbond, then ultimate | G | Appears when full | D-pad up |

R also opens shop prompts in the hub. Fighting is off there, but check every clash in Stage 12.

## 8. Learning to fight

Every fighting lesson is in **`TUTORIAL.md` section 5**: choosing a fighter, the shield, chasing, the six hits, block, Slam, dodge, pet move, Moonbond, and a full practice 1v1. The first thief a player ever meets is a slow straw one, never a real player. The training yard stands beside the Arena.

## 9. Rules for the builder

- The server decides hits, damage, cooldowns, crop drops, the Bond bar and results. The client sends only button presses and direction, and plays its own animation immediately.
- The server checks distance, angle, state, rate and safe zones. It allows for lag up to 0.2 s and no more.
- One combat controller for chases, duels, the Wilds and every Arena mode. Only the rules around it change.
- All numbers live in one config file. Classes, pet moves and ultimates are data plus small effect blocks (area, line, dash, chase, pull, shield), so a new animal rarely needs new combat code.
- The server runs the duel: it moves the players, locks the crop, decides the winner and hands over the crop in one step. A crash or shutdown during a duel returns the crop to the owner.
- Before Stages 12 and 13, look up Roblox's current guidance (`get_best_practices` and the matching skills), especially Server Authority, the Input Action System and the Character Controller Library. Do not rely on memory.
- Stage 9D's single hit is built as the first Strike of this system, so it is extended later and not thrown away.

## 10. The quality gate (Stage 13)

Build it in this order and test each part before adding the next: Balanced class and hit feedback → Block and Dodge → Slam and Breakout → Gravel Hound's move → Moonbond with its ultimate → Ash Crow → the other three classes with simple test pets.

Use one duel ground as the test yard. Which stage adds what:

| Stage | Adds |
|---|---|
| 13 | Four classes, Gravel Hound and Ash Crow complete, first duel ground |
| 14 | All fighters from the Dusk, Thicket and Tide Eggs. The free choice at Level 5 |
| 15 | The raid duel with overtime and three duel grounds |
| 17 | Arena matches |
| 22 | All fighters from the Storm to Moonfall Eggs |

**Do not start Stage 14 until all of this passes and the user has played it and approved it:**

| Test | Pass |
|---|---|
| At least 6 people, 10 fights each, including phone and controller | Done |
| "I want to fight again" | 80% |
| A new player can explain the three-way guessing game after the dummies | 80% |
| Longest helpless time measured | Never above 3.3 s (D-107) |
| Average even fight | 20–40 s |
| Skilled player against a new player | Skill clearly wins, but the new player lands hits and says it felt fair |
| Phone against PC, similar skill | Neither wins more than 60% |
| Combo, Block and Slam | All three used in most fights |
| Each class against the others | None wins more than 55% |
| Legendary against Common, equal skill | Legendary wins at most 58% |
| Mythic against Common, equal skill | Mythic wins at most 60% |
| A new player in their first duel offer | Can say what happens if they win or lose |
| Each kind of ultimate | Can be avoided by a player who has seen it twice |
| With simulated lag of 150 ms | Still playable, no unfair hits |
| Tries to cheat: speed, range, cooldown, damage | All refused by the server |

If a test fails, fix the feel before adding content. A good fight with one pet is worth more than an average fight with fifteen.

## 11. Not in the launch game

Weapons, character classes, long combo lists, air combos, finishing-kill scenes, Ranked, team modes. Ranked 1v1 and team fights come as updates (D-079) and use this same system.

## Sources

- The Strongest Battlegrounds, player wiki: https://the-strongest-battlegrounds-rblx.fandom.com/wiki/Basic_Combat
- Chess Battlegrounds, official page: https://www.roblox.com/games/99178169007202

Checked 2026-12-16: about 58,000 and 2,000 people playing. Nobody on the project has played them for this file, so the user's own view of how they feel comes first.
