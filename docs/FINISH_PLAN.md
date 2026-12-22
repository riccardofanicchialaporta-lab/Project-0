# FINISH PLAN — the user's prompt, word for word (Riccardo, 2026-12-22)

Rules for this file: never change the user's text below. Progress, answers and the missing list go in `docs/MISSING_LIST.md`.

---

Finish Nightgarden and make it launch-ready at the quality of the best Roblox games. When you're done, every planned feature is in the game, works, looks flawless and feels great to play.

My wishes are the bold line in each part. Deliver them exactly: don't change, weaken or skip any. The points below each one explain how to get there. If a point conflicts with a wish, the wish wins. If something is unclear or impossible, ask me.

# Before you build

1. Take over the redesign session S27; that chat is closed. Save this whole prompt as docs/FINISH_PLAN.md.
2. Study the references, then compare the design documents with the running game. List everything missing, half done or still a placeholder.
3. Ask me all your questions in one go, as short multiple-choice questions with your recommendation first. Include:
   - Ranked belongs with the small controls in the top left, but it was planned for after launch. Build it now or leave it out for now?
   - Should team fights, the Animal Farm and player classes be in the finished game, or come in later updates?
   - Should exclusive shop items be looks only, as decided earlier, or something else?
   - Should farm expansions need only a Level, or a Level and Coins as they do now?
   - Without the night feel, what happens to the night bonuses, Voidbloom, the Harvest Moon and the game's name?
   - How should we use the ForgeGUI credits? Show me the real balance and the cost of each option. At the last check I had 1,106 credits until 13 January, and one image cost 1,600.
   - Anything else that is unclear.
4. Show me one picture each of the new main screen, one menu and the farm. Wait for my answers and my OK on the style.
5. Then complete every part in order. Decide small things yourself. Ask again only if a wrong guess would change the game or waste a lot of work, and continue with other parts while you wait.

# References

- UI, dice and hatching: my recordings in references/ and the notes in docs/UI_REDESIGN.md
- Farm and map: "Registrazione schermo 2026-12-22 alle 13.04.14.mov" and "Registrazione schermo 2026-12-22 alle 13.36.53.mov" in the project folder
- Fighting: my filmed moves in the moves folder
- Walking: Chess Battlegrounds. Use the recordings in references/chess_walk if they exist; otherwise find public videos and pictures.

Study them frame by frame: layout, colours, timing, motion and feedback. Take as much inspiration from them as possible, and create our own art, names and animations. If you can't watch a video, tell me instead of guessing.

# How to make things

- Write all animations and game logic in code.
- Use ForgeGUI for everything visual (images, icons, UI art, models, effects) and for all sound effects. I approve it for the whole game. Log every asset in docs/FORGEGUI_ASSET_LEDGER.md. Never buy credits.

# Part 1: UI, GUI and visual style

**Completely revamp the UI and GUI until they look flawless and every control works. The newest look (docs/look_v2) is heading in the right direction, but it is still too childish. Remove the night feel. Keep the screen uncrowded, with few buttons and the small controls (Ranked, shop, base and so on) in the top left, as in The Strongest Battlegrounds. Keep it as functional as Steal an Egg and Snipe for an Animal.**

- Identify what makes the look childish, such as very round shapes, thick outlines, bubbly fonts, candy colours or too much bounce, and replace it with a more mature style.
- Remove the night mood from the UI, map, lighting, sky, farms and effects.
- Complete the rest of D-117: animation on everything, redesigned store menus and buildings, and a redesigned map.
- Compare every screen side by side with the references. Redo any screen that looks weaker or more childish.

# Part 2: Egg hatching

**Make hatching as exciting and addictive as the moment after you snipe an animal in Snipe for an Animal. Players roll dice before the egg hatches to multiply their luck, and higher Levels roll more dice. Pets can be Shiny, Silver, Gold, Diamond, Ruby, Disco, Rainbow and similar, and also Huge. The rarer the variation, the better the pet and its stats, so a Huge Gold pet beats its normal version.**

- The server already handles dice, luck and variations. Keep that logic and rebuild the whole experience players see.
- Let the luck climb with each die, build tension around the egg, then deliver a powerful reveal. Rarer results get a bigger one.
- Make every variation recognisable at a glance, and show its stat boost in the reveal.

# Part 3: Missing features

**Finish the game so that everything is in.**

- Build everything on your missing list, following my answers. Include the Legendary and Mythic pet surprises, the special Worker powers and the "New seed!" lesson.
- Replace the block pets and every other placeholder with finished art in one consistent style.

# Part 4: The farm

**Let players expand their farm as they level up, so they can plant more seeds. Give them much more space, and let them plant anywhere on their land. Use the mechanics of Grow a Garden. Study my new video, and find more Grow a Garden videos that show how all of it works.**

- Replace today's 18 fixed spots with free planting. Start with a clearly bigger farm and add many expansion steps.
- Begin with these, then find more:
  https://www.youtube.com/watch?v=uX8lgfFY__4
  https://www.youtube.com/watch?v=I03rQuIbzvI
  https://beebom.com/how-to-expand-plot-in-grow-a-garden-roblox
  https://bloxodes.com/wiki/grow-a-garden/plot-expansions
- Check every planting on the server. Keep stealing, Helpers, Workers, Harvesters, giant crops and saving working, and preserve everything in old saves.
- Make sure every farm fits on the map at full size.

# Part 5: Walking, movement and fighting

**Make the walking as similar to Chess Battlegrounds as possible. Change any movement that feels off, looks bad or looks vibe coded. Movement must be excellent, and so must fighting.**

- Match the walk's speed, acceleration, stopping, turning, step rhythm, lean, arm swing and camera.
- Film every move from the side and from behind. List every flaw, fix or rebuild it, then film again until no flaw is left.
- Keep the move set from my videos and the air ball. Confirm with two players that each sees the other's moves correctly.

# Part 6: Ultimates and pet attacks

**Put every ultimate in the game and make it look amazing, along with the pets' normal attacks. The rarer the pet, the better the visuals. Never make them overstimulating or excessive. They need to be perfect.**

- Give each attack one clear idea that fits the animal, a few matching colours, and a clean build-up, impact and ending.
- Show rarity through better detail, shapes and finish, not through more particles, flashing or shaking.
- Set the style with one Common, one Epic and one Mythic, then make the rest. Film every one in a real fight.

# Part 7: The Robux shop

**Build the perfect shop, one that makes people want to buy. Include bundles, exclusive items and a season pass.**

- Learn from the shops of today's top Roblox games. Give every item a beautiful preview, a clear price and a satisfying moment after buying.
- Keep the safe purchase system: every purchase is saved first and granted once. Test buying twice, leaving mid-purchase, a failed save, owning part of a bundle and the season ending.
- Put the proposed prices, and everything I must create on Roblox, in docs/CREATE_SHOP_PRODUCTS_TASK.md.

# Part 8: The tutorial

**Make the tutorial perfect.**

- Follow docs/TUTORIAL.md and match every lesson to the finished game. Someone who has never played Roblox must understand it and have fun without help.
- Make sure nobody gets stuck by skipping, doing things in the wrong order, dying or rejoining.

# Part 9: Sound effects

**Remove every current sound effect and create new ones with ForgeGUI. Don't put them everywhere. Use them only where they make the game more exciting and actually better.**

- This replaces the rule in D-116 that every button has a sound.
- Make the sounds fit together, start exactly with their action, follow the volume setting and stay pleasant when repeated.
- Give me a list of every sound and how to trigger it.

# Part 10: Every device

**Once everything above is finished, optimise the game for phone, iPad, PC, console and controller, including all the binds.**

- Map every action to a key, a controller button and a touch button, with no gaps or clashes. Everything must work with only touch or only a controller, and button icons must match what the player is using.
- Make every screen fit every screen size, with nothing cut off or overlapping.
- Make it run smoothly with a full server, even on weak phones. Measure, fix the slowest things first, and show me the numbers before and after.

# Part 11: Bugs and final check

**Find every bug you can and fix it. Make no mistakes.**

- Run every saved test and play every feature. Try to break the game with spam clicking, leaving mid-action, old saves, and 2 and 3 players.
- Have nightgarden-reviewer-high review purchases, saving, planting, stealing and fighting with fresh eyes.
- Fix lost progress and purchases first, then crashes, broken features and visuals. Add a test for every bug where possible.
- Confirm in the running game that everything on your missing list is in.

# Fair rewards, in every part

**Give players lots of rewards and effects. Always show the real odds, never fake a "nearly won", and never push kids to pay. Roblox has rules on this, and players stay longer when the game feels fair.**

- After the dice roll, show the new real odds. Test that the odds shown match the server's rolls.

# After every part

- Check the result in the running game at PC and phone sizes. Then reread the wish and confirm that all of it is there.
- Run the related tests, commit and push. Update the top of docs/PROJECT_STATUS.md so a new chat can continue.
- The repo is public, so never commit my videos. Don't publish the game.

# Finished when

Every wish is in the running game, every saved test passes in one full run after the last change, a complete playthrough has no console errors, and no known serious bug is left.

Then tell me in simple words what changed, what is still open, what I must do on Roblox, and what to test with real people and devices. Include before and after pictures.

Make visuals look better.
