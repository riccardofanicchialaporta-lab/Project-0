# Missing list and progress for `docs/FINISH_PLAN.md`

Made 2026-12-22 by comparing the design documents with the code and with the running game. **Status:** answers received; the menu style still needs the user's OK. Tick a line only when it was seen working in the running game.

## Answers from the user
User, 2026-12-22 (D-119):
- **Style:** farm, crops, pets, stores: yes. Menus of the third look: **not yet**: too plain or empty, look like a website, layout is wrong. Closest example: Snipe for an Animal (its feeling, not a copy), still not childish.
- **Ranked:** leave out for now. **Team fights, Animal Farm, classes:** later updates.
- **Exclusive shop items:** looks, and some may speed up farming. Never fighting.
- **Farm expansions:** Level and Coins.
- **Night:** remove the night theme but keep the events (their rewards stay, in a daytime look).
- **ForgeGUI:** use the user's other account, open in Chrome (about 10,000 credits, said by the user): create there, download, upload to Roblox.
- **3D models:** test one pet and one egg from ForgeGUI against Claude's part-built ones; the user then chooses. *Tried 2026-12-22: ForgeGUI refuses 3D on the free plan ("Upgrade to generate 3D assets"), 0 credits used.*
- **Name:** keep Nightgarden while building; show 10 names before launch.
- **Paid pet pick that can't be used:** it stays saved and also works for a second copy or any cheaper pet.

## Part 1: UI and visual style
- [ ] All menus are still the old plain ones, with emoji as icons. New style: `docs/look_v5/` (D-120).
- [ ] The whole map is grey boxes with painted labels. Some stalls say "placeholder" or "LOCKED" (Animal shop, Battle Token shop, Animal merge).
- [ ] The night mood is still there: the game starts at night. Lighting, sky and effects must change.
- [ ] D-117: animation on everything, store menus and buildings, redesigned map.
- [ ] Pets menu has no search and no "Best for farming / fighting" buttons (check wording in SUCCESS_PLAN before building).
- [ ] No text while watching another player fight.

## Part 2: Hatching
- [x] Server logic: dice, luck, 7 variations, Huge.
- [ ] What the player sees: dice, luck climbing, egg tension, reveal with the stat boost, new real odds after the roll.
- [ ] A clear look for each variation on finished pets. Samples: 4 of 12 eggs, 12 of 105 egg pets (`tools/look_samples/9` to `11`).
- [ ] Sky effect for a Mythic hatch: not found in the code.

## Part 3: Missing features
- [ ] Legendary and Mythic pet surprises (12) and special Worker powers (6).
- [ ] "New seed!" lesson.
- [ ] All pets are placeholder balls and blocks without animations. All crops are cubes.
- [ ] Shop items marked "coming soon": effects, supporter pack, decorations, titles, trails.
- [ ] Badges.
- [ ] Carrying your own giant crop by hand (open decision).
- [ ] A paid pet pick also works for a second copy or any cheaper pet (I1, decided in D-119).
- Ranked, team fights, Animal Farm, player classes: later updates (D-119).

## Part 4: The farm
- [ ] 18 fixed spots and 2 expansions (Level 5 + 1,500 Coins, Level 10 + 6,000 Coins). Must become free planting with many steps.
- [ ] Space: a lot is 100 x 106 studs now. By calculation about 160 x 180 fits for all 16 farms without a bigger map. Not tried in the map yet.
- Grow a Garden, from the user's video, one YouTube video and the articles: raised beds with wooden borders and grass paths; plant anywhere on them; a shovel removes a plant after an "are you sure"; signs on the fence sell the next piece; big plants you walk under.
- [ ] Still to watch: youtube I03rQuIbzvI (only an advert played so far) and more videos.

## Part 5: Walking and fighting
- Measured in a public Chess Battlegrounds video: about 0.7 s per full stride, strong lean forward, wide arm swing across the chest, high knees, body rolls and bobs. That game uses the old R6 body (6 parts); ours uses R15 (15 parts), so a copy can come close but not be identical.
- [ ] Film and fix every move; two-player check.
- [ ] The stage13 check still fails (78/79: the Grip hold against the helpless limit).

## Part 6: Ultimates and pet attacks
- [ ] 60 ultimates are in the code, but none has its own finished look or sound.
- [ ] Pet normal attacks need finished looks.

## Part 7: The Robux shop
- [ ] No bundles, exclusive items or season pass.
- [ ] All product numbers are 0. The user must create the products on Roblox.
- [ ] No check of Roblox's per-country purchase rules (PolicyService).

## Part 8: The tutorial
- [ ] 28 of 61 lessons have no matching words in the code. Some may exist with other words: check each one.

## Part 9: Sounds
- [ ] About 25 standard Roblox sounds to remove. No music.

## Part 10: Every device
- [ ] Not tested on a real phone, tablet, console or controller, nor with a full server.

## Part 11: Bugs and final check
- [ ] Max Players is 60 and must be 16 (the user sets it on Roblox).
- [ ] Never tested with real people online.
