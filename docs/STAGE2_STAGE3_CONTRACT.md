# Stage 2 ↔ Stage 3 interface contract

**Why this exists:** Stage 2 (technical foundation and player data) and Stage 3 (crop plots, seed, planting) are being built at the same time by two collaborators (D-063). This file is the seam between them, so neither has to edit the other's files.

**Status:** proposal written by the Stage 3 session (S3-planting-opus) on 2026-12-14. The Stage 2 session should confirm or amend it here, and log that in `CLAUDE_WORK_LOG.md`.

## Who owns what

| Owner | Repo paths | Studio locations |
|---|---|---|
| Stage 3 (Farming) | `src/server/Farming/`, `src/shared/Farming/`, `src/client/Farming/` | `ServerScriptService.Farming`, `ReplicatedStorage.Shared.Farming`, `StarterPlayer.StarterPlayerScripts.Farming`, the `PlantingTiles` folder inside each `Workspace.NightgardenMap.CropFarmDistrict.CropPlot_NN` |
| Stage 2 (Foundation) | Everything else under `src/`, the Rojo/project file, the player-data/profile module, the shared remotes/service framework, the HUD shell | Everything else in `ServerScriptService`, `ReplicatedStorage`, `StarterPlayerScripts`, `StarterGui` |

Repo → Studio mapping used by Stage 3 (Stage 2 may adopt or change it in the project file):
- `src/server/X` → `ServerScriptService.X`
- `src/shared/X` → `ReplicatedStorage.Shared.X`
- `src/client/X` → `StarterPlayer.StarterPlayerScripts.X`
- `*.server.luau` = Script, `*.client.luau` = LocalScript, other `.luau` = ModuleScript.

Until a Rojo workflow exists, `tools/sync_farming_to_studio.py` prints Luau that installs the Farming files into Studio. The repo copy is the source of truth.

## What Stage 3 needs from Stage 2

Stage 3 reads and writes player data **only** through `ServerScriptService.Farming.FarmingDataAdapter`. Today that adapter has its own temporary storage. When Stage 2's profile system exists, only the adapter changes, and it should call Stage 2 with this shape:

```lua
-- Stage 2 provides (names may change; update the adapter, not the farming code):
PlayerData.WaitForProfile(player: Player): Profile?  -- nil if loading failed; farming stays read-only
PlayerData.Get(player: Player): Profile?             -- nil while loading or after leave
Profile.Data.farming : FarmingData                   -- Stage 2 includes this key in its schema with the default below
PlayerData.MarkDirty(player: Player)                 -- or equivalent; Stage 2 owns when and how it saves
```

Stage 2 owns saving, retries, session locking/duplicate-session protection and schema migration. Stage 3 never calls DataStoreService once Stage 2's system is merged.

## The farming data shape (Stage 3 owns its contents)

```lua
FarmingData = {
	version = 1,
	starterSeedsGranted = false,          -- true after the one-time starter grant
	seeds = { Emberroot = 0 },               -- seed counts by crop id
	tiles = {                             -- keyed by tile index as a string ("1".."6")
		-- ["3"] = { crop = "Emberroot", plantedAt = 1797268000 }  -- os.time() on the server
	},
}
```

Default for a new player: `{ version = 1, starterSeedsGranted = false, seeds = {}, tiles = {} }`. Stage 3 grants 3 Emberroot seeds once, then sets `starterSeedsGranted = true`.

Tiles are stored against the **player's farm**, not against a map lot number. A player may get a different Crop Plot lot in a different server, and their crops follow them.

## Coins and inventory

Stage 3 does not touch Coins and needs no general inventory. Seeds live in `farming.seeds` for now. If Stage 2 builds a general inventory and wants seeds there, agree it here first. Stage 5 (shop and economy) will need that decision.

## Remotes

Stage 3 uses no client→server remotes. Planting goes through `ProximityPrompt.Triggered`, which fires on the server with the real Player. There is one server→client RemoteEvent, `ReplicatedStorage.Shared.Farming.FarmingNotice`, for feedback messages only. When Stage 2's remotes framework exists, Stage 3 can move to it.

## Temporary storage (until Stage 2 merges)

The adapter uses DataStore `Nightgarden_Stage3Temp_v1`, key `u_<UserId>`, with UpdateAsync. It loads on join and saves on leave, on BindToClose and every 60 s. It has **no** session locking. It is test data only, must not ship, and is discarded when the adapter switches to Stage 2. If Studio API access is off, the adapter keeps data in memory and logs a warning; farming works but nothing persists.
