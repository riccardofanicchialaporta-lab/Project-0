# Fight feel plan (D-100): make the fighting the best part of the game

**User, 2026-12-19:** the fighting "kind of works but visually and functionally" is not good enough. Study the popular battlegrounds games, use them as references, and make ours top notch. ForgeGUI allowed for fight visuals and sounds, without wasting credits. Opus 5.5 subagents for the code.
References studied: The Strongest Battlegrounds, Jujutsu Shenanigans (wikis), hit-stop guides. **Principles only: never copy names, moves, animations, effects, icons or sounds (rule 8).**

## What was wrong (filmed 2026-12-19)
1. The farm HUD, gift cards and popups cover the fight. 2. A hit shows only after press + 0.2 s + network trip. 3. Dummies are stiff boxes; nobody reacts or flies. 4. All sounds are stock jump / volume-slider files. 5. Every combo ends the same. 6. Effects are neon discs and round dots. 7. The camera does nothing but jitter.

## The new fight in one paragraph
You press, and the punch lands on your screen at once: both bodies freeze for a blink, a sharp crack, petals and moonlight burst out, the enemy's body snaps back. Three hits, then you CHOOSE the ending: send them flying (stand), launch them up and follow (hold Jump), or spike them into the ground (in the air). If you wait for the glint on your fist and hit exactly then, the fourth hit is a **FULL BLOOM**: the same skill as a Perfect Pull on the farm. Enemies tumble, skid, and slam into walls. Nothing else is on the screen but the fight.

## Rules (server). Every fairness limit stays: 2 s helpless, 45 damage per combo, safe zones, who can be hit
| Thing | Rule | Numbers (Config.Combat) |
|---|---|---|
| Launch ending `finisher` | 4th hit standing: flies back, tumbles | 12 damage, 18 studs, up 28 |
| Rising ending `uppercut` | 4th hit with Jump held (remote action `strikeUp`): straight up; the attacker may hit once more in the air | 10 damage, rise 14 studs, helpless 1.1 s |
| Air follow-up `meteor` | Strike in the air at a target that is up in the air: drives it into the ground | 8 damage, then a normal knockdown inside the 2 s limit |
| Spike ending `downslam` | 4th hit in the air: into the ground where they stand, small bounce, unblockable like Slam | 12 damage |
| **Full Bloom** | The 4th press arrives 0.42 to 0.62 s after the 3rd press (server compares arrival times, so lag cancels out; holding the button never gives it). Works for all three endings | +3 damage, knockback x1.4, +0.1 Bond |
| Wall hit `wall` | A launched body that meets a wall on its way stops there | +4 damage, 0.4 s more helpless (inside the limits) |
| Lunge | Each strike carries the attacker toward the target, never closer than 4 studs, at most 5 studs | client moves itself, server calls `Movement.Allow` |
| Hit reactions | heavier stun feel, same seconds as now | unchanged |

Walls, map parts and the yard fence count; other characters and farm crops do not. Everything valuable stays decided by the server.

## Contract: CombatFx messages (server to clients). Old fields stay
- `windup`: `move` = strike1 / strike2 / strike3 / finisher / uppercut / downslam / slam / meteor / dash / "ult:..." ; new `bloom: boolean?`
- `hit`: new `bloom: boolean?`, `combo: number` (hits in this chain), `total: number` (damage in this chain), `health`, `maxHealth` (the target's, after the hit), `launch: { dir: Vector3, studs: number, up: number, kind: "back"|"up"|"down" }?`
- `wall` (new): `target`, `attacker`, `position`, `normal: Vector3`, `damage`
- `knockdown` with `move = "defeat"` is the K.O.
- `Combat` remote: new action `strikeUp` (same arguments as `strike`). Config: `Config.Combat.bloom = { from = 0.42, to = 0.62, damage = 3, knockback = 1.4, bond = 0.1 }`, `.uppercut`, `.meteor`, `.downslam`, `.wall`, `.lunge`.
- `server/Gameplay/Combat/Ragdoll.luau`: `Ragdoll.Start(model: Model, velocity: Vector3?)`, `Ragdoll.Stop(model: Model)`. Safe on any model, never errors.
- Client `CharacterAnims`: `Anims.Play(name, fade?)` for yourself, `Anims.PlayOn(model, name, fade?)` for others and dummies (local looks only). A missing clip is skipped.
- `shared/Gameplay/CombatAssets.luau`: `Textures`, `Sounds` (each name has a list of ids, one is picked at random), every entry has a built-in fallback. Written by the main session.
- Player attribute `InFight` (set on this device only, by CombatClient): true while the fight HUD shows. The farm HUD, cards, gifts and popups hide or wait while it is true.

## Feel targets (client)
| Event | Both bodies freeze | Camera | Also |
|---|---|---|---|
| Strike 1 to 3 | 0.05 s | small kick in the hit direction | flash 0.06 s, streak sparks, crack sound (3 to 4 variants, rising pitch) |
| Ending | 0.10 s | kick + field of view punch 4 degrees | shock ring, dust, ground crack, deep hit |
| **Full Bloom** | 0.16 s | stronger + 1 to 2 bright/dark impact frames | petals, moon flash, chime + boom |
| Perfect Guard | 0.12 s | small | ring, glass chime |
| Wall | 0.08 s | shake | cracks on the wall, debris |
| K.O. | 0.25 s slow finish | slow push-in | "K.O." |
| Got hit | 0.05 s | directional | red screen edge |
- **Show your own hit at once:** at the end of your wind-up the client checks reach and cone itself and plays the impact; the server's `hit` for the same target within 0.5 s only adds the number and corrects mistakes.
- Hit-stop freezes animations only, never input. Shake has the existing on/off switch; impact frames are switched off with it and never flash more than 3 times a second.
- Everything pooled; phones get half the particles. No per-frame work when nothing is on screen.

## Who builds what (no two people in one file)
| Part | Files |
|---|---|
| A. Rules and dummies | server `Combat.luau`, `Dummies.luau`, `Guardians.luau`, `Net.luau`, Config.Combat |
| B. Hit effects, camera, animations, prediction | client `CombatFx.luau`, new `CombatCamera.luau`, `CharacterAnims.luau`, `CombatInput.luau`, `CombatClient.luau` |
| C. Fight HUD and clean screen | client `CombatHud.luau`, new `FightScreen.luau`, `Panels.luau`, `GameplayClient.client.luau`, `FirstFiveMinutes.luau` |
| D. Ultimates and spirit pets (second wave) | server `PetMoves.luau`, new client `UltimateFx.luau` |
| E. Pet bodies (second wave) | server `BattlePet.luau`, new shared `PetBodies.luau` |
| Main session | `CombatAssets.luau`, textures, sounds, animations, `Ragdoll.luau`, Studio, tests |
