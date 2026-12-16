# Nightgarden — Combat Design

**Status:** the official fight design (D-082). The user asked on 2026-12-16 for the core fighting to be "locked" and really good, inspired by The Strongest Battlegrounds and Chess Battlegrounds.
- **Locked:** sections 1–6, the structure of the fight. Do not change it without the user's approval.
- **Tunable:** every number. Change numbers during testing and record them.
- **Final say:** the user plays the Stage 13 prototype and approves how it feels. No document can prove that a fight is fun.

This file replaces section B4 of `SUCCESS_PLAN.md`. Principles and history are in `GAME_DESIGN.md` section 9.

---

## 1. The idea in one sentence

**You and your pet fight as a pair: a few simple buttons, one clear guessing game, and one huge moment when your bond is full.**

Anyone can join a fight on their first day. Getting good takes weeks. Rank, money and pet rarity never decide it alone.

## 2. What we learned, and what we make our own

| From | Lesson | Our version |
|---|---|---|
| The Strongest Battlegrounds | A short hit string that ends in a knockdown, where jumping changes the finisher | Three hits, then one of two finishers |
| | Players can use a special dash to get up early | Breakout |
| | A big powered-up moment everyone waits for | Moonbond, shared with your pet |
| | Newcomers complain of being bullied | A hard limit on helpless time, and no reward for hunting weak players |
| Chess Battlegrounds | Five simple controls on PC, phone and console | The same actions on every device |
| | Fights that flow out of normal play (the user's own observation) | A theft becomes a fight on the spot |

Take these principles only. Never copy names, characters, move sets, animations, effects, maps, interface or sound.

**What makes ours different:** the pet partner, the farm tool in your hands, and a real reason to fight: someone is running away with your crop.

## 3. The guessing game

```
Strike  beats  Slam     (a quick hit stops the slow jump attack)
Block   beats  Strike   (hits bounce off)
Slam    beats  Block    (breaks the guard)
```

**Dodge** avoids any of them if timed well, but has a cooldown. Every fight is about reading what the other player will do next. The training dummies teach all three rules in about a minute.

## 4. The actions

Everyone fights with a farm tool, the **Duskhoe**, a glowing moonlit hoe. All tools fight exactly the same; other looks are cosmetic.

| Action | What it does | Starting values |
|---|---|---|
| **Strike** | Up to three quick hits, with a small step toward the target | 8, 8, then a 12 finisher. First hit lands 0.2 s after pressing. Range 8 studs |
| **Finisher: Push** | Third hit on the ground. Knocks the target down and away | 12 damage, 14 studs |
| **Slam** | Strike while in the air, alone or as the third hit. Knocks the target down and breaks a block | 12 damage, 0.45 s clear wind-up |
| **Dash Strike** | Strike during a dodge forward | 10 damage, no follow-up hits |
| **Block** | Stops hits from the front. Walking is slower | Takes 30% damage. Breaks on the 4th hit, then 1 s stunned |
| **Perfect Guard** | Block just before a hit lands | 0.2 s window. No damage, attacker staggers 0.6 s |
| **Dodge** | A quick burst in any direction, on the ground or in the air | 2.5 s cooldown, first 0.15 s cannot be hit |
| **Double jump, slide, flips** | Shared movement kit (D-034). Flips are looks only | Slide 0.7 s, 2 s cooldown |
| **Pet move** | Your Battle Pet uses its special move | 15 s cooldown |
| **Breakout** | Press Dodge while knocked down to spring up safely | 20 s recharge, 0.5 s cannot be hit |
| **Moonbond** | The big moment, when the bond is full | Section 5 |

**Fairness limits that always apply:**
- No player can be helpless for more than **2 seconds** in a row, whatever hits them and however many people attack.
- One string does at most **45 damage**. Then the target is released and cannot be hit for 0.5 s.
- A knocked-down player gets up after 1 s without pressing anything.
- Every attack has a visible wind-up and a sound. Nothing hits from off-screen without a warning.
- Attacking and missing leaves a short opening. Pressing wildly loses to waiting and answering.

**Health:** players 100. A full three-hit string does 28, so an even fight should last roughly 20–40 s.

**Pace:** normal speed is 50, too fast for close fights. After a hit is given or taken, both players ease to **34** and return to 50 three seconds after the last hit. Carrying a stolen or giant crop is 30, so a chaser can always catch up.

## 5. The pet partner

One of your equipped pets is marked as the **Battle Pet**. Any pet can be chosen, so farmers are never locked out. The first equipped pet is marked automatically.

- It follows, positions itself beside the target and adds a light hit (3 damage) to each of your finishers.
- It never attacks on its own, so every pet action comes from the player.
- It has its own health, 60–120 by role. At zero it rests until it has healed to 30%. The player can fight on alone.
- **Pet move by role:** Worker helps you, Guardian holds the enemy, Raider helps you get away, Harvester pulls things toward you.

| Built pet | Pet move |
|---|---|
| Dusk Rabbit | **Twin Leap:** refills your dodge and speeds you up for 2 s |
| Stoneshell Turtle | **Shell Wall:** blocks the next two hits from any side for 3 s |
| Root Mole | **Burrow:** pops up under the target after a 0.6 s dust trail and trips them |
| Ember Bee | **Cinder Cloud:** a small cloud slows anyone inside for 2.5 s |
| Lantern Fox | **Flare:** your next Strike cannot be blocked, shown by a bright glow |

### Moonbond — our signature moment

The **Bond bar** is the only extra bar on screen. It fills from landing finishers, Perfect Guards, stopping a thief and well-timed pet moves. It also fills slowly when you take damage, so the losing player gets a comeback chance.

When full, press the button: a moonlit flash, and **your pet grows into a huge spirit beside you for 8 seconds.**
- Your finishers are followed by a giant pet strike: +8 damage and a wide knockback.
- The pet move recharges at once and is stronger.
- You take 15% less damage.
- The enemy can dodge it, guard it or run. The 2-second and 45-damage limits still apply.
- When it ends, the pet rests and cannot use its move for 10 s.

Expected about once per player in an even fight. The bar empties after 30 s without fighting. It can never be bought or sped up with Robux, pet level or rarity.

This joins two earlier ideas, the Ultimate and Pet Link (D-045), into one simple mechanic. **It must earn its place:** if Stage 13 testers have more fun without it, show the user and leave it out.

## 6. How fights happen in the world

1. **A theft is the main reason to fight.** The owner is warned, the beam shows the thief, and the chase becomes a fight where they meet. No menu, no loading, no teleport.
2. **The thief drops the crop** when a finisher lands on them, their guard breaks, or they take 30 damage since picking it up. It goes straight home. In the first simple version (Stage 9D) a single hit is enough.
3. While carrying, the thief cannot Strike or Block. They can dodge (4 s cooldown), jump and use the pet move. Dropping the crop on purpose sends it home and frees their hands.
4. **Who can be hit:** thieves, people defending a theft, anyone carrying a stolen or giant crop, people in an Arena match, and people inside the marked Wilds. Nobody else. The hub is always safe.
5. A third person may only hit the thief, unless they are in the Wilds. Nobody can gang up on a defender.
6. **Losing a fight:** you lie down for 3 s, then stand up at your own farm with 30 health, which grows back. **You lose nothing you own** (D-081). A stolen crop returns to its owner.
7. **Healing** starts 8 s after the last hit, at 4% a second (D-030).
8. Beating the same player again within 10 minutes gives nothing.

**Your own giant crop:** if you are knocked down while carrying your own Giant or Colossal crop, the attacker may pick it up and it then counts as stolen. If nobody does within 10 s, it goes back to your bag.

**Arena, Casual 1v1:** best of three rounds, 90 s each, equal full health at the start of every round. Rounds are part of one match, so this does not break the no-free-healing rule: you leave with the health you had at the end. When time runs out, the higher health wins.

**Pet strength:** in the world, pet level adds at most 20% to the pet's combat effects. In the Arena all pets fight at equal strength. Only the choice of pet and skill matter.

## 7. How it must feel

- Your own action starts on screen at once, within about 0.1 s of pressing. The server confirms the hit.
- Every hit has: a tiny pause (about 0.05 s), a clear sound, a short flash, a number and a small push. Finishers have more of each. Camera shake is small and can be switched off.
- Phones and controllers get gentle aim help: turn toward a target within 10 studs and about 35 degrees. PC gets less.
- Holding Strike continues the string, so phones need no fast tapping.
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
| Moonbond | G | Appears when full | D-pad up |

R also opens shop prompts in the hub. Fighting is off there, but check every clash in Stage 12.

## 8. Learning to fight

- **Training yard** beside the Arena with three dummies: one blocks, one slams, one strikes. Beating all three takes about a minute and gives a small one-time reward.
- The first time someone's crop is stolen, one line says: "Chase them! Click to strike." (Touch and controller show their own button.)
- Each other trick is shown when it first matters, one at a time.

## 9. Rules for the builder

- The server decides hits, damage, cooldowns, crop drops, the Bond bar and results. The client sends only button presses and direction, and plays its own animation immediately.
- The server checks distance, angle, state, rate and safe zones. It allows for lag up to 0.2 s and no more.
- One combat controller for thefts, the Wilds and every Arena mode. Only the rules around it change.
- All numbers live in one config file. Moves are data, so a new pet move needs no new combat code.
- Before Stages 12 and 13, look up Roblox's current guidance (`get_best_practices` and the matching skills), especially Server Authority, the Input Action System and the Character Controller Library. Do not rely on memory.
- Stage 9D's single hit is built as the first Strike of this system, so it is extended later and not thrown away.

## 10. The quality gate (Stage 13)

Build it in this order and test each part before adding the next: Strike and hit feedback → Block and Dodge → Slam and Breakout → Battle Pet → Moonbond.

Use a plain test yard with simple shapes. **Do not start Stage 14 until all of this passes and the user has played it and approved it:**

| Test | Pass |
|---|---|
| At least 6 people, 10 fights each, including phone and controller | Done |
| "I want to fight again" | 80% |
| A new player can explain the three-way guessing game after the dummies | 80% |
| Longest helpless time measured | Never above 2 s |
| Average even fight | 20–40 s |
| Skilled player against a new player | Skill clearly wins, but the new player lands hits and says it felt fair |
| Phone against PC, similar skill | Neither wins more than 60% |
| Strike, Block and Slam | All three used in most fights |
| With simulated lag of 150 ms | Still playable, no unfair hits |
| Tries to cheat: speed, range, cooldown, damage | All refused by the server |

If a test fails, fix the feel before adding content. A good fight with one pet is worth more than an average fight with fifteen.

## 11. Not in the launch game

Extra weapons with different moves, character classes, long combo lists, air combos, finishing-kill scenes, Ranked, team modes. Ranked 1v1 and team fights come as updates (D-079) and use this same system.

## Sources

- The Strongest Battlegrounds, player wiki: https://the-strongest-battlegrounds-rblx.fandom.com/wiki/Basic_Combat
- Chess Battlegrounds, official page: https://www.roblox.com/games/99178169007202

Checked 2026-12-16: about 58,000 and 2,000 people playing. Nobody on the project has played them for this file, so the user's own view of how they feel comes first.
