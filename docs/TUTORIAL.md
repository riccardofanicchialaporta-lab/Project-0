# Nightgarden: Tutorial

**Status:** two parts (user, 2026-12-24, `FIX_PLAN.md` section 7). Replaces the short version of 2026-12-23.
**The idea:** learn by doing. Part 1 is the farm, about 2 minutes. Part 2 follows at once: a rival teaches stealing and fighting. Then the player is free.

## 1. Rules

1. **Never teach walking, looking, jumping, sprinting or dashing.**
2. **One thin line at the top:** a moving picture of the key, at most about 6 words, dots. In the world: Glim the firefly, an arrow, a path of light.
3. **No waiting, no long walks.** The first 3 seeds grow in 6 seconds. A green button takes the player to a far place.
4. **"Skip" stands beside the line** and asks once ("Sure?"). It skips the part the player is in; they get what they need to go on.
5. **Nobody gets stuck.** A hint after 5 s, "Help me!" after 12 s: it does the step with the player. Any order of doing things works.
6. **No free pet.** The first pet comes from an egg the player opens. Robux is never mentioned.
7. The server decides every step and saves it. Every gift is given once. Leaving, dying or rejoining goes on at the same step (part 2: from his farm, or from the moment he comes back).

## 2. Part 1: the farm

| Step | Words | What the player does |
|---|---|---|
| 1 | "Take a seed!" | Key 5 or a tap on the seed bar |
| 2 | "Plant 3 seeds! 0/3" | Anywhere on the brown soil |
| 3 | "Pull them out! 0/3" | Hold, let go in the glow |
| 4 | "Sell your crops!" | "Go to the market!" button, then the one Sell stall |
| 5 | "Buy a seed!" | "Go to the seeds!" button; the lit card |
| 6 | "Open your first egg!" | "Go to the eggs!" button, an arrow over the first egg. The missing Coins are given once. The full hatch |

## 3. Part 2: the rival

**Rusty**, a cheeky farmer in a straw hat, has a small farm across the road from the player's gate (beside the farm for plots 4 and 5, where the Arena stands). Only this player sees it, and nobody else can take part. The player gets a **borrowed Wildcrown Lynx** (Level 5) until the end, so it also works below Level 5 and without a fighter.

| Step | Words | What happens |
|---|---|---|
| 1 | "Steal the golden crop!" | The same hold as a real steal. His two Guardians wake up |
| 2 | "Run home! Hit him!" | Guardians bite lightly, Rusty comes out and chases. Slower with the crop. Inside the own fence it is safe. Beaten: back to his farm, and everybody hits less |
| 3 | "Rusty wants it back!" | He walks in and takes it. "Fight 1v1!" appears like in a real raid. "No" only makes him ask again |
| 4 | "Beat Rusty!" | A real 1v1 on a court: "Punch him!", "Use your pet!", "Hold to block!". Rusty walks up and stands still between his punches, and every punch and pet attack turns to him by itself. Lost: "Again" (easier each time) or "Go on". **The crop stays the player's either way** |

- **Prize:** the golden Duskgrain, once ever. These fights give no XP, Luck or Coins.
- At the end one card: grow and sell, open land, hatch, Arena.
- "Play the rival lesson" in the Help book starts part 2 again, without a prize. Players who finished an older tutorial find it only there.
- Code: server `Tutorial/FirstSession` (steps, gifts), `Tutorial/RivalLesson` (the scene), client `FirstFiveMinutes`. Data: `Config.TutorialSteps`, `Config.Tutorial`, `Config.Rival`. A save keeps the step as a number: **never renumber**. Test: `tools/tests/tutorial_server.luau`.

## 4. Later hints

A small line with a picture at the top. It does not block clicks, goes away after 5 s, comes **once ever**, and at least **75 seconds** lie between two (urgent ones do not wait). Never in a fight, over an open menu or in the first session. Data: `Config.Lessons`.

| Hint | When | Words |
|---|---|---|
| field | The next field can be paid | "You can open a new field!" (arrow to the sign) |
| egg | An egg can be paid | "You can buy an egg!" (arrow to the eggs) |
| fightBots | Level 2, crops growing, nothing to pull | "Crops grow. Go fight a bot!" |
| luck | First Luck from a fight | "Fights fill your Luck. Open an egg!" |
| mutation | First special crop | "Rare crop! Worth much more!" |
| giant | First Giant on the farm | "So big! Pull three times!" |
| merge | A spare copy | "Two the same? Make one stronger!" |
| traits | A power can be picked | "Pick a power!" |
| ward | Level for stealing | "Shield up! Nobody gets in!" |
| steal | First time on an open farm | "Take one. Run home!" |
| defend, robbed, wilds | A thief comes, a crop is taken, the edge of the Wilds (urgent) | "Press Defend! Go fight the thief!", "You can win it back!", "Players can fight in here!" |
| block, slam, moonbond | In a fight, first time useful | "Hold to block!", "He blocks? Jump and hit!", "Your pet is ready. GO BIG!" |

- **A new Level** shows the same small line with what it opened: "Level 3! New: Duskgrain seeds".
- Two cards before the first steal and the first 1v1 explain what can be lost (`COMBAT_DESIGN.md` section 6).
- The Help book (More, then "?") keeps every hint; "Show" plays one again.
- Everything else was dropped on purpose. **Before adding a hint, ask: would a player really not find this out alone?**

## 5. Is it good enough? The test

At least 10 people, at least 4 who have never played Roblox, nobody helps them. **Not done yet.**

| Test | Goal |
|---|---|
| Finish the first session without help | 9 of 10 |
| Time for part 1 | about 2 minutes |
| Say in one sentence what the game is | 9 of 10 |
| Say "I felt lost" | at most 1 |
