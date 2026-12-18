# Pets subsystem instructions

Canonical design: `docs/GAME_DESIGN.md`, Sections 6, 9, 10, 11, 12, and 13.

Four specializations are planned: Worker, Guardian, Raider, and Harvester. **Only Guardian and Raider pets fight. Each needs a `class` field: Balanced, Fast, Heavy or Reach (D-085).** Workers and Harvesters have no combat data. Keep permanent pet ownership separate from temporary health, activity cooldown, and battle/raid state.

## Persistent health

Pet health persists across all encounters. Never refill a pet to full automatically at the end of a fight, after a raid, on equip/unequip, farm switching, teleport, or rejoin. Pets regenerate gradually while out of combat; exact delay/rates are configurable and still open.

## Role/activity-specific cooldowns

- Battle pet(s) deployed in an Arena match that ends in defeat receive a Battle Recovery cooldown.
- Raider pet(s) assigned to a raid that ends in defeat/failed extraction receive a Raid Recovery cooldown.
- Guardian pets that fail or are defeated while defending do NOT receive a defense cooldown. Their health remains at its current value and naturally regenerates out of combat.

Cooldowns are separate by activity, server-authoritative, visible to the player, and saved when they can outlast a session. Exact durations are provisional.

Guardian automatic defense is intentionally weaker than active owner intervention. The owner chooses a raid duel (D-084), a chase on foot, or remote defensive abilities that empower the pets. Outside helpers are dropped (D-084).

Phantom Fox (working name) anonymizes public raid notifications/history only; it does not hide physical presence or server moderation identity. Harvester pets automate mature crop collection under configured online/storage rules; exact Animal Farm collection behavior is open. Do not implement in Stage 1.

## Duplicate merging and individual pet levels

Players can merge duplicate copies of the same pet species to level up a selected pet. This is separate from Animal Farm production-animal merging. Individual pets progress from Level 1 to Level 15. Each level gives a small, role-specific improvement; do not grant large blanket stat increases. At Level 15, offer three pet-specific special abilities and let the owner permanently select exactly one. The choice is irreversible after explicit confirmation.

Use the recipe, costs, values and Level 15 choices in `docs/SUCCESS_PLAN.md` B2. **All 120 launch pets are in `docs/PET_CATALOGUE.md` (D-087, D-089).** A Worker's power applies to every crop, ×1.5 on its favourite crop (`crop` field), then the per-crop caps. Harvesters are sold directly, never hatched. Rarities go up to Mythic. Do not invent pets outside it. The built Meadow Egg odds and the 100-pet limit change to the catalogue values. Protect favourited/locked, equipped, and actively assigned pets from accidental consumption. Process merges atomically on the server and prevent duplication or loss on failure. Pet Level is separate from Player Level and from Player Level trait-card selections.


## Implementation notes — Stages 8–9 (2026-12-14, placeholder values, D-071)

- Code: `src/server/Gameplay/Pets/Pets.luau` (hatch, equip/unequip, lock, followers, snapshot) and `Pets/WorkerEffects.luau` (pure `Compute` plus `For(player)`). Data: the `pets` section of the player profile (`{version, nextId, owned = {[id] = {species, level, locked, obtainedAt}}, equipped = {ids}}`), cleaned on every load by `normalizePets` in `PlayerDataBridge`. Schema v2 added it (migration in `Data/Schema.luau`).
- Catalogue in `src/shared/Gameplay/Config.luau`: `Pets`, `Eggs`, `PetRarities`, `PetSlots` (4, shared by every role, D-073), `PetSlotsMax` (5 with the Robux slot), `MaxPets`, `WorkerCaps`, `WorkerDiminishing`. Every number is a placeholder.
- Eggs cost Coins only; the roll is server-side; odds are shown at the Egg / Pet Shop before buying and in the pet panel. Charge, roll and grant happen with no yield in between.
- Only the Worker role exists so far. Guardian/Raider/Harvester, pet levels (field exists, always 1), merging (Stage 10) and Battle Pets are not built.
- The lock flag is saved and shown; it starts protecting pets once merging exists.
- Followers are welded placeholder balls with name labels (no animation).

## Pet slots (D-073)

- Base slots `Config.PetSlots` = 4, shared by Workers, Guardians and every later role. No per-role slots.
- The bought slot is `pets.extraSlots` (0–1) in saved data, read through `Bridge.PetSlots(profile)`. Only the server may set it, from a verified Robux purchase (Stage 24). Never accept it from a client request.
- No equip cooldown: swapping at any time is intended.
