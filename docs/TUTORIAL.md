# Nightgarden — Tutorial

**Status:** official tutorial design (D-088). The user asked on 2026-12-16 for a tutorial that explains everything, in the simplest possible way.
**The test for every line here: would someone who has never played Roblox in their life understand it?** Think of a grandparent or a seven-year-old.

---

## 1. The big idea

**Show it, let them do it, celebrate. Then move on.**

Nobody can learn the whole game at once. So the tutorial has two parts:
1. **The first five minutes** teach only the basics: look, walk, pull, plant, sell, get a pet.
2. **Small lessons** teach everything else, one at a time, at the exact moment it matters.

Together they cover the whole game (section 5 lists every lesson). Players never feel they are in a tutorial.

## 2. Your guide: Glim

A small glowing firefly called **Glim** flies beside every new player.
- Glim flies to the right place and waits. If you go the wrong way, Glim comes back to fetch you.
- Glim points, nods, cheers and shows things. Glim never gives a speech.
- Glim is not a pet, cannot be lost and leaves when the basics are done. It returns for each new lesson.

## 3. The rules of simple

1. **Pictures before words.** Every lesson must make sense with the text hidden.
2. **At most 7 words on screen**, everyday words only. Never "inventory", "mutation" or "cooldown" without showing what it is.
3. **Show the movement, not the name of a button.** A see-through hand on the screen does it first. On a phone it slides a thumb. On a computer it shows a small picture of the real keyboard or mouse with the right part lit. On a controller it shows the controller. Never write only "Press E".
4. **One thing at a time.** Everything else is dimmed or hidden until it is needed. New players do not see buttons for things they have not met.
5. **The player does it.** A lesson ends when they have done it themselves, not when they press "OK".
6. **You cannot fail.** Nothing is lost, there is no timer, and wrong tries are free.
7. **Every success feels good:** a sound, sparkles and a small reward.
8. **Read aloud** (not built): a small speaker button reads each line. All text is ready for translation.
9. **No selling.** Robux is never mentioned in a lesson.

**When someone is stuck:**

| After | Help |
|---|---|
| 0 s | An arrow bounces over the place and a path of light leads to it |
| 10 s | One short hint line under the words; the picture keeps showing the movement |
| 30 s | A **"Help me!"** button. Glim takes you to the place and does it with you |
| Any time | Nothing can block you: no seeds and no Coins at the shop = free seeds; a full farm = that step counts as done |

**For people who know games:** a small "Skip" button at the bottom right (press it twice) ends the first session. The present is still given.

## 4. The first five minutes

The player starts on their own farm. Times are goals, not limits.

| Step | On screen (words) | What the player sees and does |
|---|---|---|
| Walk | "Walk to the big crop!" | The game opens with the camera on a big ripe crop. The keys or the thumb stick move. An arrow and a path of light lead to a ripe crop |
| 1 | "Pull it out!" | The picture shows holding down and letting go in the glow. POP |
| 2 | "Plant a seed!" | Stand **anywhere on the brown soil** and press. No squares |
| 3 | "Watch it grow!" | The first three seeds grow in 15 s. Then: pull them all |
| 4 | "Sell them!" | A trader waits at the gate. Crops go, Coins rain in |
| 5 | "A present!" | An egg: it shakes, cracks, and out comes a Dusk Rabbit |
| 6 | "Let's buy seeds!" | The path of light leads to the Seed Shop (with "Run! It is faster."). A hand points at the button |
| 7 | "Go home and plant!" | The path leads back. The player plants alone |
| 8 | "You did it!" | Four pictures in a circle: **plant, pull, sell, upgrade**. Then Glim flies off |

**"Look around!"** (a moving mouse or thumb) shows at any step when the place is not on the screen for a moment. The step is saved on the server. Leaving at any step continues at the same one; the present is given only once.

## 5. Every other lesson

Each lesson appears the **first time** it matters. Each takes 5–30 seconds.

Words, pictures and order are data: `Config.Lessons`. The moments are in the client `FirstFiveMinutes` (farm) and `Combat/CombatHud` (fights).

### Your farm

| Lesson | When | Words |
|---|---|---|
| New seed | A Level opens a new crop | "New seed! Try it!" with the crop, its price, time and sale value as pictures; the light leads to the shop |
| Sizes | First Large or bigger | "Bigger means more Coins!" |
| Special crops | First mutation | "Lucky! Worth much more!" |
| Giant | First Giant on the farm | "So big! Pull three times!" |
| Lightpillar | First one | "Something rare grew there!" |
| Bigger farm | The next field can be paid (ten fields, bought at the sign) | "Make your farm bigger!" |
| Glow Time (there is no night, D-125) | First one | "Glow Time! Lucky crops!" |
| Weather | First weather | "Weather! It changes your crops!" |
| Harvest Festival | First one | "Harvest Festival! Crops go wild!" |

"Sold out" needs no lesson: the Seed Shop shows a clock on the card. Crops that grew while away are shown by the welcome card.

### Your pets

| Lesson | When | Words |
|---|---|---|
| Egg | Can pay for one | "Get a new friend!" |
| Egg Luck (D-123) | First fight reward in the bar | "Fights fill your Luck. Open an egg!" |
| Choosing pets | Second pet | "Four can help you!" |
| Favourite crop | First pet on its crop | "It loves this crop!" |
| Keeping a pet safe | First Rare or better | "Lock it. Keep it forever!" |
| Merging | First spare copy | "Two the same? Make one stronger!" |
| Harvest pet / Guardian | First one out | "It pulls crops for you!" / "It fights thieves at your farm!" |

### Stealing, defending and fighting

Nothing here happens before Level 5. Fights are punches, kicks and dashes (D-100), never dice. Practice is against the five Arena bots, which take nothing.

| Lesson | When | Words |
|---|---|---|
| Fight a bot | Crops are growing, nothing to pull | "Crops grow. Go fight a bot!" |
| Arena | First visit | "Fight for fun. Lose nothing!" |
| Hitting | First fight | "Keep hitting: hit 6 is BOOM!" |
| Endings | After combos, one per time | "Last hit standing: air ball!", "Hold Jump, last hit: up they go!", "Last hit in the air: SMASH!" |
| Full Bloom | After a combo | "Wait for the glint, then hit!" |
| Blocking / slam | First hits taken / first blocker | "Hold to block!" / "He blocks? Jump and hit!" |
| Getting up | First knockdown | "Roll up fast!" |
| Pet move / Moonbond | First time ready | "Your pet can help!" / "Your pet is ready. GO BIG!" |
| The shield (Ward) | First time it can be raised | "Shield up! Nobody gets in!" |
| Stealing | First time near someone's ripe crop | "Take one. Run home!" |
| You can be challenged | Before the first steal | "Steal? They can fight you 1v1!" |
| A thief | First thief on the farm | "Press Defend! Go fight the thief!" |
| You were robbed | First theft | "You can win it back!" |
| Lost a fight | First loss | "You keep all your things!" |
| The Wilds | First time at the edge | "Players can fight in here!" |

### Moving, friends and goals

| Lesson | When | Words |
|---|---|---|
| Double jump / side dash | After some time walking | "Jump again in the air!" / "Tap twice: dash aside!" with moving keys |
| Levels | Each level up | The Level card: what it opened, as pictures |
| Powers (traits) | Level 10 | "Pick a power!" |
| Locked things | Level 3 | "Locked! Reach its Level first." |
| Field Guide | 5th new find | "Collect them all!" |
| Daily gift / jobs | Second day / after it | "A gift every day!" / "Three small jobs. Nice prizes!" |
| Friends / crew | A friend joins / first invite | "Together you earn more!" / "They can help on your farm!" |
| Helping | First time made a Helper | "Plant and pull for your friend!" |
| Blocking invites | First invite card | "Don't want invites? Tap Block." |
| Top menu | After the first session | "Your buttons are up here!" |
| Settings / Codes / Shop | First opened | "Make the game feel right for you!" / "Got a code? Put it here!" / "You can earn it all by playing!" |

**Dropped or merged for launch:** Perfect Pull (the pull step's picture teaches it), Essence (not in the game), the Level 15 choice (the pet card itself asks), the straw thief and the practice 1v1 (the bots do this), "Inside is safe" (part of The Wilds), Leaderboards.

Updates such as Ranked, the Animal Farm and team fights bring their own lessons in the same style.

## 6. How lessons behave

- **One at a time.** If several are due, they wait in line. About 40 seconds pass between two lessons (6 for urgent ones, such as a thief). The most important one goes first.
- Never during a fight, a chase or another lesson.
- A tap closes a lesson. It never comes back by itself, also after rejoining; the Help book keeps it.
- **Help book:** a "?" Help button, always in the More list of the top-left menu (D-113). It shows every lesson as a picture, and any can be played again with "Show". Locked ones show when they open. It also says that Ranked and the Animal Farm come in an update.
- **Lessons point at their button (D-113):** when a lesson is about a menu button, that tile glows for a few seconds. A tile inside More makes the More button glow. A lesson card never opens on top of an open menu panel.
- The next-step line stays until Level 10; after that it shows only urgent things.

## 7. Rules for the builder

- **Every stage ships its own lessons.** A feature without its lesson is not finished. Stage 24 only checks that everything fits together.
- Lessons are data: trigger, words, picture or movement, goal, reward. One lesson system runs them all.
- The server decides when a lesson is complete and gives each reward once. Finished lessons are saved. Rejoining continues at the same step.
- Returning players from before the tutorial skip the basics.
- Existing parts to build on: the next-step line, the green beam and the tutorial board.
- Record each step with time taken and where people stop.

## 8. Is it good enough? The test

At least **10 people, and at least 4 who have never played Roblox**, including one child and one person over 50. Nobody may help them or explain anything.

| Test | Goal |
|---|---|
| Finish the first five minutes without help | 9 of 10 |
| First crop pulled within 30 s, first pet within 2 min 30 s | 8 of 10 |
| Explain the game in one sentence afterwards | 9 of 10 |
| **With the text hidden**, finish the first five minutes | 7 of 10 |

**Status (2026-12-21, Stage 24A):** this test with real people has **not been done yet**. The new top-left menu, the Help book and the Settings lessons were checked only by scripts and screenshots.
| After the Level 5 lessons, say what happens if you win or lose the 1v1 | 9 of 10 |
| Say "I felt lost" at any point | At most 1 |

Every place where someone stops is fixed and tested again. If a lesson needs more words, the game is too complicated there. Simplify the game, not the sentence.
