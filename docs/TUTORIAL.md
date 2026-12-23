# Nightgarden: Tutorial

**Status:** built (user's decision of 2026-12-23, replaces the long version of D-088).
**The idea:** like every normal game. **At most 3 minutes, better 2.** Only the core loop, learned by doing it. Then the player is free. Everything else comes later as one tiny hint, or not at all.

## 1. Rules

1. **Never teach walking, looking, jumping, sprinting or dashing.** The key guide on the screen already shows the keys.
2. **One short line and one arrow** per step. The key to press is shown as a picture (keyboard, controller or thumb).
3. **No waiting.** The first crop is already ripe. The first three seeds grow in 10 seconds.
4. **No long walks.** A big green button takes the player to the shop and back home.
5. **"Skip" is always visible** (bottom right, one press). The first pet is still given.
6. **Nobody gets stuck,** in whatever order things are done.
7. **No selling.** Robux is never mentioned.

## 2. The first session

| Step | Words | What the player does |
|---|---|---|
| 1 | "Pull it out!" | Stands before a big ripe crop. Hold, let go in the glow |
| 2 | "Sell it!" | The trader waits at the farm gate. Coins come in |
| 3 | "Buy a seed!" | "Go to the shop!" button. A hand points at the buy button. The shop closes by itself |
| 4 | "Plant it!" | "Go home!" button. Press anywhere on the brown soil |
| 5 | "Your first pet!" | The egg opens: a Dusk Rabbit. Free to play |

- Glim the firefly and an arrow show the place. After 6 s one hint line comes, after 20 s a "Help me!" button that does the step with you.
- The menu shows only what the player has met: the Bag after the first crop, Pets after the first pet, all the rest at the end.
- The server decides each step and saves it. Leaving continues at the same step. Each gift is given once.
- No Coins and no seeds: free seeds come. Farm full, or crops sold at the Market: the step counts as done.
- A save keeps the step as a number. Old numbers of the longer version (2, 3, 8) are moved on automatically. Never renumber.

## 3. Later hints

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

## 4. Is it good enough? The test

At least 10 people, at least 4 who have never played Roblox, nobody helps them. **Not done yet.**

| Test | Goal |
|---|---|
| Finish the first session without help | 9 of 10 |
| Time for it | under 3 minutes |
| Say in one sentence what the game is | 9 of 10 |
| Say "I felt lost" | at most 1 |
