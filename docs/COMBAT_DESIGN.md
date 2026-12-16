# Nightgarden — Combat Design

**Status:** the official fight design (D-082, updated 2026-12-16 by D-083 and D-084: four-hit combo, a fighting form per pet type, an ultimate per animal, and the raid duel). The user asked on 2026-12-16 for the core fighting to be "locked" and really good, inspired by The Strongest Battlegrounds and Chess Battlegrounds.
- **Locked:** sections 1–6, the structure of the fight. Do not change it without the user's approval.
- **Tunable:** every number. Change numbers during testing and record them.
- **Final say:** the user plays the Stage 13 prototype and approves how it feels. No document can prove that a fight is fun.

This file replaces section B4 of `SUCCESS_PLAN.md`. Principles and history are in `GAME_DESIGN.md` section 9.

---

## 1. The idea in one sentence

**Your pet decides how you fight: a few simple buttons, a four-hit combo, one clear guessing game, and one huge ultimate that belongs to that animal.**

Anyone can join a fight on their first day. Getting good takes weeks. Rank, money and pet rarity never decide it alone.

## 2. What we learned, and what we make our own

| From | Lesson | Our version |
|---|---|---|
| The Strongest Battlegrounds | Three hits, then a fourth that sends the enemy flying. Jumping changes the last hit | The same simple rhythm, with our own moves |
| | Every character has its own style and ultimate | Every pet type has its own fighting form, and every animal its own ultimate |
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
| **Combo** | Three quick hits, then a **fourth knockback punch or kick** | Damage by form, section 5. First hit lands 0.2 s after pressing |
| **Fourth hit** | Knocks the target down and away | 12 damage, 14 studs |
| **Slam** | Strike while in the air, alone or as the fourth hit. Knocks the target down where they stand and breaks a block | 12 damage, 0.45 s clear wind-up |
| **Dash Strike** | Strike during a dodge forward | 10 damage, no follow-up hits |
| **Block** | Stops hits from the front. Walking is slower | Takes 30% damage. A Slam breaks it at once. Normal hits break it on the **6th**, so one full combo never does. Broken: 1 s stunned |
| **Perfect Guard** | Block just before a hit lands | 0.2 s window. No damage, attacker staggers 0.6 s |
| **Dodge** | A quick burst in any direction, on the ground or in the air | 2.5 s cooldown, first 0.15 s cannot be hit |
| **Double jump, slide, flips** | Shared movement kit (D-034). Flips are looks only | Slide 0.7 s, 2 s cooldown |
| **Pet move** | Your Battle Pet uses its special move | 15 s cooldown |
| **Breakout** | Press Dodge while knocked down to spring up safely | 20 s recharge, 0.5 s cannot be hit |
| **Moonbond and the ultimate** | The big moment, when the bond is full | Section 5 |

In the guessing game of section 3, "Strike" means any hit of the combo.

**Fairness limits that always apply:**
- No player can be helpless for more than **2 seconds** in a row, whatever hits them and however many people attack.
- One combo, with pet and ultimate included, does at most **45 damage**. Then the target is released and cannot be hit for 0.5 s.
- A knocked-down player gets up after 1 s without pressing anything.
- Every attack has a visible wind-up and a sound. Nothing hits from off-screen without a warning.
- Attacking and missing leaves a short opening. Pressing wildly loses to waiting and answering.

**Health:** players 100. A full four-hit combo does 25–30, so an even fight should last roughly 20–40 s.

**Pace:** normal speed is 50, too fast for close fights. After a hit is given or taken, both players ease to **34** and return to 50 three seconds after the last hit. Carrying a stolen or giant crop is 30, so a chaser can always catch up.

## 5. Fighting forms, pets and ultimates

One of your equipped pets is marked as the **Battle Pet**. Any pet can be chosen. The first equipped pet is marked automatically.

### 5.1 Four fighting forms

**The type of your Battle Pet sets your fighting form:** how you stand, hit, dodge and finish. The buttons never change, so learning one form teaches them all.

| Form | Pet type | Style | Three hits + fourth | Time between hits | Reach | Special |
|---|---|---|---|---|---|---|
| **Bulwark** | Guardian | Slow and heavy. Holds its ground | 6, 6, 6 + 12 = 30. Fourth: two-handed shove punch | 0.30 s | 8 | Block breaks on the 7th hit, not the 6th |
| **Fang** | Raider (the attacker) | Fast and aggressive | 4, 4, 5 + 12 = 25. Fourth: spinning kick | 0.20 s | 8 | Dodge cooldown 2.2 s |
| **Grove** | Worker | Balanced. Best for new players | 5, 5, 6 + 12 = 28. Fourth: rising palm punch | 0.25 s | 8 | Pet move cooldown 13 s |
| **Reaper** | Harvester | Keeps distance with long kicks | 5, 5, 5 + 12 = 27. Fourth: wide sweeping kick | 0.27 s | 10 | The third hit pulls the target in a little |

- The forms are meant to be equally strong. If one wins clearly more, tune its numbers.
- With no pet equipped, you fight in Grove form without a pet move or ultimate.
- The Battle Pet cannot be changed during a fight. Outside fights, swapping stays free (D-073).

### 5.2 The pet in a fight

- It follows, stays beside the target and adds a light hit (3 damage) to each fourth hit.
- It never attacks on its own, so every pet action comes from the player.
- It has its own health: Guardian 120, Harvester 90, Worker 80, Raider 70. At zero it rests until it has healed to 30%. The player can fight on alone.

### 5.3 Moonbond and the ultimate

The **Bond bar** is the only extra bar on screen. It fills from landing fourth hits, Perfect Guards, stopping a thief and well-timed pet moves. It also fills slowly when you take damage, so the losing player gets a comeback chance.

1. **Press the Moonbond button when it is full.** A moonlit flash, and your pet grows into a huge spirit for 8 seconds. You take 15% less damage, and each fourth hit is followed by a light spirit strike (+4).
2. **Press it again to use that animal's ultimate, once.** The spirit then fades. If you never press it, the ultimate is lost.

Rules for every ultimate:
- About **25 damage** if it hits fully, and a clear wind-up of at least 0.7 s with its own sound.
- It can be dodged, and each one has a weakness the other player can learn.
- It is a short show, at most 2.5 s. Both players see it clearly. The camera is never taken away from the player being hit.
- The 2-second and 45-damage limits still apply.
- Afterwards the pet rests and cannot use its move for 10 s.
- Ultimates are never sold, and never stronger because of rarity, pet level or Robux.

Expected about once per player in an even fight. The bar empties after 30 s without fighting. **Moonbond must earn its place:** if Stage 13 testers have more fun without it, show the user and ask.

### 5.4 Every animal at launch

Five pets are built. **The other eleven names are proposals** that the user can change before the stage that builds them.

| Pet | Type, from | Pet move | Ultimate | How to beat the ultimate |
|---|---|---|---|---|
| **Dusk Rabbit** (built) | Worker, Meadow Egg | **Twin Leap:** refills your dodge and speeds you up for 2 s | **Moonfall Kick:** you leap off the giant rabbit and crash down feet first | Leave the glowing circle |
| **Stoneshell Turtle** (built) | Worker, Meadow Egg | **Shell Wall:** blocks the next two hits from any side for 3 s | **Mountain Drop:** the giant turtle falls and sends out a ring of stone | Jump over the ring |
| **Root Mole** (built) | Worker, Meadow Egg | **Burrow:** pops up under the target after a 0.6 s dust trail and trips them | **Rootquake:** roots burst up in a line toward the enemy | Step sideways |
| **Ember Bee** (built) | Worker, Meadow Egg | **Cinder Cloud:** a small cloud slows anyone inside for 2.5 s | **Queen's Swarm:** a burning swarm hunts the enemy for 2 s | Dodge through it at the last moment |
| **Lantern Fox** (built) | Worker, Meadow Egg | **Flare:** your next hit cannot be blocked, shown by a bright glow | **Thousand Lanterns:** lanterns circle the enemy and burst one after another | Escape through the gap between them |
| Gravel Hound | Guardian, Dusk Egg | **Grip:** bites and holds the enemy for 1 s | **Pack of Stone:** three stone hounds charge side by side | Jump, or stand between two |
| Thornback Boar | Guardian, Dusk Egg | **Brace:** your next hit taken is thrown back | **Briar Charge:** the giant boar runs straight through the enemy | Dodge sideways. It cannot turn |
| Nightwatch Owl | Guardian, Dusk Egg | **Screech:** stops an attack the enemy is starting | **Silent Dive:** the owl vanishes, then strikes from above | Watch the shadow and dodge |
| Ash Crow | Raider, Dusk Egg | **Feather Step:** you jump back and leave a cloud of ash | **Murder of Crows:** a wave of crows sweeps forward | Block it. It does little through a block |
| Shade Ferret | Raider, Dusk Egg | **Slip:** you dash behind the enemy | **Nine Shadows:** copies rush in and only one is real | The real one leaves footprints |
| Stormhorn Ram | Guardian, Storm Egg | **Headbutt:** a short push that cannot be blocked | **Thunder Charge:** the ram charges with lightning on its horns | Make it hit a wall and it is stunned |
| Phantom Fox | Raider, Storm Egg | **Fade:** you are hard to see for 1.5 s, but still hittable | **Spirit Hunt:** the fox passes through the enemy three times | Guard in the rhythm of the three passes |
| Voltfang Lynx | Raider, Storm Egg | **Pounce:** the lynx leaps and slows the enemy | **Chain Lightning Claws:** five fast slashes, then a kick | Block the first slash and it ends |
| Embercrest Rooster | Worker, Storm Egg. Farm: crops grow 15% faster | **War Cry:** your next full combo does +5 | **Daybreak:** a burst of sunlight after a long crow | Turn away or leave the light |
| Moonwool Sheep | Worker, Storm Egg. Farm: +30% size chance | **Wool Guard:** softens hits by half for 2 s | **Cloudstampede:** giant sheep bounce across the ground | Run under them as they bounce |
| Silver Stag | Harvester, Level 30 | **Hook:** antlers pull the enemy closer | **Harvest Moon Sweep:** one huge antler sweep along the ground | Jump |

The sixteen ultimates must look and play differently. No two use the same shape, sound or answer.

### 5.5 Animations

**Each fighting form (player), 4 sets:** stance, three hits, fourth hit, Slam, Dash Strike, block, Perfect Guard, Breakout.
**Shared by all:** dodge, double jump, flips, slide, getting hit, knocked down, getting up, winning, losing.
**Each animal:** idle, run, light hit, pet move, growing into the spirit, ultimate, getting hit, resting. Plus one matching player animation for the ultimate, because you perform it together.

- During the functional stages, use simple original animations made with Roblox's own tools. They must already have the right timing, because timing is gameplay. Final animation and effects come in art stage P5 and P6 and must keep that timing.
- Animals with similar bodies share one skeleton (four-legged, birds, small animals, bee, turtle). Moves still differ.
- All animations are our own. Never copy or trace ones from another game.

## 6. How fights happen in the world

1. **A theft is the main reason to fight.** The owner is warned as soon as the thief grabs a crop.
2. **The owner chooses:** press **Fight** for the raid duel below, or chase the thief on foot. Guardians at home slow the thief either way.
3. **The chase.** A beam shows the thief, who must reach their own farm gate. The thief drops the crop when a fourth hit or Slam lands on them, their guard breaks, or they take 30 damage since picking it up. It goes straight home. In the first simple version (Stage 9D) a single hit is enough, and there is no duel yet.
4. While carrying, the thief cannot hit or block. They can dodge (4 s cooldown), jump and use the pet move. Dropping the crop on purpose sends it home and frees their hands.
5. **Who can be hit:** thieves, people chasing a thief, anyone carrying a stolen or giant crop, people in an Arena match, and people inside the marked Wilds. Nobody else. The hub is always safe.
6. During a chase, other players may hit the thief but nobody may hit the owner. **During a duel, nobody can help or interfere.**
7. **Losing a fight in the world:** you lie down for 3 s, then stand up at your own farm with 30 health, which grows back. **You lose nothing you own** (D-081).
8. **Healing** starts 8 s after the last hit, at 4% a second (D-030).
9. Beating the same player again within 10 minutes gives nothing.

### The raid duel (D-084, the user's idea; the details below are Claude's proposal and wait for the user's final yes)

**The owner accepts, and both players are moved at once to a small closed arena for a 1v1. The winner gets the crop.**

| Question | Rule |
|---|---|
| Accepting | A large **Fight** button for 8 s after the grab, as long as the thief has not reached their gate. Stealing means agreeing to a duel, and the game says so before a player's first theft |
| The move | A short moonlit fade, about 1 s. The duel grounds are in the same server, hidden away from the map, so there is no loading screen |
| The duel ground | About 90 × 90 studs with walls all around. Empty middle, plus a few props: 2 low walls, 1 ramp, 1 platform, 3 trees. Same layout for both sides. Three layouts at launch, picked at random |
| Start | 3-second countdown. Both have 100 health and rested pets. The Bond bar starts empty |
| Length | One round, at most 75 s. If time runs out, the higher health wins. If equal, the owner wins |
| **Owner wins** | The crop goes home, plus 10% of its value in Coins (at most 5 times a day) and Defender XP. The thief cannot steal for 5 minutes |
| **Thief wins** | The crop is theirs, placed in their bag. The owner gets the seed back (A6) and loses nothing else |
| Afterwards | Both return to their own farms. Each has the lower of their health before the duel and after it, so a duel is never a free heal |
| Helpers | **None.** The idea of outside helpers is dropped |
| The owner's farm meanwhile | Fully protected during the duel and for 10 minutes after, win or lose |
| Leaving the game | Counts as losing, for either player |
| Fair strength | Pets fight at equal strength, as in the Arena. Trait cards are off |
| Not wanting to fight | Never forced. Owners can ignore the button, chase on foot, or switch duel offers off in settings |
| Same two players | At most one duel every 15 minutes, because of the A6 rule |
| Many at once | Up to 8 duels in one 16-player server |

Why both the chase and the duel: an owner who is far away or likes fair fights takes the duel. An owner standing nearby can simply catch the thief. The chase also stays because it is easy for new players and fun to watch.

**Your own giant crop:** if you are knocked down while carrying your own Giant or Colossal crop, the attacker may pick it up and it then counts as stolen. If nobody does within 10 s, it goes back to your bag.

**Arena, Casual 1v1:** best of three rounds, 90 s each, equal full health at the start of every round. Rounds are part of one match, so this does not break the no-free-healing rule: you leave with the health you had at the end. When time runs out, the higher health wins.

**Pet strength:** in a chase or the Wilds, pet level adds at most 20% to the pet's combat effects. In duels and the Arena all pets fight at equal strength. Only the choice of pet and skill matter.

## 7. How it must feel

- Your own action starts on screen at once, within about 0.1 s of pressing. The server confirms the hit.
- Every hit has: a tiny pause (about 0.05 s), a clear sound, a short flash, a number and a small push. Finishers have more of each. Camera shake is small and can be switched off.
- Phones and controllers get gentle aim help: turn toward a target within 10 studs and about 35 degrees. PC gets less.
- Holding Strike continues the combo to the fourth hit, so phones need no fast tapping.
- Smooth and stylised. No heavy ragdoll, no realistic physics, no blood.
- Only health, dodge, pet move and the Bond bar are shown, and only during a fight.

| | PC | Phone | Controller |
|---|---|---|---|
| Strike | Click | Large button | RT |
| Block | F | Button | LB |
| Dodge / Breakout | Q | Button | B |
| Jump | Space | Standard jump button | A |
| Slide | Ctrl | Appears while running | Press right stick |
| Pet move | R | Button | Y |
| Moonbond, then ultimate | G | Appears when full | D-pad up |

R also opens shop prompts in the hub. Fighting is off there, but check every clash in Stage 12.

## 8. Learning to fight

- **Training yard** beside the Arena with three dummies: one blocks, one slams, one strikes. Beating all three takes about a minute and gives a small one-time reward.
- The first time someone's crop is stolen, one line says: "Chase them! Click to strike." (Touch and controller show their own button.)
- Each other trick is shown when it first matters, one at a time.

## 9. Rules for the builder

- The server decides hits, damage, cooldowns, crop drops, the Bond bar and results. The client sends only button presses and direction, and plays its own animation immediately.
- The server checks distance, angle, state, rate and safe zones. It allows for lag up to 0.2 s and no more.
- One combat controller for chases, duels, the Wilds and every Arena mode. Only the rules around it change.
- All numbers live in one config file. Forms, pet moves and ultimates are data plus small effect blocks (area, line, dash, chase, pull, shield), so a new animal rarely needs new combat code.
- The server runs the duel: it moves the players, locks the crop, decides the winner and hands over the crop in one step. A crash or shutdown during a duel returns the crop to the owner.
- Before Stages 12 and 13, look up Roblox's current guidance (`get_best_practices` and the matching skills), especially Server Authority, the Input Action System and the Character Controller Library. Do not rely on memory.
- Stage 9D's single hit is built as the first Strike of this system, so it is extended later and not thrown away.

## 10. The quality gate (Stage 13)

Build it in this order and test each part before adding the next: Grove form and hit feedback → Block and Dodge → Slam and Breakout → pet move → Moonbond with one ultimate → the other three forms → the other four built ultimates.

Guardian, Raider and Harvester pets do not exist yet in Stage 13, so use simple test pets for their forms. Use one duel ground as the test yard. Which stage adds what:

| Stage | Adds |
|---|---|
| 13 | Four forms, five built pets with moves and ultimates, first duel ground |
| 14 | The five Dusk Egg pets with moves and ultimates |
| 15 | The raid duel, with three duel grounds |
| 16 | Silver Stag |
| 17 | Arena matches |
| 22 | The five Storm Egg pets |

**Do not start Stage 14 until all of this passes and the user has played it and approved it:**

| Test | Pass |
|---|---|
| At least 6 people, 10 fights each, including phone and controller | Done |
| "I want to fight again" | 80% |
| A new player can explain the three-way guessing game after the dummies | 80% |
| Longest helpless time measured | Never above 2 s |
| Average even fight | 20–40 s |
| Skilled player against a new player | Skill clearly wins, but the new player lands hits and says it felt fair |
| Phone against PC, similar skill | Neither wins more than 60% |
| Combo, Block and Slam | All three used in most fights |
| Each form against the others | None wins more than 55% |
| Each ultimate | Can be avoided by a player who has seen it twice |
| With simulated lag of 150 ms | Still playable, no unfair hits |
| Tries to cheat: speed, range, cooldown, damage | All refused by the server |

If a test fails, fix the feel before adding content. A good fight with one pet is worth more than an average fight with fifteen.

## 11. Not in the launch game

Weapons, character classes, long combo lists, air combos, finishing-kill scenes, Ranked, team modes. Ranked 1v1 and team fights come as updates (D-079) and use this same system.

## Sources

- The Strongest Battlegrounds, player wiki: https://the-strongest-battlegrounds-rblx.fandom.com/wiki/Basic_Combat
- Chess Battlegrounds, official page: https://www.roblox.com/games/99178169007202

Checked 2026-12-16: about 58,000 and 2,000 people playing. Nobody on the project has played them for this file, so the user's own view of how they feel comes first.
