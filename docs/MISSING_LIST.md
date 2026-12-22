# Missing list and progress for `docs/FINISH_PLAN.md`

Made 2026-12-22 by comparing the design documents with the code and with the running game. **Status:** waiting for the user's answers and OK on the style (pictures: `docs/look_v3/`). Tick a line only when it was seen working in the running game.

## Answers from the user
(none yet)

## Part 1: UI and visual style
- [ ] All menus are still the old plain ones, with emoji as icons. New style: `docs/look_v3/main_screen.jpg` and `egg_menu.jpg`.
- [ ] The whole map is grey boxes with painted labels. Some stalls say "placeholder" or "LOCKED" (Animal shop, Battle Token shop, Animal merge).
- [ ] The night mood is still there: the game starts at night. Lighting, sky and effects must change.
- [ ] D-117: animation on everything, store menus and buildings, redesigned map.
- [ ] Pets menu has no search and no "Best for farming / fighting" buttons (check wording in SUCCESS_PLAN before building).
- [ ] No text while watching another player fight.

## Part 2: Hatching
- [x] Server logic: dice, luck, 7 variations, Huge.
- [ ] What the player sees: dice, luck climbing, egg tension, reveal with the stat boost, new real odds after the roll.
- [ ] A clear look for each variation on finished pets. New egg samples: `tools/look_samples/8_lynx_eggs.luau` (4 of 12 eggs).
- [ ] Sky effect for a Mythic hatch: not found in the code.

## Part 3: Missing features
- [ ] Legendary and Mythic pet surprises (12) and special Worker powers (6).
- [ ] "New seed!" lesson.
- [ ] All pets are placeholder balls and blocks without animations. All crops are cubes.
- [ ] Shop items marked "coming soon": effects, supporter pack, decorations, titles, trails.
- [ ] Badges.
- [ ] Carrying your own giant crop by hand (open decision).
- [ ] What happens with a paid pet pick that can't be spent (open decision I1).
- [ ] Ranked, team fights, Animal Farm, player classes: not built; the user decides.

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
