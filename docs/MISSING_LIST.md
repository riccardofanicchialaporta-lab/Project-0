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
- **3D models:** made in code by Claude (D-121). ForgeGUI refuses 3D on the free plan.
- **Name:** keep Nightgarden while building; show 10 names before launch. Ideas (2026-12-23, not checked whether they are free): Crops & Claws, Harvest Rumble, Plant & Punch, Raid My Farm, Sprout Brawl, Moonbond Farm, Pets & Plots, Grow and Fight, Crop Clash, Farm Rascals.
- **Paid pet pick that can't be used:** it stays saved and also works for a second copy or any cheaper pet.

## Part 1: UI and visual style
- [x] Menus in the new bright look (D-124). Still old: the Seed Shop panel and the seed bar have no crop pictures.
- [x] (D-129) The whole map was grey boxes with painted labels. Some stalls say "placeholder" or "LOCKED" (Animal shop, Battle Token shop, Animal merge).
- [x] (D-125) The night mood was still there: the game starts at night. Lighting, sky and effects must change.
- [x] (2026-12-23, D-124, D-129) D-117: moving menus, store menus and buildings, redesigned map.
- [x] (2026-12-23) Pets menu has no search and no "Best for farming / fighting" buttons (check wording in SUCCESS_PLAN before building).
- [x] (2026-12-23, seen with three players and on the phone size) No text while watching another player fight.

## Part 2: Hatching
- [x] Server logic: dice, luck, 7 variations, Huge.
- [x] (D-123, D-126) What the player sees: punches instead of dice, luck climbing, egg tension, reveal with the stat boost, new real odds after the roll.
- [x] (2026-12-23: every finished pet takes all 7 looks, `PetKit.Dress`) A clear look for each variation on finished pets. Older samples: 4 of 12 eggs, 12 of 105 egg pets (`tools/look_samples/9` to `11`).
- [x] (built 2026-12-23) Sky effect for a Mythic hatch: not found in the code.

## Part 3: Missing features
- [x] (2026-12-23, D-134, all seen in the game) Legendary and Mythic pet surprises (12) and special Worker powers (6).
- [x] (2026-12-23) "New seed!" lesson: the "Level 5! New: ..." card says it.
- [x] All 120 pets have finished models (seen in the game 2026-12-22). Crops are finished models now (8 crops, 6 looks each).
- [x] (2026-12-23, D-133) Shop items marked "coming soon": effects, supporter pack, decorations, titles, trails.
- [x] (2026-12-23, their Roblox numbers are still 0) Badges.
- [ ] Carrying your own giant crop by hand (open decision).
- [x] (2026-12-22) A paid pet pick also works for a second copy or any cheaper pet (I1, decided in D-119).
- Ranked, team fights, Animal Farm, player classes: later updates (D-119).

## Part 4: The farm
- [x] (D-130) Was: 18 fixed spots and 2 expansions (Level 5 + 1,500 Coins, Level 10 + 6,000 Coins). Must become free planting with many steps.
- [x] (D-130) Space: a lot was 100 x 106 studs now. By calculation about 160 x 180 fits for all 16 farms without a bigger map. Not tried in the map yet.
- Grow a Garden, from the user's video, one YouTube video and the articles: raised beds with wooden borders and grass paths; plant anywhere on them; a shovel removes a plant after an "are you sure"; signs on the fence sell the next piece; big plants you walk under.
- [ ] Still to watch: youtube I03rQuIbzvI (only an advert played so far) and more videos.

## Part 5: Walking and fighting
- Measured in a public Chess Battlegrounds video: about 0.7 s per full stride, strong lean forward, wide arm swing across the chest, high knees, body rolls and bobs. That game uses the old R6 body (6 parts); ours uses R15 (15 parts), so a copy can come close but not be identical.
- [x] (2026-12-23: filmed, two and three players checked. Small flaw left: the feet sink for about 2 frames after a double jump) Film and fix every move; two-player check.
- [x] (2026-12-23: 79 of 79) The stage13 check failed (the Grip hold against the helpless limit).

## Part 6: Ultimates and pet attacks
- [x] (2026-12-23; the sounds wait for the upload, `docs/SOUNDS.md`) 60 ultimates with their own finished look and sound.
- [x] (2026-12-23, 16 moves) Pet normal attacks need finished looks.

## Part 7: The Robux shop
- [x] (2026-12-23, D-133) No bundles, exclusive items or season pass.
- [ ] All product numbers are 0. The user must create the products on Roblox.
- [x] Roblox's per-country rule is about random items for Robux. Nothing random is sold for Robux, and no pack or pass gives Coins (Coins buy eggs), so no check is needed (looked at 2026-12-23).

## Part 8: The tutorial
- [x] (2026-12-23, D-132: the long lesson list is gone; 5 steps and 16 small hints) 28 of 61 lessons have no matching words in the code. Some may exist with other words: check each one.

## Part 9: Sounds
- [x] (2026-12-23, D-131) About 25 standard Roblox sounds to remove. No music.

## Part 10: Every device
- [ ] Checked on simulated screens (phone, iPad, PC). Not tested on a real phone, tablet, console or controller, nor with a full server.

## Part 11: Bugs and final check
- [ ] Max Players is 60 and must be 16 (the user sets it on Roblox).
- [ ] Never tested with real people online.
