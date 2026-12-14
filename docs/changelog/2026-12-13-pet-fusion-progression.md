# Changelog — Pet duplicate merging and Level 15 abilities

**Date:** 2026-12-13  
**Scope:** Design/documentation update only. No Roblox implementation performed.  
**Stage:** Stage 1 — rough map only remains the sole authorized implementation task.  
**User approval:** Pet progression direction approved in conversation; numerical recipes and abilities remain provisional.  
**ForgeGUI credits spent:** 0.

## Approved design changes

- Added individual pet progression from Level 1 through Level 15.
- Players can merge duplicate copies of the same pet species to level up a selected pet.
- Each pet level provides a small improvement to that pet's relevant role-specific performance/ability.
- At Level 15, the owner sees three pet-specific special abilities and permanently selects exactly one.
- The Level 15 choice is irreversible after confirmation.
- Pet levels and special-ability selection are separate from Player Level trait-card milestones.
- Pet duplicate merging is distinct from Animal Farm production-animal merging.

## Open balancing/implementation decisions

- Number of duplicate copies required per level.
- Whether duplicates must match rarity/variant.
- Merge Coin/material cost, if any.
- Per-level bonus values and caps.
- Three special abilities available to each pet species and their exact effects.

## Files updated

- `docs/GAME_DESIGN.md`
- `systems/Pets/CLAUDE.md`
- `systems/Progression/CLAUDE.md`
- `docs/DECISIONS.md`
- `docs/PROJECT_STATUS.md`
- `CLAUDE.md`
- `README.md`

## Tests and implementation status

- Documentation consistency inspected.
- No game scripts or Roblox Studio files changed.
- No gameplay tests performed because the feature is not implemented.
- No ForgeGUI assets generated.
