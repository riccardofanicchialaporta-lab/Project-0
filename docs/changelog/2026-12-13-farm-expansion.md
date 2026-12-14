# Changelog — 2026-12-13: Farm expansion progression

**Type:** User-approved game-design/documentation update.
**Implementation:** None. No Roblox farm expansion code or purchase logic has been built.
**ForgeGUI credits spent:** 0.
**Current stage:** Stage 1 — rough map only.
**Approval:** The expansion direction is approved; exact tiers and numerical balancing remain provisional.

## Design decision recorded

Players begin with a small-to-normal-sized Crop Farm, not an already huge property. They can expand it permanently as they progress by meeting a Player Level requirement and paying the required in-game Coins. Expansion is therefore a combined level-and-currency progression gate.

Crop Farm expansions add more usable land and planting plots. The later Animal Farm has a separate expansion path that adds more pens, animal capacity, and production/collection space. Both properties should visibly grow as players invest in them.

Expansion purchases are distinct from Robux purchases; this design uses earned in-game Coins. Farm ownership and permissions must be respected: friends/helpers cannot spend the owner's Coins or buy expansions unless explicitly authorized. Expansions must not delete or reset existing crops, animals, or property state.

## Stage 1 map consequences

Reserve placeholder expansion footprints/locked boundaries around the starter Crop Farm and future Animal Farm. The layout must allow those properties to grow without requiring a redesign of the central plaza, shops, selling area, or Arena. Stage 1 remains map-only; no expansion purchase logic or gameplay systems are authorized.

## Open balancing details

- Starting dimensions and initial crop plot count.
- Number of expansion tiers for each farm.
- Level requirement and Coin price for each tier.
- Number of additional crop plots or animal pens per tier.
- Whether storage and production stations are included in land expansions or purchased separately.
- Whether worker/Harvester equipment capacity is affected; it should remain a separate balance decision unless explicitly approved.

## Files updated

- `docs/GAME_DESIGN.md`
- `docs/DECISIONS.md`
- `docs/PROJECT_STATUS.md`
- `CLAUDE.md`
- `systems/Farming/CLAUDE.md`
- `systems/AnimalFarm/CLAUDE.md`
- `docs/changelog/2026-12-13-farm-expansion.md`

## Validation

Documentation-only update. No Roblox code was implemented or tested. No ForgeGUI assets were generated and 0 credits were spent. The only permitted implementation task remains Stage 1 — rough map/greybox, including reserved future expansion footprints.
