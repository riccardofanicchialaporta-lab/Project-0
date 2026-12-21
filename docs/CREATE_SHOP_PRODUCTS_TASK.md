# Task for Riccardo's Claude: create the shop items on Roblox (NOT DONE yet)

**Why:** Stage 24B (D-114) built the Robux shop. The game can only sell an item after it exists on Roblox, and only the game's owner can create it. Riccardo owns the game, so this must be done from **Riccardo's account** (or the group, if the game has moved to one). Until then every item in the shop shows "Not available yet" and the game never shows a Roblox buy window.

**Where the ids go:** `src/shared/Gameplay/Config.luau`, the block `Config.Shop`. Each item has `id = 0`. Replace the 0 with the number Roblox gives. Nothing else in the code needs to change.

## The 11 items to create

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

**Why one product per rarity:** the player picks the exact pet in the game first. The server writes that choice down, then shows the Roblox window. When Roblox confirms the payment, the server gives that pet. So 10 products cover all 60 fighters and all 16 Harvesters.

**Not to create now:** cosmetics (effects, Supporter pack, decoration sets). They show as "coming soon" because no cosmetic system exists yet. Private servers are switched on from the game's own settings page, not as a product (B9: 100 Robux a month).

**Never create:** anything that sells Coins, random eggs, luck, theft, protection, Bond speed, rating or trait cards (B9, D-073, D-086).

## Two safety rules (from the security review)

1. **Create the items "off sale" first if the Dashboard allows it.** Paste the ids into `Config.Shop`, sync, test, and publish the game. Only then put the items on sale. Before the new version is live, the running servers do not know the ids, so a purchase there would wait unpaid (Roblox keeps asking until a server with the ids grants it).
2. **Keep the 10 pet products off the experience's Store tab** (the "show in Store" or similar option, if there is one: off). A pet product needs a pick inside the game first. Bought from outside the game, the player gets a "pick" of that rarity and must choose the pet in the Shop later. The fifth pet slot pass can be shown on the Store tab.

## Steps

1. `git pull --ff-only`, add a row in `docs/ACTIVE_WORK.md` and a START line in `CLAUDE_WORK_LOG.md` as usual.
2. **Create the 11 items.** Two ways; either is fine.
   - **(a) Creator Dashboard** (by hand, Riccardo signed in): open create.roblox.com, the game, then **Monetization**. Under **Passes** create item 1. Under **Developer Products** create items 2–11. Set each price as in the table and copy each id.
   - **(b) Studio MCP:** load the skill `rbx-open-cloud-usage` with `get_roblox_skill` and follow it with `open_cloud_invoke` to create the game pass and the 10 developer products on the game's universe. The skill explains the permissions it needs (skill `rbx-permissions` if a 403 appears). Riccardo must approve any permission prompt himself.
3. Check each item: the right type, the right price, the creator is the game's owner, it is on sale (for the pass: "On sale" switched on).
4. Paste each id into `Config.Shop` in `src/shared/Gameplay/Config.luau`, in place of the `0` next to the matching key. Keep the comments.
5. Sync to Studio with the `studio-sync` skill (only Config changed) and check the digest.
6. **Test in Studio.** Studio buy windows are test purchases: no real Robux is spent. Turn on the in-memory store first (`ServerStorage.UseTestStore = true`, then back to nil after).
   - Open More, then Shop. Every row with an id now shows its Robux price instead of "Not available yet".
   - Buy the fifth slot: the pet panel shows 5 slots, and the Shop row says "Owned".
   - Pick a fighter and buy it: that exact pet arrives, Normal kind, and the row says "Owned".
   - Pick a Harvester at its Level and buy it.
   - Run `tools/tests/stage24_shop_codes_server.luau` again (it should still pass; it uses its own fake ids and puts the real ones back at the end).
   - Report what really happened.
7. Update the top of `docs/PROJECT_STATUS.md` (remove the "shop ids missing" item), mark this file **DONE** at the top with the date, log COMPLETE, commit and push.

**Not needed:** ForgeGUI credits (0), any code change other than the ids in `Config.Shop`.
