# Changelog — Chess Battlegrounds combat reference

**Date:** 2026-12-14
**Stage:** Whole-game design refinement; Stage 1 map remains the only authorized implementation task.
**Status:** Reference and design principles documented; no Roblox gameplay code implemented.
**ForgeGUI credits spent:** 0.

## User direction
The user shared Roblox Chess Battlegrounds and wants Nightgarden to take inspiration from its seamless, responsive battleground-combat feel and style.

## Source verification
The current Roblox listing is for **[STOCKFISH] Chess Battlegrounds** by LocoStudios (experience place ID 99178169007202). Its public description lists Left Click for Punch, G for Ultimate Mode, F for Block, Q for Dash, and Q while ragdolled for Ragdoll Cancel/Evasive. The listing states PC, console, and mobile support. These are the published controls; this changelog does not claim that the listing independently proves subjective smoothness, animation quality, or timing.

Reference: https://www.roblox.com/games/99178169007202/Chess-Battlegrounds

## Design updates
- Added GDD Section 9.4.2 describing the reference and the broad principles Nightgarden should learn: concise controls, responsive state transitions, block/dash/evasive counterplay, readable action flow, and cross-device accessibility.
- Reaffirmed Nightgarden's own identity: smooth stylized arcade combat, shared movement kit, directly controlled avatar plus active Battle Pet, and one combat language across raids, open-world skirmishes, and Arena.
- Explicitly prohibited copying the reference game's chess theme, branding, characters, animations, maps, UI, assets, code, or distinctive move designs.
- Added optional charged-ultimate and knockdown-recovery/evasive ideas as prototype candidates only; they are not approved production mechanics.
- Added D-050 to the decision log and updated root CLAUDE.md, Combat subsystem instructions, roadmap, README, and project status.

## Files modified
- `CLAUDE.md`
- `README.md`
- `docs/GAME_DESIGN.md`
- `docs/DEVELOPMENT_ROADMAP.md`
- `docs/DECISIONS.md`
- `docs/PROJECT_STATUS.md`
- `systems/Combat/CLAUDE.md`
- `docs/changelog/2026-12-14-chess-battlegrounds-combat-reference.md`

## Tests
- Verified the public Roblox listing and its published control description.
- Checked that the reference is clearly labelled as inspiration only.
- No Roblox Studio combat prototype or gameplay test was performed.

## Approval status
The user approved taking inspiration from the combat feel/style. Specific ultimate and knockdown-recovery mechanics remain prototype options. Stage 1 rough map remains the only authorized implementation task.
