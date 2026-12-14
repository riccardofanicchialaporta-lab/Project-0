# Changelog — 2026-12-13: Combat locations, persistent health, and pet recovery

**Type:** Design/documentation update from user clarification.
**Implementation:** None. No Roblox game code, map, UI, or assets were built.
**ForgeGUI credits spent:** 0.
**Approval:** The user clarified the intended fight locations, health persistence, and pet cooldown distinctions. Exact rates, durations, and safe-zone boundaries remain open.

## Decisions recorded

- Formal Casual and Ranked fights take place in the dedicated Arena. Players explicitly choose Casual or Ranked; Ranked is never automatic.
- Open-world skirmishes can occur outside the Arena, including attacks on exposed players transporting harvested or stolen resource bundles toward a seller. These fights are not Ranked and do not change Battle Rating.
- Reserve/propose safe zones around spawn and essential services; exact boundaries and attack eligibility for players not carrying resources remain open.
- Player and pet health persists after all encounters. No instant full-health reset at the end of a fight.
- Player and pet health regenerates gradually only while out of combat. Exact delay and regeneration rates remain open.
- Battle pet(s) deployed in an Arena fight that ends in defeat receive a Battle Recovery cooldown.
- Raider pet(s) involved in a failed/defeated raid receive a Raid Recovery cooldown.
- Guardian pet(s) that fail/are defeated while defending receive no defense cooldown; their health still persists and naturally regenerates.

## Files updated

- `docs/GAME_DESIGN.md`
- `docs/DECISIONS.md`
- `docs/PROJECT_STATUS.md`
- `CLAUDE.md`
- `systems/Battles/CLAUDE.md`
- `systems/Pets/CLAUDE.md`
- `systems/Raiding/CLAUDE.md`
- `systems/Combat/CLAUDE.md` (new)

## Validation

Documentation changes only. No gameplay behavior or technical implementation has been tested. The current authorized development task remains Stage 1 — rough map only.
