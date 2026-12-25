# Nightgarden — Stage 1 Map Specification

**Status:** Approved scope for the first implementation stage; exact dimensions/server capacity remain provisional.
**Current authorization:** Greybox map only. No gameplay functionality and no ForgeGUI assets.

> **v4 (user, 2026-12-24) — current:** built by `tools/map/0_kit`, `1_ground`, `2_plaza`, `2b_waterfall`, `3_hub`, `4_arena`, `4b_way`, `5_farms`, `6_fields`, `7_crops`, `9_smooth` (the invisible smooth floor, always last), run in Edit in this order (each one can be run again; `1_ground` clears `Art`, so run 2 to 6 after it; the farms stay as they are).
> - **Plaza:** a waterfall in the exact middle (0, 0). Around it an even ring of eight places, 96 studs from the middle, 45 degrees apart, all turned to it. From the north, counter-clockwise: MORE LAND, SEEDS, board, MY PETS, HARVESTERS, record crop, SELL (the only one in the game), EGGS. Players appear south of the water and look north.
> - **Arena:** its own place in the north east (x 148 to 350, z -350 to -148), its gate 175 studs of straight way from the plaza's edge (`4b_way`). The five bots and the sign stand in an open row before the gate. Inside: Court 1 and 2 (1v1, 68 studs) and the 2v2 court (88 studs). Scripts read the parts of `ArenaDistrict`: `Court_n` with `Circle_n`, `BotSpot_n`, `ArrivalSpot`, `Queue_Casual` (the sign), `DistrictGround`.
> - **Roads:** all 24 wide; in the north east the ring road runs straight across, in front of the Arena. The training yard stands at the end of the east way, the cross road passes it on both sides.
> - **Kept empty:** 60 by 58 studs of grass across the road from every farm gate (the tutorial's rival farm). Farms 4 and 5 lie behind the Arena: theirs are in the north east corner (x 382 to 438 and 490 to 548, z -440 to -382).
> - Safe zones: the whole hub and the inside of the Arena's walls.
>
> **v3 look (D-129, D-130, 2026-12-22):** the layout of v2.1 with a new look and farms of 160 by 180 studs with ten fields. Built by `tools/map/1` to `8`.
>
> **v2.1 layout change (D-072, 2026-12-14) — current:** 16 players per server and **16 Crop Farm lots** (four per side, numbered clockwise from the north-west), with lot road edges 428 studs from the centre. Between the hub ring road (220–244) and the outer road (404–428) is an **open PvP field** with two staggered rows of cover per side and four cross roads to the hub. The corner clearings run 330–534. The Wilds belt runs 560–630 with boundary walls. **The Animal Farm district is removed for now** (placement decided before Stage 20). Base walk speed is 50 (D-074; was 32). Generator version 2.1, 981 parts. View: `docs/stage1_views/17_v21_top.jpg`. Where v2.0 below conflicts, v2.1 wins.
>
> **v2.0 layout change (D-069, 2026-12-14):** the plaza, Service Row (all shops), Selling Market and Arena are now one **central hub** (about 440×440 studs) in the middle of the map, ringed by a road and the 8 Crop Farm lots (two on each side, facing the hub). The Animal Farm district, its gate, the Wilds combat belt and the expansion footprints keep their roles. Contested cargo stretches now sit on the ring road and four corner clearings. Trade-off accepted by the user: farm-to-market trips are shorter, so transport risk is lower than in v1.x. Where this file's zone placement conflicts with v2.0, v2.0 wins; the zone requirements themselves still apply. Generator: `tools/stage1_greybox/build_greybox.luau` (version attribute 2.0). Views: `docs/stage1_views/15_v2_central_hub_top.jpg`.

## 1. Map design objective

Build one compact, connected world that visibly communicates Nightgarden's complete intended experience. It must accommodate the starter Crop Farm, future Animal Farm, social/friend visits, shops, selling/transport route, and Arena without making the Arena the centre of the game's identity.

The map must be easy to navigate within the first few minutes. The player should understand where to farm, where to sell, where to obtain seeds/pets, where the future Animal Farm is, and where deliberate Arena competition takes place.

## 2. Required world zones

### A. Central Spawn and Social Plaza
- Main player spawn points with clear forward sightlines.
- A readable central landmark that helps players orient themselves.
- Space for welcome/tutorial instructions and future notices.
- Social meeting space and room for profile/leaderboard boards.
- Safe-zone footprint around spawn; final boundary remains provisional.
- Routes toward Crop Farms, shops, selling market, Animal Farm district, and Arena.

### B. Crop Farm District
- Individual personal Crop Farm plots arranged in a clear, repeatable layout.
- Starter property footprint sized small-to-normal, not oversized.
- Clear plot boundaries and entrances.
- Visible space around each plot for future level-and-Coin expansions.
- Expansion footprints must add planting space outward without moving shared roads or service buildings.
- Room for future player visit/invite access at plot entrance (placeholder only).
- A clear route from each plot toward the selling market.

### C. Future Animal Farm District
- A visible but initially locked/closed entrance or access point.
- Reserved individual Animal Farm property footprints.
- Space for pens/production lanes, product collection points, storage, an animal shop/placement area, and Animal Merge station.
- Visible room for later land, pen, and animal-capacity expansion.
- A route back to the central world and selling market.
- Do not implement unlocks, production, animal movement, merging, or raids in Stage 1.

### D. Commerce and Service Row
Reserve a compact group of clear service destinations:
- Seed Shop.
- Egg/Pet Shop.
- Animal Shop (may be locked/placeholder).
- Selling Market/Buyer.
- Farm Expansion/Upgrade point.
- Pet Collection/Equipment point.
- Pet Merge station.
- Animal Merge station (may be locked/placeholder).
- Battle Token/Reward shop placeholder if space is needed.

All service locations are visual placeholders in Stage 1. No purchase pads, shop interactions, NPC systems, prompts, currencies, or transactions are implemented.

### E. Arena District
- A clearly identifiable Arena building/space.
- Separate reserved entry/queue spaces for Casual and Ranked. Ranked matches are played on a separate Ranked server (D-059); the in-world Ranked queue is the handoff point.
- Room for team formats and custom challenge formats.
- Optional spectator/viewing area if it fits without dominating the world.
- Safe entry/exit route to the central plaza.
- The Arena should look like one destination in the wider world, not the whole map's main attraction.
- Integrate the Arena physically into the same connected Nightgarden map. Players should be able to walk to it from the plaza; do not design it as a separate place/experience by default.
- Provide a clear entrance, waiting/party area, match boundaries, and exit route. Formal matches may use a short ready-up/countdown, but should reuse the shared combat system and avoid a disconnected minigame feel.
- Field fights during raids/eligible cargo encounters happen in-place elsewhere in the world; they do not route players into the Arena.

### F. Farm-to-Market / Resource Transport Route
- A clear route from personal farms to the selling market.
- Sufficiently wide and open for players to carry visible resources.
- A few optional bends/open areas where future non-ranked skirmishes could occur.
- Safe service zones should remain clearly separate from any future contested travel sections.
- Do not implement combat, cargo carrying, or safe-zone logic in Stage 1; reserve geometry only.

### G. Traversal Space
- Broad walkable paths.
- Open areas and modest terrain variation.
- Room for future ramps, low platforms, and movement testing spaces.
- Avoid narrow paths that would make double-jump, dash, slide, or team movement unusable.
- Do not build movement obstacles or abilities yet; reserve the space.
- **Wilds combat belt (D-060):** surround the whole map with a band set aside for fighting, using placeholder cover walls, ramps, low platforms and trees, closed by a boundary wall. Place fight props in the open clearings and open field too, keeping roads and cargo lanes clear.

## 3. Conceptual layout

This diagram communicates adjacency only; Claude should turn it into a clear top-down map plan and propose dimensions before building.

```text
                         NORTH
      +-----------------------------------------+
      | FUTURE ANIMAL FARM DISTRICT             |
      | Personal plots | Pens | Expansion land |
      | Animal shop / production / merge space  |
      +--------------------+--------------------+
                           |
+----------------------+   |   +----------------------+
| CROP FARM DISTRICT   |---+---| CROP FARM DISTRICT   |
| Starter plots        |       | Starter plots        |
| Expansion footprints |       | Expansion footprints |
+----------+-----------+       +-----------+----------+
           |                               |
           +-----------+     +-------------+
                       |     |
              +--------+-----+--------+
              | CENTRAL SPAWN /       |
              | SOCIAL PLAZA          |
              +---+--------------+---+
                  |              |
       +----------+--+        +--+----------------+
       | SERVICE ROW |        | ARENA DISTRICT    |
       | Seed / Egg  |        | Casual / Ranked   |
       | Pet / Sell  |        | Team queue space  |
       | Upgrades    |        +-------------------+
       +------+------+
              |
      +-------+-----------------------------+
      | FARM-TO-MARKET / TRANSPORT ROUTE    |
      | Future exposed-cargo encounter area |
      +-------------------------------------+
                         SOUTH
```

This layout is an example, not a mandated coordinate scheme. Claude should identify any pathing, server-capacity, visibility, or expansion problem and recommend changes before committing the layout.

## 4. Geometry and greybox standards

- Use simple Roblox Parts, basic terrain, neutral placeholder colours, and readable labels.
- Create consistent plot/pen boundary markers.
- Use consistent scale and clear player-sized doorways/path widths.
- Avoid final meshes, custom textures, decorative asset batches, polished lighting, custom animation, and audio.
- Keep geometry modular so farm slots/expansion pieces can be adjusted.
- Use placeholder labels such as `SEED SHOP`, `SELLING MARKET`, `ANIMAL FARM — LOCKED`, and `ARENA`.
- Make the map attractive enough to judge layout and proportions, but do not spend time on presentation.

## 5. Stage 1 exclusions

Do not implement:
- Crop planting/growth/harvesting.
- Coins, inventory, shops, selling, or expansion purchases.
- Eggs, hatching, pets, merging, or animal production.
- Raiding, defending, notifications, or friend permissions.
- Combat, movement abilities, Arena queues, or matchmaking.
- Player levels, classes, cards, or Welcome Boost.
- Monetization, analytics, or live operations.
- ForgeGUI generation or ForgeGUI credit spending.
- Sculta/BoneDry/Hullyeah/Jolteon installation.

## 6. Required presentation to the user

Before asking for approval, provide:
- A labelled top-down map screenshot.
- Several ground-level screenshots from spawn, Crop Farm, service row, Animal Farm entrance, market route, and Arena.
- A short walkthrough/video if available.
- A list of provisional dimensions and the intended server plot count.
- A checklist showing every required zone and expansion footprint.
- Any concerns or proposed improvements.

## 7. Stage 1 acceptance checklist

- [ ] Main spawn/social plaza exists and is easy to identify.
- [ ] Crop Farm district has personal plots and future expansion footprints.
- [ ] Animal Farm district/locked entrance is reserved with pens and expansion space.
- [ ] Seed Shop, Egg/Pet Shop, Animal Shop, Selling Market and Upgrade point are reserved.
- [ ] Pet area, Pet Merge and Animal Merge spaces are reserved.
- [ ] Arena and Casual/Ranked/team queue spaces are reserved.
- [ ] Farm-to-market route is clear and has room for future contested traversal.
- [ ] Safe-zone footprints are marked as placeholders.
- [ ] Friend/visitor access points are reserved at farm entrances.
- [ ] All zones are reachable with normal walking.
- [ ] No major collision, camera, spawn, or visibility issue remains.
- [ ] Multiplayer spacing is tested with the available test setup.
- [ ] User has received screenshots/top-down view and explicitly approved the greybox.

**Stop condition:** After presenting the greybox, STOP. Do not begin Stage 2 or any ForgeGUI work until the user explicitly approves Stage 1.

## 8. Implemented Stage 1 greybox — provisional layout and dimensions (awaiting user approval)

Built 2026-12-14 in Studio place "Project 0" (placeId 112854852280222) as `Workspace.NightgardenMap`, by the reproducible generator `tools/stage1_greybox/build_greybox.luau` (v1.3, revised the same day to fix the concerns raised at the first presentation). **Every value below is a provisional Claude choice** made where this spec leaves dimensions open; none is approved until the user approves the greybox. Units: studs (default walk speed 16 studs/s). North = −Z. Views: `docs/stage1_views/`.

| Zone | Position / size (provisional) | Contents |
|---|---|---|
| Central plaza (A) | 140×140 at origin | Landmark tower 10×40 + beacon; 8 spawns (6×6) on a 32-stud ring facing outward; tutorial, leaderboard, notices, social boards; social meeting space; direction signs at each exit |
| Crop Farm district (B) | 8 lots on Farm Row (z −232..−208), lot centres x −184/−70/70/184, 4 north + 4 south | Each lot 100×106: 6-stud apron, 60×60 starter, T1 = two 20×60 side strips, T2 = 100×40 back strip (all LOCKED placeholders), gate, visitor access pad |
| Animal Farm district (C) | Walled x ±345, z −398..−722; locked gate at (0, −398) | 8 lots 150×146: 90×80 starter, T1 = two 30×80 strips, T2 = 150×60; per lot 3 pens, production lane, collect / placement / merge pads, storage shed, visitor pad |
| Service Row (D) | Court x −255..−22, z 22..255 | Seed, Egg/Pet, Pet Collection, Farm Expansion/Upgrade, Animal Shop (LOCKED), Battle Token Shop (placeholder), Pet Merge Station (shared), Animal Merge Station (shared, LOCKED) — open-front stalls with reserved service pads |
| Selling Market (D) — Market Square | Square x ±295, z −396..−342: north of the crop district, beside the locked Animal Farm gate | One market with two mirrored counters (80×32 at x ±80), four cargo drop-offs, safe pockets around the counters; an 8-stud boundary fence behind the north crop row so the square is entered only through the approaches |
| Arena district (E) | x 22..255, z 22..255 | Casual / Team-Custom / Ranked queue pads; walled arena 140×180 with Casual + Ranked doors, waiting and party areas, 88×136 match floor with boundary, spectator stand, north exit |
| Farm-to-Market route (F) | Three contested approaches from Farm Row to the square: central corridor (x ±20) and outer legs (x ±265..295), z −342..−232 | Orange "contested (future)" overlays, open clearings with low ridges beside the outer legs. Neutral Outer Roads link Farm Row to the West/East roads; a south Open Field (220×70, two ridges) reserves traversal/movement space |
| Safe-zone footprints | Plaza, Service Row, Boulevard, Arena forecourt, two market-counter pockets | Translucent green overlays, visual only, no logic |

- **Server plot count assumption:** 8 players/server → 8 Crop lots + 8 Animal lots (one each). `Players.MaxPlayers` is read-only to scripts and is still 60; the user must set Max Players to 8 in Studio Game Settings (see PROJECT_STATUS).
- **Extents:** ~694 × 1059 studs, max structure height 47.
- **Walk times (pathfinding, 16 studs/s):** every crop plot → nearest market counter 198–289 studs / 12–18 s (v1.2: 29–38 s); spawn → market 376 studs / 23.5 s. Every farm→market path crosses a contested approach and none passes through the safe plaza (verified for all 8 plots).
- **Merge areas:** Pet Merge and Animal Merge stations in the Service Row are the shared stations; each Animal plot also reserves a personal merge pad. Which one is used (or both) is a later-stage decision.
- **Label convention:** area labels are painted on the ground so they never block the camera, enlarged in v1.3 (expansion labels run along their strips); plot ground labels read from the plot's own road (south-row text appears upside-down in a north-up top-down view by design). Billboard labels sit high (y 18–54).

### v1.4 additions (2026-12-14, session S1-props-opus — provisional, awaiting approval)

| Element | Implemented (studs, provisional) |
|---|---|
| Wilds combat belt | 70-stud band around the whole map: x ±360..±430, north z −740..−810, south z 350..420. Orange contested overlay, label "WILDS — COMBAT ZONE (rules TBD)" on each side. |
| Boundary wall | 16 high, 4 thick, on the outer edge of the belt; players cannot leave the map (pathfinding confirms NoPath outside). |
| Fight props (belt) | 104 props in a fixed repeating pattern every 36 studs, staggered: trees (trunk 10 high, canopy 10 wide, canopy non-colliding), cover walls 12×6×2, ramps 10 wide × 5 high × 14 long, low platforms 12×4×12 with a ramp. |
| Fight props (inner) | Cover walls and trees in the four route clearings, plus walls, a platform, two ramps and two trees in the south Open Field. None on any road, lane or the Market Square (tested). |
| Arena / Ranked | Ranked queue pad renamed `Queue_Ranked_ToSeparateServer`, labelled "RANKED QUEUE → separate Ranked server (future)"; Ranked waiting area relabelled "RANKED HANDOFF (teleport, future)"; Arena sign now "Casual · Team · Custom". No server, teleport or matchmaking code (Stage 1). |
| Part count | 919 (v1.3: 713). |
