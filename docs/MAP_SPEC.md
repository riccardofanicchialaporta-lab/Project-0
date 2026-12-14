# Nightgarden — Stage 1 Map Specification

**Status:** Approved scope for the first implementation stage; exact dimensions/server capacity remain provisional.
**Current authorization:** Greybox map only. No gameplay functionality and no ForgeGUI assets.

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
- Separate reserved entry/queue spaces for Casual and Ranked.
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
