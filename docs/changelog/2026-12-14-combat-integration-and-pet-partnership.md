# Changelog — Combat integration and player/pet partnership

**Date:** 2026-12-14
**Stage:** Whole-game design refinement; Stage 1 map remains the only authorized implementation task.
**Status:** Design direction recorded; no Roblox gameplay code implemented.
**ForgeGUI credits spent:** 0.

## Why
The user asked how to make combat integrate naturally into Nightgarden and feel engaging, fun, and distinctive rather than like a disconnected arena minigame.

## Design updates
- Defined one shared combat language across three contexts: objective-based raid/farm defense, non-ranked open-world skirmishes around exposed cargo/active raids, and deliberate Arena Casual/Ranked matches.
- Clarified that raid combat is objective-based: raider captures and extracts a crop/animal; defender interrupts capture or stops extraction.
- Reaffirmed that only explicitly selected Arena Ranked matches change Battle Rating. Open-world and raid combat never count as ranked wins.
- Defined the avatar as the primary directly controlled fighter and the selected Battle Pet as an active companion that repositions, provides limited readable support, and has a player-activated signature ability.
- Recommended a small, understandable action set: basic attack string, shared movement/dodge, block/timed counter, and pet signature ability.
- Reinforced safe-zone and exposed-cargo rules to avoid indiscriminate griefing.
- Added `Pet Link` as a prototype candidate only: a timed coordinated pet assist after a skilled dodge/counter/attack sequence. It is not approved for production until playtested.

## Files modified
- `docs/GAME_DESIGN.md`
- `systems/Combat/CLAUDE.md`
- `docs/DECISIONS.md`
- `docs/PROJECT_STATUS.md`
- `CLAUDE.md`
- `README.md`
- `docs/changelog/2026-12-14-combat-integration-and-pet-partnership.md`

## Tests
- Documentation anchors and expected files inspected before editing.
- Markdown content updated. No Roblox Studio tests were run because no game implementation was changed.

## Known open decisions
- Exact safe-zone boundaries and which exposed cargo states enable attacks.
- Exact player attack string, pet assist AI and signature ability input.
- Whether Pet Link improves combat in a playable prototype.
- Raid objective timings and interruption/extraction rules.

## Approval status
The shared combat direction is documented. Pet Link remains proposed. No new implementation stage is authorized. Stage 1 rough map only remains current.
