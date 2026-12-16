# Nightgarden Progression System Instructions

Read `docs/GAME_DESIGN.md`, `docs/DECISIONS.md`, `docs/DEVELOPMENT_ROADMAP.md`, and `docs/PROJECT_STATUS.md` before changing progression.

## Launch progression
- Traits, the level table and XP changes: `docs/SUCCESS_PLAN.md` B1 and B6.
- Use one permanent Player Level; there is no Rebirth system and no level reset.
- Player XP, Battle Rating, individual Pet Level (1–15), and Animal Farm production-animal tiers are separate systems.
- Trait/ability cards are awarded at approved Player Level milestones: show three choices, include at least one new trait when an eligible unowned trait exists, offer no more than two upgrades to owned traits, and let the player choose one.
- Preserve the one-time 10-active-minute Welcome Boost and all approved launch level/reward rules.
- Player Levels unlock appropriate launch features, seeds, pets, farm expansions, and rewards.

## Implementation notes (Stage 6, 2026-12-14)
- Code: `src/server/Gameplay/Progression/Progression.luau`. All numbers (XP per action, per-minute XP cap, `XpToNext` curve, level reward table, Welcome Boost effects) live in `src/shared/Gameplay/Config.luau` and are placeholders (D-066).
- XP only comes from server-side actions (planting, harvesting, mutation bonus). The client never sends XP. A per-minute cap (after the boost) blocks macro farming.
- Level rewards are granted exactly once, tracked by `progression.rewardsGrantedThrough`. Unlock flags are derived from level, never stored or sent by the client.
- Welcome Boost: granted once, only to a brand-new profile (`isNew`). Counts down only while the player is online; remaining seconds are saved. Never re-granted, including on rejoin. Effects: growth (applies to crops planted while boosted), harvest quantity, XP and sale income. It does not affect combat, raids, Guardians or random reward odds (GDD 10.4).
- Studio test profiles: the test hook's `ResetProfile` only works in memory mode, so it can never reset a saved live account.

## Explicit launch exclusion: player classes
Selectable player classes (Farmer, Raider, Battler) are **not part of the initial release**. They are reserved for Post-launch Update U1 in `docs/DEVELOPMENT_ROADMAP.md`. Do not implement class selection UI, class bonuses, class switching, class data, or class-based restrictions during the launch build.

This exclusion does not affect pet roles/specializations. Worker, Guardian, Raider, and Harvester pets remain part of the launch design. A Raider pet is not the same thing as a Raider player class.

The old idea of unlocking a player class at Level 10 is provisional and must be reconsidered when the user explicitly authorizes Post-launch Update U1. Do not assume Level 10 remains the unlock level.

## Post-launch class update
When separately authorized after launch, classes may specialize the player as Farmer, Raider, or Battler. Reassess unlock level, bonuses, respec model, and balance at that time. Keep bonuses modest and server-authoritative; do not create a mandatory class for any core activity or a pay-to-win advantage.

## Documentation and testing
Update this file only when permanent progression implementation rules change. For every meaningful task, update the relevant changelog, `PROJECT_STATUS.md`, and `DECISIONS.md` when a decision changes. Never report planned mechanics as implemented.
