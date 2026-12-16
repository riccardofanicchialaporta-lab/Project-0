# Combat, Health, and Recovery subsystem instructions

> **Official fight design: `docs/COMBAT_DESIGN.md` (D-082).** Build from it. If a line below disagrees, that file wins. Key changes from 2026-12-16: normal crops in a bag are always safe (D-080); losing a fight never costs an owned item (D-081); launch has Casual 1v1 only, with Ranked and team fights as updates (D-079); Pet Link and the Ultimate became Moonbond; three hits then a fourth knockback hit, only Guardian and Raider pets fight, each in one of four classes with its own ultimate (D-083, D-085); rarity adds at most 8% (D-086); owners can accept a closed 1v1 raid duel, with no outside helpers (D-084).

Canonical design: `docs/GAME_DESIGN.md`, Sections 9.0–9.13. Shared movement requirements: `systems/Movement/CLAUDE.md`.

## Core integration rule

Nightgarden has one shared combat language used in three contexts: (1) objective-based raid/farm defense, (2) non-ranked open-world skirmishes around exposed cargo/active raids, and (3) deliberate Arena Casual/Ranked matches. Controls, movement, player/pet partnership, health persistence, animation language, and server validation should remain consistent. Objectives, eligibility, and rewards change by context. Do not build three unrelated combat systems.

## Seamless integration is mandatory

Nightgarden combat must flow out of the shared world rather than feeling like a separate minigame. Use one reusable combat controller/state model for raids, farm defense, exposed-cargo skirmishes, Casual Arena, Ranked Arena, and team formats. Context changes the objective, eligibility, scoring, and rewards—not the core controls, movement, avatar/pet partnership, health, or animation language.

- Chases and Wilds fights begin and resolve in-place in the connected world. **Except for the raid duel (D-084),** do not teleport players to a separate fight instance or make them open a battle menu to defend a raid or contest exposed cargo.
- Let normal traversal flow into combat: detect threat/objective, turn/aim, dodge or block, attack, command pet, resolve the objective, then continue moving/escaping/selling/defending. Avoid hard cuts, long forced animations, or full-screen mode switches.
- Preserve position and all relevant persistent state across transitions: avatar health, pet health, cooldowns, equipped pet, class/traits, and carried crop/animal/cargo. Never auto-heal or reset a pet when combat begins or ends.
- Keep contextual UI concise and readable; show only the alerts, health, target, carried objective, and action feedback needed for the current encounter.
- Protect safe zones and eligibility boundaries. Seamless does not mean unrestricted PvP everywhere.
- Arena matches remain deliberate: players visit/interact with the Arena and explicitly choose Casual or Ranked. Casual, Team and Custom matches use the Arena physically inside the same connected map/server. **Ranked matches run on a separate Ranked server (D-059)**, entered from the in-world Ranked queue; use the exact same combat controller there. Use only a short ready-up/countdown and clear match boundary. Avoid a disconnected minigame feeling or unnecessary teleport/loading.
- For the Ranked server handoff, preserve player/pet health, cooldowns and loadout across the teleport and return players to the world afterwards. If any other separate server/instance later becomes technically necessary, preserve state and keep transitions coherent; explain the reason and obtain user approval before changing the connected-world design.
- Only explicit Arena Ranked matches can change Battle Rating. Field fights and Casual matches never do.

**Required playtest:** demonstrate one continuous field encounter from carrying a resource into combat and back to the delivery/escape objective, then demonstrate entering an Arena match with the same controls, pet, health model, and movement. The user must approve the feel; script-level tests alone are insufficient.

See GDD Sections 9.0.2 and 9.4.2.

## Combat partnership: avatar + pet

The player avatar is the primary directly controlled fighter. The selected Battle Pet is an active combat partner, not a cosmetic follower and not an autonomous unit that wins fights independently.

Prototype requirements:
- Player controls basic attack timing, movement, dodge, block/counter, positioning, and target choice.
- Battle Pet follows and repositions around its owner/current target.
- Pet provides a limited readable assist and one deliberately activated signature ability.
- Pet roles should be tactically distinct (damage, interruption, protection, mobility, control, or support).
- Pet AI must not spam off-screen attacks, create unavoidable stun locks, or override the player's control.
- `Pet Link` is replaced by Moonbond (`docs/COMBAT_DESIGN.md` section 5).

## Encounter types and objectives

1. **Raid / farm defense:** The raider must capture an eligible crop/animal and successfully extract it. The defender wins by interrupting capture or stopping extraction so the asset is recovered. Combat serves the theft objective; it is not merely a deathmatch.
2. **Open-world skirmish:** Non-ranked conflict in exposed areas, only around someone carrying a stolen, Giant or Colossal crop, or inside the marked Wilds. Safe zones protect spawn, essential shops, and selling interactions. Recommended default: players with no exposed cargo are not freely attackable everywhere; exact boundaries/eligibility remain open. No Battle Rating changes.
3. **Arena Casual:** Formal Arena match entered deliberately; no Battle Rating change.
4. **Arena Ranked:** Formal Arena match entered only by explicit player choice; Battle Rating changes according to opponent rating.

Never conflate field combat or raid combat with Arena Ranked matches. No accidental Ranked entry.

## Player/owner defense choices

When the owner's farm is raided, the owner chooses:
- **Fight personally:** Enter the encounter and fight the raider alongside equipped Guardian pet(s), using the shared movement/combat kit.
- **Remote defense:** Stay remote and activate defensive abilities that temporarily improve Guardian effectiveness. These abilities support the pet fight; they are not automatic guaranteed wins.

The owner is not penalized for intervening. Active owner defense should be more effective than unattended automatic defense. Outside helpers are dropped (D-084).

## Combat feel and action design

Approved visual direction: smooth, stylized, responsive arcade action—not realistic/heavy physics or default ragdoll. Keep the initial action set simple:
- Four-hit combo: three hits, then a knockback punch or kick (D-083).
- Dodge/evade using shared dash, side-jump, or slide.
- Block/timed counter.
- One selected pet signature ability.
- Positioning and target selection.

Every attack needs readable anticipation, active window, and recovery. Dodges, counters, hit reactions, and pet abilities need clear tells. Use controlled knockback, restrained hit-stop/camera feedback, readable VFX and appropriate sound. Do not hide hitboxes or opponent telegraphs. Avoid automatic long combos, stun locks, or long invulnerability.

Test the same combat language in raids, exposed-cargo skirmishes, Casual Arena, Ranked Arena, and team modes. Uneven formats (2v1, 3v1, 3v2) are custom/challenge formats initially, not ordinary ranked queue formats.

## Combat reference: Chess Battlegrounds

The user wants Nightgarden's combat to take inspiration from both the responsive fighting style and the seamless integration of battles into play in Roblox **[STOCKFISH] Chess Battlegrounds** by LocoStudios. Battles should flow naturally from ordinary world activity, not feel like a disconnected minigame. The reference's public controls are useful inspiration, but do not assume its internal architecture: https://www.roblox.com/games/99178169007202/Chess-Battlegrounds. The public listing describes primary punch, Ultimate Mode, block, dash, and an evasive/recovery input while ragdolled, and says it supports PC, console, and mobile. Treat this as a reference for concise actions, responsiveness, recovery/counterplay, and cross-device controls—not as a feature specification or proof of its exact animation implementation.

Adapt the broad principles to Nightgarden's own identity: stylized smooth arcade combat, the shared movement kit, the directly controlled avatar plus active Battle Pet, and the same underlying combat language across raids, exposed-cargo skirmishes, and Arena fights. Do not copy its chess theme, names, branding, characters, map, animations, UI, assets, code, or distinctive move designs.

Keep the first action set concise: basic attack/combo, block/timed counter, dash/dodge, and pet signature ability. Breakout and Moonbond are part of the design; Moonbond must pass the Stage 13 test to stay. Avoid long hit-locks, input delays, unreadable effects, and uncontrolled ragdoll. Validate PC, touch, and controller parity.

See `docs/GAME_DESIGN.md`, Section 9.4.2, for the full reference rationale and prototype acceptance tests.

## Shared movement in combat

Use the same baseline movement kit in open-world skirmishes, raids/defense, and Arena fights: double jump; directional side jump/air dash; forward dash-jump; grounded slide; flips as aerial-move animations. All players should have the baseline kit. Exact tuning and device input are provisional. Movement must reward timing and positioning without granting long/unconditional invulnerability. Validate movement state, speed, displacement, jump count, and cooldowns server-side. See `systems/Movement/CLAUDE.md`.

## Persistent health

Player and pet health persists after every encounter. Never automatically restore full health at encounter completion. Health regenerates gradually only while out of combat, after a configurable delay. Exact rates and delay remain open. The same health state must persist through equip/unequip, farm switching, teleporting, and rejoining. Display health clearly before Arena queueing; do not silently heal to full between matches.

## Activity-specific pet cooldowns

- Battle pet(s) deployed in an Arena match that ends in defeat: Battle Recovery cooldown.
- Raider pet(s) committed to a failed/defeated raid: Raid Recovery cooldown.
- Guardian pet(s) defeated/failing while defending: no defense cooldown; current health persists and regenerates naturally.

Do not make these cooldowns interchangeable. Store them as separate activity states. Display current health and remaining cooldown. Server-authoritative validation is mandatory. Exact cooldown durations are configurable and open.

## Rewards and ranking

- Only explicit Arena Ranked matches affect Battle Rating.
- Higher-rated opponent defeated = more rating; equal = standard; lower = less.
- Losing to a higher-rated opponent = lose less; equal = standard; lower = lose more.
- Casual and field/raid combat do not affect Battle Rating.
- Early lifetime victory milestones: 1, 5, 10, 15, 20.
- Arena rewards can include Coins, Battle Tokens, XP, pet XP, Victory Crates, exclusive shop items, and rank rewards.
- Do not award Ranked rewards for open-world kills or raid outcomes.
- Apply anti-boosting, repeat-opponent, disconnect, and win-trading protections.

## Fairness, safe zones, and abuse prevention

- Formal Ranked matches must always be deliberately entered through the Arena.
- Safe-zone boundaries must be designed before enabling general field attacks.
- Who can be attacked is settled in `docs/COMBAT_DESIGN.md` section 6. Protect spawn, essential shops, and seller service interactions.
- No client may set health, regeneration, cooldown expiry, damage, pet AI outcomes, hit registration, or combat outcomes.
- Validate distance, state, attack rate, target eligibility, team membership, cooldowns, encounter phase, safe-zone status, and objective state on the server.
- Prevent health reset exploits by swapping pets, changing farms, teleporting, or reconnecting.
- Never use client-reported kills to transfer crops/animals or award currency/rank.

## Testing and approval

Do not mark combat complete from code correctness alone. Test:
- Input response and animation blending.
- Hit registration and latency.
- Movement parity on PC, mobile, and controller.
- Raid extraction/interruption.
- Owner personal defense and remote defense.
- Raid duel: accept, move, win, lose, time-out, leaving, crash, and the crop handed over once.
- Persistent health and separate cooldowns.
- Safe zones and cargo eligibility.
- Team coordination and anti-stun-lock behaviour.
- Casual/Ranked separation and rating calculations.

Review actual gameplay footage and obtain user approval before ForgeGUI polishes combat presentation. ForgeGUI remains part of the production workflow for approved visual/audio assets after functional testing; do not spend credits during Stage 1 map work.
