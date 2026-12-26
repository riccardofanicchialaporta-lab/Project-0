# Task for Riccardo's Claude: create the shop items on Roblox (NOT DONE yet)

**Why:** Stage 24B (D-114) built the Robux shop. The game can only sell an item after it exists on Roblox, and only the game's owner can create it. Riccardo owns the game, so this must be done from **Riccardo's account** (or the group, if the game has moved to one). Until then every item in the shop shows "Not available yet" and the game never shows a Roblox buy window.

**Where the ids go:** `src/shared/Gameplay/Config.luau`, the block `Config.Shop`. Each item has `id = 0`. Replace the 0 with the number Roblox gives. Nothing else in the code needs to change.

## The 22 items to create

All prices are B9's starting prices (PROVISIONAL, D-114). Keep the names short and plain. Pick a simple icon for each (a pet picture or a plain symbol). Do not use another game's names or art.

| # | Name on Roblox | Type | Price (Robux) | What the player gets | Config key |
|---|---|---|---|---|---|
| 1 | Fifth pet slot | **Game pass** | 299 | One more pet out at once (5 instead of 4). Once, kept forever. | `Config.Shop.passes.FifthPetSlot` |
| 2 | Fighter pet (Common) | Developer product | 99 | One Common Guardian or Raider the player picks. Normal kind, Level 1. | `Config.Shop.products.FighterCommon` |
| 3 | Fighter pet (Uncommon) | Developer product | 149 | Same, Uncommon | `Config.Shop.products.FighterUncommon` |
| 4 | Fighter pet (Rare) | Developer product | 249 | Same, Rare | `Config.Shop.products.FighterRare` |
| 5 | Fighter pet (Epic) | Developer product | 499 | Same, Epic | `Config.Shop.products.FighterEpic` |
| 6 | Fighter pet (Legendary) | Developer product | 999 | Same, Legendary | `Config.Shop.products.FighterLegendary` |
| 7 | Fighter pet (Mythic) | Developer product | 1999 | Same, Mythic | `Config.Shop.products.FighterMythic` |
| 8 | Harvester pet (Rare) | Developer product | 399 | One Rare Harvester the player picks (also sold for Coins) | `Config.Shop.products.HarvesterRare` |
| 9 | Harvester pet (Epic) | Developer product | 699 | Same, Epic | `Config.Shop.products.HarvesterEpic` |
| 10 | Harvester pet (Legendary) | Developer product | 1199 | Same, Legendary | `Config.Shop.products.HarvesterLegendary` |
| 11 | Harvester pet (Mythic) | Developer product | 1999 | Same, Mythic | `Config.Shop.products.HarvesterMythic` |
| 12 | Look (79) | Developer product | 79 | One look the player picks: Spark Trail, Flower Steps, Gold Rain, Bow Ties, White Fence, Pumpkin Guard | `Config.Shop.products.Look79` |
| 13 | Look (149) | Developer product | 149 | One look the player picks: Sunset Trail, Storm Ring, Fireworks, Royal Crowns, Golden Fence, Flower Gate, Knight Guard | `Config.Shop.products.Look149` |
| 14 | Look (249) | Developer product | 249 | One look the player picks: Fountain | `Config.Shop.products.Look249` |
| 15 | Starter Pack | Developer product | 149 | Spark Trail, Bow Ties, Pumpkin Guard (one by one: 237) | `Config.Shop.products.BundleStarter` |
| 16 | Farmer Pack | Developer product | 349 | Fountain, Flower Gate, White Fence (one by one: 477) and 2 hours of 25% faster crops | `Config.Shop.products.BundleFarmer` |
| 17 | Fighter Look | Developer product | 299 | Storm Ring, Knight Guard, Fireworks (one by one: 447). Looks only | `Config.Shop.products.BundleFighter` |
| 18 | Supporter Pack | Developer product | 249 | The title Supporter (only here), Golden Fence, Sunset Trail (one by one: 298) | `Config.Shop.products.BundleSupporter` |
| 19 | Season Pass | Developer product | 399 | The pass row of the season that runs now: 5 looks and 12 growth boosts | `Config.Shop.products.SeasonPass` |
| 20 | Sell Anywhere | **Game pass** | 249 | The Bag sells crops from anywhere, at the same prices as the Sell stall. Once, kept forever. Description on Roblox: "Sell your crops from anywhere. Forever." Icon idea: the orange bag with Coins (as on the card in the game's Shop). | `Config.Shop.passes.SellAnywhere` |
| 21 | Teleport Pass | **Game pass** | 199 | The Plaza and Arena buttons take you there at once (your own farm is free for everybody). Once, kept forever. Description on Roblox: "Jump to the Plaza and the Arena. Forever." | `Config.Shop.passes.TeleportPass` |
| 22 | Farm Shield (30 minutes) | Developer product | 49 | Nobody can enter your farm to steal for 30 minutes. The time runs only while you play; more of them add up. | `Config.Shop.products.FarmShield` |

Prices 12 to 19 are PROVISIONAL (finish plan, part 7), and so are price 20 (fix plan, section 12) and prices 21 and 22 (D-147, D-148). The price of a "Look" product stands in three places that must stay equal: its key (`Look79`), its `robux`, and the `price` of its looks in `src/shared/Gameplay/Cosmetics.luau`.

**Before launch, set the season's first day:** `Config.Seasons[1].start` (Unix seconds, UTC). It is now Monday 21 December 2026. The season lasts 8 weeks. For the next season add a new line with `id = 2` there and its rewards in `Cosmetics.Rewards[2]`. Never delete an old season: players who come back later still get what they earned.

**The Season Pass is a developer product, not a game pass,** because every season is bought again.

**Why one product per rarity:** the player picks the exact pet in the game first. The server writes that choice down, then shows the Roblox window. When Roblox confirms the payment, the server gives that pet. So 10 products cover all 60 fighters and all 16 Harvesters.

**Private servers** are switched on from the game's own settings page, not as a product (B9: 100 Robux a month).

**Never create:** anything that sells Coins, random eggs, luck, theft, Bond speed, rating or trait cards (B9, D-073, D-086). The Farm Shield is the only protection that is sold (user's decision, D-147).

## Two safety rules (from the security review)

1. **Create the items "off sale" first if the Dashboard allows it.** Paste the ids into `Config.Shop`, sync, test, and publish the game. Only then put the items on sale. Before the new version is live, the running servers do not know the ids, so a purchase there would wait unpaid (Roblox keeps asking until a server with the ids grants it).
2. **Keep the 19 developer products off the experience's Store tab** (the "show in Store" or similar option, if there is one: off). A pet or look product needs a pick inside the game first, and the game checks what a player already owns before it offers a pack. Bought from outside the game, the player gets a "pick" of that rarity and must choose the pet in the Shop later. The three game passes (items 1, 20 and 21) can be shown on the Store tab.

## Steps

1. `git pull --ff-only`, add a row in `docs/ACTIVE_WORK.md` and a START line in `CLAUDE_WORK_LOG.md` as usual.
2. **Create the 22 items.** Two ways; either is fine.
   - **(a) Creator Dashboard** (by hand, Riccardo signed in): open create.roblox.com, the game, then **Monetization**. Under **Passes** create items 1, 20 and 21. Under **Developer Products** create items 2–19 and 22. Set each price as in the table and copy each id.
   - **(b) Studio MCP:** load the skill `rbx-open-cloud-usage` with `get_roblox_skill` and follow it with `open_cloud_invoke` to create the 3 game passes and the 19 developer products on the game's universe. The skill explains the permissions it needs (skill `rbx-permissions` if a 403 appears). Riccardo must approve any permission prompt himself.
3. Check each item: the right type, the right price, the creator is the game's owner, it is on sale (for the passes: "On sale" switched on).
4. Paste each id into `Config.Shop` in `src/shared/Gameplay/Config.luau`, in place of the `0` next to the matching key. Keep the comments.
5. Sync to Studio with the `studio-sync` skill (only Config changed) and check the digest.
6. **Test in Studio.** Studio buy windows are test purchases: no real Robux is spent. Turn on the in-memory store first (`ServerStorage.UseTestStore = true`, then back to nil after).
   - Open More, then Shop. Every row with an id now shows its Robux price instead of "Not available yet".
   - Buy the fifth slot: the pet panel shows 5 slots, and the Shop row says "Owned".
   - Shop, then Packs: buy Sell Anywhere (the card on top). It says "Yours", and the Bag's green button sells from your farm. Leave and join again: still there.
   - Shop, then Packs: buy the Starter Pack, all three looks arrive at once and the card says "Owned".
   - Shop, then Packs: buy the Teleport Pass: the small locks on Plaza and Arena go away and both buttons work. Buy a Farm Shield (Level 5 or more): a golden dome stands over the farm and counts down from 30 minutes.
   - Season: buy the pass, the bottom row opens.
   - Pick a fighter and buy it: that exact pet arrives, Normal kind, and the row says "Owned".
   - Pick a Harvester at its Level and buy it.
   - Run `tools/tests/stage24_shop_codes_server.luau`, `tools/tests/paid_shield_teleport_server.luau`, `tools/tests/sell_anywhere_server.luau` and `tools/tests/shop_season_server.luau` again (they should still pass; they use their own fake ids and put the real ones back at the end).
   - Report what really happened.
7. Update the top of `docs/PROJECT_STATUS.md` (remove the "shop ids missing" item), mark this file **DONE** at the top with the date, log COMPLETE, commit and push.

**Not needed:** ForgeGUI credits (0), any code change other than the ids in `Config.Shop`.

## Badges

The game already gives these 12 badges at the right moment, but each one does nothing until it exists on Roblox. Create them in the Creator Dashboard: the game, then **Engagement**, then **Badges**. Roblox lets you make a few for free each day and asks for Robux above that: make them over a few days instead of paying. Then put each number in `Config.Badges` in `src/shared/Gameplay/Config.luau`, in place of the `0`.

| Name | Description | Config key |
|---|---|---|
| First Harvest | Pull your first crop. | `FirstHarvest` |
| First Friend | Hatch your first egg. | `FirstHatch` |
| Sneaky Farmer | Steal a crop and bring it home. | `FirstSteal` |
| Not My Crop! | Win a stolen crop back. | `FirstDefence` |
| Legendary Luck | Hatch a Legendary pet. | `LegendaryHatch` |
| Mythic Moment | Hatch a Mythic pet. | `MythicHatch` |
| Ten Fields | Own all ten fields of your farm. | `AllFields` |
| Sprout Beaten | Beat Sprout at its last rank. | `Bot1` |
| Thistle Beaten | Beat Thistle at its last rank. | `Bot2` |
| Bramble Beaten | Beat Bramble at its last rank. | `Bot3` |
| Ironbark Beaten | Beat Ironbark at its last rank. | `Bot4` |
| New Harvest King | Beat the Harvest King at its last rank. | `Bot5` |

Badges give no Coins, pets or luck. A player who already has all ten fields gets that badge on the next visit; the others come the next time the moment happens.
