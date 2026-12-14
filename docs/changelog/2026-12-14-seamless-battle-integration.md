# Changelog — seamless battle integration

**Date:** 2026-12-14
**Stage:** Whole-game design refinement; Stage 1 map remains the only authorized implementation task.
**Status:** Approved design requirement documented; no Roblox gameplay code implemented.
**ForgeGUI credits spent:** 0.

## User direction
The user clarified that Nightgarden should learn not only the responsive combat style of Chess Battlegrounds, but also the seamless integration of battles into the overall experience. Fighting should flow naturally from ordinary gameplay rather than feel like a disconnected minigame.

## Approved design interpretation
- Use one shared combat controller/state model across raid/farm defense, eligible open-world skirmishes, Casual Arena, Ranked Arena, and team modes.
- Field encounters begin and resolve in-place in the connected game world; do not add a separate battle queue, loading screen, or teleport just to start/resolve a raid or exposed-cargo fight.
- Preserve avatar/pet state, health, cooldowns, equipment, and carried objectives across encounter transitions. No magical full reset.
- Contextual UI should communicate the current objective without replacing the whole game with a disconnected battle interface.
- The physical Arena remains a deliberate destination where players explicitly choose Casual or Ranked, but it should be part of the same connected Nightgarden experience/map where practical and reuse the exact same combat system.
- If a separate place/server is later technically necessary, Claude must explain the reason and seek user approval before changing the connected-world design.
- Only explicit Arena Ranked matches change Battle Rating. Field fights, raids, and Casual Arena matches do not.

## Files updated
- `CLAUDE.md`
- `docs/GAME_DESIGN.md` (new Section 9.0.2 and expanded Chess Battlegrounds reference)
- `docs/DEVELOPMENT_ROADMAP.md` (Stages 13 and 17 acceptance criteria)
- `docs/MAP_SPEC.md` (Arena must be physically integrated into the connected map)
- `docs/DECISIONS.md` (D-051)
- `docs/PROJECT_STATUS.md`
- `systems/Combat/CLAUDE.md`
- This changelog.

## Tests and verification
- Re-opened the exact official Roblox experience listing. Its published description lists Punch, Ultimate Mode, Block, Dash, and an evasive/recovery input, and states PC, console, and mobile support.
- The listing does not independently document the game's internal architecture or prove seamlessness; the user's own gameplay observation is the reference for that design aspiration.
- Documentation consistency checked for the distinction between in-place field combat and deliberate Arena Ranked entry.
- No Roblox Studio implementation or playtest performed.

## Approval status
The seamless-integration requirement is approved as a product direction. Specific implementation details such as matchmaking implementation, arena boundaries, and whether a separate server is ever technically needed remain subject to later design review. Stage 1 map remains the only authorized implementation task.
