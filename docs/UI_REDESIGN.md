# UI redesign and new hatch (D-115, D-116)

## User's walk through the game, 2026-12-26 (his own recording, with voice): the list to work off
State: [ ] open, [x] done. "Cheap", "made by a 2 year old" and "under-stimulating" are his words. He offers more references if we ask.

**Main screen**
- [ ] Shop, Bag and Pets buttons: better pictures. **No number** behind Bag and Pets. Keep the red "!".
- [x] Bottom left (next step, Level, Luck, Coins): make it new, all of it looks cheap.
- [x] Top right (event time, Shield my farm): the same.
- [ ] Top row: fountain picture new, house picture new; the swords one is better.

**Shop**
- [x] The dark background is boring, "not like the references". Better colours everywhere, more exciting.
- [x] The gaps between the cards look bad.
- [x] Things must be bigger, so you scroll: first only Sell Anywhere, big; then Teleport Pass and Farm Shield; then the packs one at a time, to swipe through.
- [x] Packs, Looks, Pets, My looks belong at the top, not at the bottom.
- [x] The price button and the Coins sign look terrible.
- [x] Looks: bigger cards, more to scroll; the blue block man makes the game look cheap: another one.
- [x] Pets for Robux: one big pet at a time to swipe through, then the Harvesters the same way. My looks is all right.

**Eggs**
- [ ] The egg picture "does not look like an egg".
- [x] After the egg opens on a card the egg must go away; no "with your x1.2 luck" under the chance. He likes the animation.
- [x] Take the Egg luck bar away; the "3 / 120 pets" bar and the row at the bottom look bad.
- Keep: the row of eggs to swipe through, the header that takes the colour of the egg.

**Season:** all of it new. The gift pictures look cheap. The build of My Pets is the right direction, its pictures are not.

**Plaza**
- [x] The signs on the roofs (seed, green arrow) look terrible. The stands should look cooler, less calm.
- [x] The boxes with coloured blocks between the stands and at the fountain: take them away.

**State 2026-12-26 (D-157):** everything ticked is in the game. The three open points are drawn (`tools/art/icons2/icons.py`, 25 icons on one sheet) and wait for the user's yes to upload the sheet; then put its id in `ICON_SHEETS2` in `Art.luau` and in the stand pictures. The numbers behind Bag and Pets are already gone.

**Now:** the wooden board is out (D-122). The newest sample is the **seventh look** in `docs/look_v7/`. Waiting for the go-ahead to build it in the game. Nothing in the game has changed yet.

## Seventh look (newest)
- **Window:** no timber, iron or slate. A rounded window in one strong colour with a white rim and a thick dark outline, slow light rays and a faint pattern. Eggs red, Pets green, Shop purple. Tabs, Coins and the close button hang over the top edge.
- **The colour follows you:** pointing at an egg floods the window (and tints the world) with that egg's colour; the reveal floods it purple or gold.
- **Hover:** wobble, crack, hatch, rarest pet and its chance as before, plus rings, a shiny foil and a card that leans to the pointer.
- **Buying opens a full hatch scene** (about 5 to 7 s, a tap makes it 4 times faster, "Again" plays faster each time): Coins fly in, the egg lands, two dice roll, "Luck x2.1", the rarity climbs only as far as the pet you really got, a held breath, burst, pet card, NEW, collection bar, then Again or Keep. Keep sends the pet to the Pets button with a counter.
- **Special versions** (Shiny to Rainbow, Huge) get their own second hit with the farm bonus.
- **Same rules as the game:** dice, luck, pet chances and special versions follow `Config.luau` (D-111). No fake near misses: the scene never teases a better pet than the one you got.
- **Sounds:** hover, wobble, crack, Coins, dice, rarity steps, reveal, stamp, "not enough". All made by code in the page; a speaker button turns them off. The game needs real sound files (Part 9).
- **For the game:** rays, foil and circles become pictures (Roblox has no such gradients); one white flash per hatch at most, and a setting for less motion.
- **Sample only:** Meadow, Dusk and Tide always give their rarest pet, because their other pets are not drawn yet. Thicket uses the real chances.

## Sixth look (its wooden frame was turned down, D-122)
- **From the new video** (Snipe for an Animal, 74 s, on this Mac in `references/`): decorations that spill over the window's edge; one strong colour per menu; a wide banner on top of the shop; offer tiles that grow in size; window drops in, then its parts pop in one by one over about half a second; an index where every area has its own bar and reward; a side list of your animals with one "equip best" button; a season pass with a free and a paid row, tiers and quests.
- **Used now:** leafy branch with a lantern and a harvest pile on the window's corners; painted headers (Eggs red, Pets green, Shop purple); a Robux shop page with a banner, tiles that grow, and pet cards by rarity.
- **Left for later parts:** season pass and bundles (Part 7), a reward per egg group and the "best pets" button (Part 3). Both need the user's OK on what they give.
- **Not copied on purpose:** crossed-out prices and "great value" tags (only if they are true), random items for Robux (D-114: the player chooses the pet).
- **Shop page:** prices come from `Config.Shop`. The Supporter Pack is still "coming soon" in the game.
- **Models v2** (`tools/look_samples/12`): stepped soft edges, eyes with a pupil and a light spot, layered fur and feathers; eggs with ten sides, thin even glowing seams, a belt with a gem, a crown and feet. 280 to 390 parts each, so for the game they must be merged into meshes or simplified, and measured on a phone.
- **Not done:** the other eight Thicket pets still have the first model; 8 eggs and the rest of the pets do not exist yet.

## Fifth look: the egg shop that plays with you (praised, D-121)
- **Hover on an egg:** three wobbles, each stronger, with a growing crack; flash; the top flies off; the rarest pet jumps out; the chance counts down from 100% to the real 2%. About 2.3 s. Moving away closes it in 0.2 s.
- **Always something moving:** cards are dealt when the shop opens, Coins count up, eggs breathe, sparks rise, light runs over the price button, dice hop.
- **Buying:** Coins burst out and count down, the dice roll one by one and the Luck number climbs (same rule as `Config.Dice`).
- **Goals in sight:** small bars show the pets found per egg, tags say "All found" or "1 missing", and a bar shows the next Field Guide reward (40 pets, 12,000 Coins, from `Config.FieldGuide`).
- **Phone and controller:** no pointer there. Proposal: the first tap (or selecting with the stick) plays the hatch, the price button buys.
- **Files:** `egg_shop_demo.mp4`, `pet_and_egg.jpg`, `source/` (page template and pictures; needs GSAP, the fonts and the build step, which are not in git). The page to try is on this Mac in `references/new_look/egg_shop_demo.html`. Models: `tools/look_samples/11`.
- **Correction:** the Meadow Egg has 10 pets; the fourth look's pictures said 9.

## Fourth look (right direction, too plain)
- **Idea:** the feeling of Snipe for an Animal (picture cards, price on the card, a picture of every pet, black shapes for unknown ones, progress bar), made from our own world: the menu frame is the farm's timber with iron corners over dark slate.
- **Egg shop:** one tall card per egg in its own scene, best rarity, how many found, Odds button, price button. Dice row below.
- **Pets:** eggs on the left, nine pet cards with odds in the middle, the chosen pet large on the right, progress below.
- **Not childish:** square corners, no rays, stripes or outlines around letters, rarity colour only on thin borders, calm type.
- **Pets, eggs, scenes and frame are real Roblox parts** (`tools/look_samples/9` and `10`). The menu pictures are web pages (`docs/look_v4/source/`, some pictures not copied), not game code. Prices, odds and rarities match `Config.luau`; found counts are examples.

## Third look: menus and eggs (menus not approved)
- **What made the second look childish:** sunburst rays behind cards, fat slanted capitals, candy-coloured borders and headers, a rainbow row of cards, shine stripes, a huge red X, everything too big.
- **New rules:** near-black flat panels with square corners, thin lines, calm upright text (Roblox's Builder Extended and Builder Sans), off-white for the one main button, the 3D model as the only big colour, rarity as a small muted stripe. No emoji.
- **Pictures:** `main_screen.jpg`, `egg_menu.jpg`, `farm.jpg`. Menus are drawn as web pictures (`source/`), not game code. Farm, crops, Lynx and eggs are real Roblox parts (`tools/look_samples/7` and `8`). Names, prices, Levels, odds and dice match `Config.luau`.

## Second look (D-117)
- **Menus and hatch:** `docs/look_v2/ui_and_hatch.mp4` (26 s). Dark slabs with cut corners, heavy slanted white text, plain white icons, one colour per store (Sell gold, Seeds green, Eggs red). The colour comes from our own 3D crops, eggs and pets. It is a web animation, not game code; source in `docs/look_v2/source/` (needs `gsap.min.js` and the Montserrat fonts next to it; `snap.mjs` holds old scratch paths).
- **Feedback on every action:** crops jump out with dirt and a name, Giant crops shake the screen, Level up gets a banner, sold crops become flying coins, seeds fly to the Bag, coins count up, dice raise the luck one by one, the egg shakes longer before each rarer step.
- **Farm, crops and stores:** `docs/look_v2/before_after.jpg` (top left is the game now, the rest is the sample). Made with real Roblox parts by `tools/look_samples/` in a playtest, client only. Day light, wooden plots, eight crops with their own shape, four stores in a ring about 72 studs wide (they are 110 to 190 studs apart now).
- **Numbers shown** match `Config.luau`: prices, grow times, Thicket Egg odds, dice, boosts.
- **Not made yet:** sounds, phone and controller layout, the other menus, Arena and fight screens, the rest of the map.

## What the references do (measured from the user's videos in `references/`, not in git)
**Snipe for an Animal, menus:** dark panel about 60% of the screen height; bright header with a faint stud pattern and a diagonal shine; near-black outline on everything (about 6 px at 1080p); white rounded bold text with a thick dark outline; coloured cards by rarity; green buy buttons; orange-red X; the world behind is blurred; the other buttons hide while a menu is open. Unknown animals are black shapes with "???". Every egg has an Odds button.
**Main screen:** small round dark controls in Roblox's own top row; money bottom left as big outlined text, no box; event timers bottom right.
**Dice (about 3 s for 8 dice):** the world dims; all dice sit in a row, "Luck x1" on top. One by one, left to right, about 0.17 s apart, each die jumps up, spins, grows and lands with a white sparkle flash and its own "x3" above it. Then each "x3" flies up into the Luck number, which pops and changes colour (green, blue, gold, purple). The final number flies to the middle at double size, holds about 0.7 s with a full-screen colour flash, then goes back up.
**Egg (about 9 s):** the egg drops in with light rays behind it and "[1 in 8]" above. Three times it sits and shakes for about 1.5 to 2 s, then swells with a flash; the odds count up (8, 32, 80, 280), the text changes colour, and the size word jumps in from the side (BIG, LARGE, HUGE). Each wait is longer than the last. Then the animal, its name, rarity, confetti and the income ("+$96B/s"), with a Sell button.
**Also seen:** Throw an Egg (screenshot: 3 square buttons left, one big action button), Grow a Garden (Seeds / Garden / Sell on top, wooden seed shop with item pictures that grow on hover). **No video shows The Strongest Battlegrounds, Steal an Egg or the Shiny to Rainbow variants**; the small top-left controls come from the user's words and the 2026-12-20 battle recording.

## Layout, the same in all three styles
- Top left, one row next to Roblox's own buttons: Farm, Market, Arena, (Ranked goes here later, not shown), Shop, Bag, Pets, Menu. Menu holds Daily gift, Field Guide, Friends, Top players, Codes, Settings, Help.
- Bottom left: Coins and Level (tap for traits). Bottom right: the event timer. The middle stays empty.

## ForgeGUI
- Price known: 1,600 credits per GUI image; 12 icons fit on one image. Account 1: 1,106 left, refill 2027-01-13. Not published and not known: 3D model and sound prices, and anything on account 2.
- Free plan: images only, no commercial rights (plans page). Creator: 150,000 a month, commercial licence.
- Estimate, images only: icons 6, panels and buttons 10, backgrounds and banners 8, crops and seeds 3, eggs 2, pictures of 105 pets at 6 per image 18, effects 4, fight and Arena 5 = 56 images; with 40% for retries about 80 images = **about 128,000 credits**.
- Not in the estimate: 1 die, 12 eggs and 105 pets in 3D, and about 25 sounds. Make one of each first to learn the price.
- `docs/ui_styles/mock_source.html` is a picture tool only, not game code (it expects the cut icons, fonts and backdrop next to it).
