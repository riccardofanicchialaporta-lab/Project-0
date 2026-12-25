# Every sound and how to hear it (D-131)

Few sounds, only where they make a small moment better. Not every button has one, and nothing plays all the time.

**Our own sounds (user, 2026-12-23).** 72 short sounds, made with our own code (`tools/sounds/make_sounds.py`) and with ElevenLabs (`tools/sounds/elevenlabs/`), all in one file: `sounds/nightgarden_sounds.flac`. The game plays small pieces of that file (`src/shared/Gameplay/SoundSheet.luau`).

**Not switched on yet:** the file must be uploaded to Roblox first. For that the user shares the folder `sounds` in Studio (Assistant settings, MCP Permissions, Local file access); then its number goes into `SoundSheet.id`. Until then the game plays short sound effects from Roblox's own licensed libraries, the ones below. ElevenLabs: 33 of the 36 free credits are used.

**No music at all until the user chooses it.** `Music.luau` has two empty lists, `calm` and `fight`; put the numbers of the chosen tracks there. No stings, no jingles.

## Farm
| Sound | How to hear it |
|---|---|
| plant (soil) | Plant a seed |
| pull (earth sliding) | Each tug on a Giant or Colossal crop |
| harvest (pop) | Crops arrive in the bag. Very soft while a Harvester pet works |
| perfect (plucked string) | Perfect Pull; higher with every one in a row |
| coins | Coins come in, at most every 0.6 s |
| cash | Buy something in a store |
| levelUp | A new Level |
| pop, firework, happy | A new field opens |
| lesson (soft pluck) | A new hint or lesson appears |

## Fights
| Sound | How to hear it |
|---|---|
| swing, swingHeavy | A punch or a heavy move through the air |
| hit1, hit2, hit3, finisher, uppercut, downslam | Punches that land; the last one of a row is the deepest |
| block, perfect, guardBreak | Block, block at the last moment, a broken block |
| wall, land, skid | Thrown into a wall, falling, stopping hard |
| ko, getup | Knockout, getting up |
| petMove, ultCharge, warn, ultimate, moonbond | Pet move, ultimate loading, warning, ultimate, bond move |
| bloomReady, bloom | The strong punch is ready, and lands |
| elStone, elWater, elIce, elFire, elThunder, elWind, elMoon, elDark | Under the impact of an ultimate: each of the 60 has one that fits it (only in our own file) |
| count, round | Countdown, the fight begins, overtime, an opponent is found |
| chime / lose, win + cheer | Round won or lost, whole fight won |

## Hatching
swing, hit, crack, bell (every punch), rise and rumble (before the egg opens), boom, chime, firework, happy (the bigger the pet, the more of them), fall.

## Menus
click: only a real press, very soft. pop: a window or a notice. Nothing on hover.

## Music
None. The user chooses it himself.

Both volumes are in Settings.

## Still wanted (2026-12-25, fix plan)
Free of charge once somebody makes or picks them; the game is complete without them. A waterfall loop for the plaza, a click when an Arena circle turns green, a match horn, a rope creak, seeds rustling in the hand, a heartbeat and a long breath in while the egg builds up, glass breaking, a heavy landing, an air whoosh, pet attacks (bite, claw, dig, dive, roar), a chime when the ultimate is full, and a small tick when an attack is ready again.
