# Player Movement subsystem instructions

Canonical design: `docs/GAME_DESIGN.md`, Section 9.4 (Shared movement kit), and `docs/DECISIONS.md` D-034.

## Purpose

Movement is a shared, skill-based system used for normal traversal, open-world skirmishes, crop/animal raids, farm defense, and Arena combat. It should feel responsive and expressive while remaining readable and fair on PC, mobile, and controller/console.

## Planned baseline move set

- **Double jump:** One additional jump while airborne; refreshes on landing.
- **Directional side jump / air dash:** A short left/right aerial burst.
- **Forward dash-jump:** A forward burst combined with a jump. Treat forward and side air movement as directional variants of one shared air-mobility charge/cooldown unless prototyping proves a better design.
- **Ground slide:** A short momentum-based slide while grounded and moving. It may help evade attacks or pass suitable low obstacles. Slope interactions are provisional.
- **Flip:** Forward/back/side flip animations can accompany aerial maneuvers. A flip is primarily animation/readability, not a separate attack or long invulnerability state.

## Design constraints

- The baseline kit is available to all players early; do not lock basic moves behind Robux or high levels.
- Do not introduce a stamina bar in the first prototype unless cooldown-based balancing proves inadequate.
- Cooldowns, distance, duration, air control, slide friction, jump height, movement speed, and input mapping are all provisional and must be tuned in a playable test.
- Avoid unconditional or long invulnerability. Any brief dodge window must be necessary, short, readable, and server-validated.
- Classes and ability cards may modify mobility modestly, subject to strict caps. No build should make a player impossible to catch or hit.
- Do not reset persistent player/pet health, recovery state, or unrelated cooldowns when using movement.
- Movement must not bypass farm ownership, access permissions, safe-zone boundaries, raid eligibility, or Arena boundaries.

## Controls and devices

Design an intuitive layout for keyboard/mouse, mobile touch, and controller/console. Do not hard-code final button placement before a prototype is reviewed. Mobile controls must not require simultaneous multi-finger combinations that are difficult to execute. The player should be able to jump, use the air-mobility action, slide, attack, defend, and trigger the pet ability without confusing overlap.

## Technical and security requirements

Consider a dedicated MovementService or equivalent server-owned movement-state component. Keep input collection and responsive presentation client-friendly, but the server validates whether the move is allowed and whether the resulting movement remains within accepted limits.


- Use client responsiveness where appropriate, but validate movement state and limits on the server.
- The server must validate jump count, dash/slide eligibility, cooldowns, movement speed, and plausible displacement.
- Prevent remote spam, speed exploits, infinite air jumps, repeated dashes, teleporting, and movement through restricted geometry.
- Test latency, slopes, edges, collisions, narrow routes, and mobile input.
- Do not claim movement is complete until tested in the shared world, raid/defense encounters, and Arena modes.

## Stage boundary

Movement is a planned future system. Current authorized implementation is Stage 1 rough map only. During Stage 1, reserve sufficient path width and open traversal space, but do not implement movement abilities, animations, UI, or movement tutorials.

ForgeGUI may enhance approved movement animations/VFX only after the functional movement prototype has been implemented, tested, presented, and explicitly approved.

## Feel and presentation

Movement and combat animation must feel stylized, fluid, and responsive rather than realistic or heavy. Use readable acceleration/easing, smooth state transitions, and controlled momentum. A move should respond promptly to input while still having enough animation anticipation/recovery to communicate its timing. Avoid excessive ragdoll, uncontrolled physics impulses, or long animation locks.

The requested feel is arcade-like and polished: clear double-jump, air-dash/side-jump, dash-jump, slide, flip, and landing animations; clean blending between locomotion and movement states; restrained camera/VFX feedback; and consistent behavior across PC, mobile, and controller. Flips are animation treatments for movement, not an independent combat advantage.

Do not use a 3D geometry generator as if it were an animation/rigging system. Validate exported assets and use Roblox-native animation assets/Animator integration for runtime playback. Movement values and animation timing remain subject to in-game prototype review.
