# UI redesign and new hatch (D-115, D-116)

**Now:** styles A, B and C (`docs/ui_styles/`) were too childish for the user (D-117). A second look is ready in `docs/look_v2/`, waiting for the user's OK. Nothing in the game has changed yet.

## Second look (D-117, waiting for approval)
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
