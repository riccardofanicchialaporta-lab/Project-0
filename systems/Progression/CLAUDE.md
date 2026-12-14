# Nightgarden Progression System Instructions

Read `docs/GAME_DESIGN.md`, `docs/DECISIONS.md`, `docs/DEVELOPMENT_ROADMAP.md`, and `docs/PROJECT_STATUS.md` before changing progression.

## Launch progression
- Use one permanent Player Level; there is no Rebirth system and no level reset.
- Player XP, Battle Rating, individual Pet Level (1–15), and Animal Farm production-animal tiers are separate systems.
- Trait/ability cards are awarded at approved Player Level milestones: show three choices, include at least one new trait when an eligible unowned trait exists, offer no more than two upgrades to owned traits, and let the player choose one.
- Preserve the one-time 10-active-minute Welcome Boost and all approved launch level/reward rules.
- Player Levels unlock appropriate launch features, seeds, pets, farm expansions, and rewards.

## Explicit launch exclusion: player classes
Selectable player classes (Farmer, Raider, Battler) are **not part of the initial release**. They are reserved for Post-launch Update U1 in `docs/DEVELOPMENT_ROADMAP.md`. Do not implement class selection UI, class bonuses, class switching, class data, or class-based restrictions during the launch build.

This exclusion does not affect pet roles/specializations. Worker, Guardian, Raider, and Harvester pets remain part of the launch design. A Raider pet is not the same thing as a Raider player class.

The old idea of unlocking a player class at Level 10 is provisional and must be reconsidered when the user explicitly authorizes Post-launch Update U1. Do not assume Level 10 remains the unlock level.

## Post-launch class update
When separately authorized after launch, classes may specialize the player as Farmer, Raider, or Battler. Reassess unlock level, bonuses, respec model, and balance at that time. Keep bonuses modest and server-authoritative; do not create a mandatory class for any core activity or a pay-to-win advantage.

## Documentation and testing
Update this file only when permanent progression implementation rules change. For every meaningful task, update the relevant changelog, `PROJECT_STATUS.md`, and `DECISIONS.md` when a decision changes. Never report planned mechanics as implemented.
