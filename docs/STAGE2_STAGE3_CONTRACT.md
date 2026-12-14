# Stage 2 ↔ Gameplay interface contract

**Why this exists:** Stage 2 (technical foundation and player data) is being built by the other collaborator while the main session builds the gameplay stages: Stage 3 (planting) and Stages 4–7 (growth, harvest/sell/shop, Player Level/XP/Welcome Boost, farm expansion) (D-063, D-066). This file is the seam between the two, so neither has to edit the other's files.

> **Superseded in part (D-068, 2026-12-14):** the main session took over Stage 2 and built it inside the Gameplay folders: `src/server/Gameplay/Data/ProfileStore.luau` (session-locked DataStore records, schema version, migrations in `Schema.luau`), `MockDataStore.luau` (Studio only, when API access is off), `Log.luau`, and `PlayerDataBridge.luau`, which is still the only way gameplay touches data. The ownership table below is historical. If the other collaborator resumes foundation work, extend these files rather than adding a second data system.

**Status:** proposal written by the main session. Revised 2026-12-14 for Stages 4–7: it now covers Coins, crop inventory and progression too. The Stage 2 session should confirm or amend it here, and log that in `CLAUDE_WORK_LOG.md`. **Please read this before building Coins or inventory in Stage 2**, so we don't end up with two Coin systems.

## Who owns what

| Owner | Repo paths | Studio locations |
|---|---|---|
| Gameplay (main session) | `src/server/Gameplay/`, `src/shared/Gameplay/`, `src/client/Gameplay/` | `ServerScriptService.Gameplay`, `ReplicatedStorage.Shared.Gameplay`, `StarterPlayer.StarterPlayerScripts.Gameplay`, the `PlantingTiles` folder inside each `Workspace.NightgardenMap.CropFarmDistrict.CropPlot_NN` |
| Stage 2 (Foundation) | Everything else under `src/`, the Rojo/project file, the player-data/profile module, the shared remotes/service framework, the HUD shell | Everything else in `ServerScriptService`, `ReplicatedStorage`, `StarterPlayerScripts`, `StarterGui` |

The Stage 3 code that used to live in `src/*/Farming/` moved into `src/*/Gameplay/` in the Stage 4–7 work.

Repo → Studio mapping (Stage 2 may adopt or change it in the project file):
- `src/server/X` → `ServerScriptService.X`
- `src/shared/X` → `ReplicatedStorage.Shared.X`
- `src/client/X` → `StarterPlayer.StarterPlayerScripts.X`
- Sub-folders become Folders.
- `*.server.luau` = Script, `*.client.luau` = LocalScript, other `.luau` = ModuleScript.

Until a Rojo workflow exists, `tools/sync_gameplay_to_studio.py` prints Luau that installs the Gameplay files into Studio. The repo copy is the source of truth.

## What Gameplay needs from Stage 2

Gameplay reads and writes player data **only** through `ServerScriptService.Gameplay.Data.PlayerDataBridge`. Today that bridge has its own temporary storage. When Stage 2's profile system exists, only the bridge changes, and it should call Stage 2 with this shape:

```lua
-- Stage 2 provides (names may change; update the bridge, not the gameplay code):
PlayerData.WaitForProfile(player: Player): Profile?  -- nil if loading failed; gameplay stays read-only
PlayerData.Get(player: Player): Profile?             -- nil while loading or after leave
Profile.Data.farming     : FarmingData               -- Stage 2 includes these three keys in its schema,
Profile.Data.economy     : EconomyData               -- with the defaults below, and saves them
Profile.Data.progression : ProgressionData
PlayerData.MarkDirty(player: Player)                 -- or equivalent; Stage 2 owns when and how it saves
PlayerData.IsNewPlayer(player: Player): boolean      -- true only on a brand-new profile (Welcome Boost)
```

Stage 2 owns saving, retries, session locking/duplicate-session protection and schema migration. Gameplay never calls DataStoreService once Stage 2's system is merged.

## Data shapes (Gameplay owns their contents)

```lua
FarmingData = {
	version = 2,
	starterSeedsGranted = false,
	seeds = { Emberroot = 0 },             -- seed counts by crop id
	expansionTier = 0,                     -- 0 = starter only, 1 = T1 bought, 2 = T2 bought
	lastSeenAt = 0,                        -- server os.time() at last save (offline growth cap)
	tiles = {                              -- keyed by tile index as a string ("1".."16")
		-- ["3"] = { crop = "Emberroot", plantedAt = t, readyAt = t + 120, size = "Large", mutation = "None" }
	},
}

EconomyData = {
	version = 1,
	coins = 0,
	inventory = {                          -- harvested crops, stacked; key = "crop|size|mutation"
		-- ["Emberroot|Large|None"] = { crop = "Emberroot", size = "Large", mutation = "None", count = 2, favorite = false }
	},
}

ProgressionData = {
	version = 1,
	level = 1,
	xp = 0,                                -- XP inside the current level
	rewardsGrantedThrough = 1,             -- level rewards are granted exactly once per level
	welcomeBoost = { granted = false, remaining = 0 },  -- seconds of active time left
}
```

Tiles are stored against the **player's farm**, not against a map lot number. A player may get a different Crop Plot lot in another server, and their crops follow them.

**Coins:** Gameplay owns `economy.coins` and every change to it (selling, the seed shop, expansion purchases, level rewards). Stage 2 should store this section rather than build a second Coin balance. If Stage 2 wants Coins somewhere else, change it here first; then only the bridge changes.

## Remotes

Remotes live in `ReplicatedStorage.Shared.Gameplay.Remotes`, created by the server.
- **Server → client:**
  - `Notice(text)`.
  - `State(snapshot)`: coins, seeds, inventory, level, XP, next reward, boost time, expansion tier. Display only.
  - `ExpansionOffer(offer)`.
- **Client → server** (all validated on the server: types, string length, rate limits, ownership):
  - `ToggleFavorite(stackKey: string)`
  - `ExpansionAnswer(offerId: string, accept: boolean)`
- Everything else (plant, harvest, buy seed, sell, open the expansion offer) goes through `ProximityPrompt` triggers. They fire on the server with the real Player.

When Stage 2's remotes framework exists, Gameplay can move to it.

## Temporary storage (until Stage 2 merges)

The bridge uses DataStore `Nightgarden_GameplayTemp_v1`, key `u_<UserId>`, with UpdateAsync. It loads on join and saves on leave, on BindToClose and every 60 s. It has **no** session locking. It is test data only, must not ship, and is discarded when the bridge switches to Stage 2. If Studio API access is off, the bridge keeps data in memory and logs a warning; gameplay works but nothing persists.
