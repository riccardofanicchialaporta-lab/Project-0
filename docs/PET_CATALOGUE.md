# Nightgarden — Pet Catalogue

**Status:** official launch list (D-087). The user asked on 2026-12-16 for at least 120 pets at launch.
**Total: 120 pets** in 12 eggs: 56 Workers, 30 Guardians, 30 Raiders, 4 Harvesters. By rarity: 10 Common, 24 Uncommon, 42 Rare, 31 Epic, 13 Legendary.
**Names and numbers are Claude's proposals.** The user can change any of them. Five pets are built: Dusk Rabbit, Stoneshell Turtle, Root Mole, Ember Bee and Lantern Fox.

Rules:
- **Every pet is its own animal with its own look.** Recolours never count toward the 120.
- A builder does not invent pets. To change one, edit `tools/pet_catalogue/pets.py`, run `generate.py` beside it, and this file is rebuilt and checked for duplicates.
- Pets are data: a new one is a new row plus a model and animations, never new game code.
- Tone: a real animal you recognise, with one cool fantasy twist (D-064). No cute pastel, no horror.
- How fighting works: `COMBAT_DESIGN.md`. Merging and selling: `SUCCESS_PLAN.md` B2 and B9.

---

## 1. The 12 eggs

| Egg | Opens at Level | Price in Coins | Rarities inside |
|---|---|---|---|
| Meadow Egg | 1 | 300 | 4 Common, 3 Uncommon, 2 Rare, 1 Epic |
| Dusk Egg | 8 | 2,500 | 3 Common, 3 Uncommon, 2 Rare, 2 Epic |
| Thicket Egg | 12 | 5,000 | 3 Common, 3 Uncommon, 2 Rare, 2 Epic |
| Tide Egg | 15 | 9,000 | 3 Uncommon, 4 Rare, 2 Epic, 1 Legendary |
| Storm Egg | 18 | 15,000 | 3 Uncommon, 4 Rare, 2 Epic, 1 Legendary |
| Frost Egg | 21 | 25,000 | 3 Uncommon, 4 Rare, 2 Epic, 1 Legendary |
| Cinder Egg | 24 | 40,000 | 3 Uncommon, 4 Rare, 2 Epic, 1 Legendary |
| Hollow Egg | 27 | 65,000 | 3 Uncommon, 4 Rare, 2 Epic, 1 Legendary |
| Crystal Egg | 30 | 100,000 | 4 Rare, 4 Epic, 2 Legendary |
| Ruin Egg | 33 | 160,000 | 4 Rare, 4 Epic, 2 Legendary |
| Eclipse Egg | 36 | 250,000 | 4 Rare, 4 Epic, 2 Legendary |
| Moonfall Egg | 40 | 400,000 | 4 Rare, 4 Epic, 2 Legendary |

**Odds in every egg**, in the order the pets are listed: 20 / 16 / 14 / 12 / 11 / 9 / 7 / 5 / 4 / 2 percent. Always shown before buying, with a picture of each pet. Eggs cost Coins only.

## 2. Worker powers

Each Worker has one power. Its strength depends on rarity. It is **1.5 times as strong on its favourite crop**, so different Workers suit different farms. The existing limits on stacking stay (D-071).

| Power | Common | Uncommon | Rare | Epic | Legendary |
|---|---|---|---|---|---|
| **growth**: crops grow faster | +10% | +12% | +14% | +17% | +20% |
| **size**: big sizes are more likely | +17% | +20% | +24% | +28% | +33% |
| **yield**: chance of one extra crop | +20% | +25% | +30% | +35% | +40% |
| **mutation**: mutations are more likely | +35% | +42% | +50% | +60% | +70% |
| **sell**: crops sell for more | +6% | +7% | +8% | +10% | +12% |

There are no Legendary Workers at launch. The column is for updates.

## 3. Fighting pets

The class sets how the player fights (`COMBAT_DESIGN.md` 5.1). Each pet also has a **pet move** and an **ultimate**.

**Pet moves**

| Type | Move | What it does |
|---|---|---|
| Guardian | Grip | Bites and holds the enemy for 1 s |
| Guardian | Brace | The next hit you take is thrown back |
| Guardian | Screech | Stops an attack the enemy is starting |
| Guardian | Ram | A far push that cannot be blocked |
| Guardian | Wall | Raises a small wall in front of you for 3 s |
| Guardian | Snare | Leaves a trap on the ground that holds for 1 s |
| Guardian | Stomp | A shockwave slows the enemy for 2 s |
| Guardian | Shelter | Blocks the next two hits from any side, for up to 3 s |
| Raider | Ash Step | You jump back and leave a cloud |
| Raider | Slip | You dash behind the enemy |
| Raider | Fade | You are hard to see for 1.5 s, but can still be hit |
| Raider | Flare | Your next hit cannot be blocked. Bright glow as a warning |
| Raider | Twin Leap | Refills your dodge and speeds you up for 2 s |
| Raider | Upheaval | The ground cracks under the enemy after 0.6 s and trips them |
| Raider | Lash | Pulls the enemy closer |
| Raider | Mark | Your next fourth hit does +5 |

**Ultimates.** There are 20 kinds, each used by exactly three pets. **All 60 have their own name, look, sound and animation.** The kind only decides how it works and how to avoid it, so players can learn 20 answers instead of 60. Legendary pets add one extra surprise to their kind, shown to the user before it is built.

| Kind | What happens | How to avoid it |
|---|---|---|
| Pack | Three run in side by side | Jump, or stand between two |
| Charge | Runs straight through | Dodge sideways. It cannot turn |
| Dive | Vanishes, then strikes from above | Watch the shadow and dodge |
| Line | The ground bursts in a long line | Step sideways |
| Ring | A ring spreads along the ground | Jump over it |
| Wave | A wide wall sweeps forward | Block it |
| Copies | Many rush in, only one is real | The real one leaves footprints |
| Flurry | Five fast slashes, then a big one | Block the first and it ends |
| Passes | Passes through three times | Guard in rhythm |
| Swarm | Many small ones hunt for 2 s | Dodge at the last moment |
| Cage | Lights circle you and burst in turn | Escape through the gap |
| Crash | Leaps and lands in a marked circle | Leave the circle |
| Rain | Things fall on marked spots | Keep moving |
| Beam | A long beam turns slowly | Slide under it or run behind |
| Pull | A whirl drags you in, then bursts | Dodge out before the burst |
| Rebound | Bounces off the walls | Stay in the middle and step aside |
| Quake | The ground shakes three times | Jump on each beat |
| Howl | A cone of sound in front | Get to the side or behind |
| Eruption | Glowing cracks, then fire | Stand between the cracks |
| Eclipse | The arena goes dark except one spot | Reach the light |

## 4. All 120 pets

### Meadow Egg (Level 1, 300 Coins)

| # | Pet | Type | Rarity | Odds | Power, or class and move | Favourite crop, or ultimate (kind) |
|---|---|---|---|---|---|---|
| 1 | Dusk Rabbit | Worker | Common | 20% | growth +10% | Emberroot |
| 2 | Gravel Hound | Guardian | Common | 16% | Balanced · Grip | **Pack of Stone** (Pack) |
| 3 | Ash Crow | Raider | Common | 14% | Balanced · Ash Step | **Murder of Crows** (Wave) |
| 4 | Clover Hen | Worker | Common | 12% | yield +20% | Emberroot |
| 5 | Stoneshell Turtle | Worker | Uncommon | 11% | size +20% | Duskgrain |
| 6 | Root Mole | Worker | Uncommon | 9% | yield +25% | Thornberry |
| 7 | Bramble Mouse | Worker | Uncommon | 7% | sell +7% | Duskgrain |
| 8 | Ember Bee | Worker | Rare | 5% | mutation +50% | Emberroot |
| 9 | Moonwool Sheep | Worker | Rare | 4% | size +24% | Moonpepper |
| 10 | Lantern Fox | Worker | Epic | 2% | sell +10% | Emberroot |

### Dusk Egg (Level 8, 2,500 Coins)

| # | Pet | Type | Rarity | Odds | Power, or class and move | Favourite crop, or ultimate (kind) |
|---|---|---|---|---|---|---|
| 11 | Twilight Toad | Worker | Common | 20% | growth +10% | Duskgrain |
| 12 | Burr Hedgehog | Guardian | Common | 16% | Heavy · Brace | **Thousand Quills** (Rain) |
| 13 | Soot Weasel | Raider | Common | 14% | Fast · Twin Leap | **Cinder Dash** (Passes) |
| 14 | Shade Ferret | Raider | Uncommon | 12% | Fast · Slip | **Nine Shadows** (Copies) |
| 15 | Dusk Moth | Worker | Uncommon | 11% | mutation +42% | Duskgrain |
| 16 | Copper Goat | Guardian | Uncommon | 9% | Reach · Ram | **Copper Avalanche** (Charge) |
| 17 | Thornback Boar | Guardian | Rare | 7% | Heavy · Brace | **Briar Charge** (Charge) |
| 18 | Night Heron | Raider | Rare | 5% | Reach · Lash | **Moonspear** (Line) |
| 19 | Embercrest Rooster | Worker | Epic | 4% | growth +17% | Thornberry |
| 20 | Candle Cat | Worker | Epic | 2% | sell +10% | Thornberry |

### Thicket Egg (Level 12, 5,000 Coins)

| # | Pet | Type | Rarity | Odds | Power, or class and move | Favourite crop, or ultimate (kind) |
|---|---|---|---|---|---|---|
| 21 | Moss Snail | Worker | Common | 20% | size +17% | Thornberry |
| 22 | Twig Squirrel | Worker | Common | 16% | yield +20% | Duskgrain |
| 23 | Bark Badger | Guardian | Common | 14% | Balanced · Grip | **Timberfall** (Crash) |
| 24 | Fern Fawn | Worker | Uncommon | 12% | growth +12% | Stormgourd |
| 25 | Briar Viper | Raider | Uncommon | 11% | Reach · Lash | **Vinewhip Coil** (Pull) |
| 26 | Mushroom Hog | Worker | Uncommon | 9% | size +20% | Emberroot |
| 27 | Rootback Tortoise | Guardian | Rare | 7% | Heavy · Shelter | **Rootquake** (Quake) |
| 28 | Hollow Woodpecker | Worker | Rare | 5% | mutation +50% | Thornberry |
| 29 | Nightwatch Owl | Guardian | Epic | 4% | Fast · Screech | **Silent Dive** (Dive) |
| 30 | Wildcrown Lynx | Raider | Epic | 2% | Fast · Flare | **Thicket Flurry** (Flurry) |

### Tide Egg (Level 15, 9,000 Coins)

| # | Pet | Type | Rarity | Odds | Power, or class and move | Favourite crop, or ultimate (kind) |
|---|---|---|---|---|---|---|
| 31 | Dew Frog | Worker | Uncommon | 20% | growth +12% | Moonpepper |
| 32 | Reed Duck | Worker | Uncommon | 16% | sell +7% | Stormgourd |
| 33 | Brook Otter | Raider | Uncommon | 14% | Balanced · Twin Leap | **Rapids Rush** (Wave) |
| 34 | Shellguard Crab | Guardian | Rare | 12% | Heavy · Wall | **Tidal Pincers** (Ring) |
| 35 | Pearl Swan | Worker | Rare | 11% | size +24% | Stormgourd |
| 36 | Mist Newt | Worker | Rare | 9% | mutation +50% | Stormgourd |
| 37 | Riptide Eel | Raider | Rare | 7% | Reach · Lash | **Undertow** (Pull) |
| 38 | Lagoon Koi | Worker | Epic | 5% | yield +35% | Moonpepper |
| 39 | Harbor Seal | Guardian | Epic | 4% | Balanced · Stomp | **Breaker Roll** (Rebound) |
| 40 | Stormtide Gull | Raider | Legendary | 2% | Fast · Flare | **Skybreaker Dive** (Dive) |

### Storm Egg (Level 18, 15,000 Coins)

| # | Pet | Type | Rarity | Odds | Power, or class and move | Favourite crop, or ultimate (kind) |
|---|---|---|---|---|---|---|
| 41 | Static Lamb | Worker | Uncommon | 20% | sell +7% | Moonpepper |
| 42 | Gale Swift | Worker | Uncommon | 16% | growth +12% | Glassmelon |
| 43 | Hail Hound | Guardian | Uncommon | 14% | Fast · Snare | **Hailstone Pack** (Pack) |
| 44 | Thunder Donkey | Worker | Rare | 12% | yield +30% | Stormgourd |
| 45 | Squall Jackal | Raider | Rare | 11% | Heavy · Slip | **Whirlwind Pull** (Pull) |
| 46 | Rain Crane | Worker | Rare | 9% | size +24% | Glassmelon |
| 47 | Cloud Yak | Guardian | Rare | 7% | Heavy · Stomp | **Cloudstampede** (Rebound) |
| 48 | Stormhorn Ram | Guardian | Epic | 5% | Reach · Ram | **Thunder Charge** (Charge) |
| 49 | Voltclaw Bear | Raider | Epic | 4% | Heavy · Upheaval | **Chain Lightning Claws** (Flurry) |
| 50 | Phantom Fox | Raider | Legendary | 2% | Reach · Fade | **Spirit Hunt** (Passes) |

### Frost Egg (Level 21, 25,000 Coins)

| # | Pet | Type | Rarity | Odds | Power, or class and move | Favourite crop, or ultimate (kind) |
|---|---|---|---|---|---|---|
| 51 | Snowdrift Hare | Worker | Uncommon | 20% | mutation +42% | Moonpepper |
| 52 | Icicle Finch | Worker | Uncommon | 16% | mutation +42% | Glassmelon |
| 53 | Frostjaw Wolf | Guardian | Uncommon | 14% | Balanced · Grip | **Winter Howl** (Howl) |
| 54 | Glacier Walrus | Guardian | Rare | 12% | Reach · Wall | **Iceshelf Break** (Quake) |
| 55 | Rime Goose | Worker | Rare | 11% | sell +8% | Glassmelon |
| 56 | Sleet Marten | Raider | Rare | 9% | Fast · Fade | **Blizzard Copies** (Copies) |
| 57 | Aurora Reindeer | Worker | Rare | 7% | growth +14% | Wyrmvine |
| 58 | Hoarfrost Ox | Worker | Epic | 5% | yield +35% | Glassmelon |
| 59 | Snowveil Leopard | Raider | Epic | 4% | Balanced · Slip | **White Silence** (Dive) |
| 60 | Permafrost Mammoth | Guardian | Legendary | 2% | Reach · Ram | **Age of Ice** (Line) |

### Cinder Egg (Level 24, 40,000 Coins)

| # | Pet | Type | Rarity | Odds | Power, or class and move | Favourite crop, or ultimate (kind) |
|---|---|---|---|---|---|---|
| 61 | Coal Piglet | Worker | Uncommon | 20% | yield +25% | Wyrmvine |
| 62 | Cinder Gecko | Worker | Uncommon | 16% | size +20% | Wyrmvine |
| 63 | Flame Stoat | Raider | Uncommon | 14% | Fast · Twin Leap | **Wildfire Chase** (Swarm) |
| 64 | Slagback Armadillo | Guardian | Rare | 12% | Reach · Shelter | **Molten Roll** (Rebound) |
| 65 | Sunflare Quail | Worker | Rare | 11% | sell +8% | Wyrmvine |
| 66 | Brand Bull | Raider | Rare | 9% | Heavy · Upheaval | **Red Stampede** (Eruption) |
| 67 | Kiln Beetle | Worker | Rare | 7% | mutation +50% | Wyrmvine |
| 68 | Smoke Panther | Raider | Epic | 5% | Balanced · Fade | **Smoke and Claw** (Swarm) |
| 69 | Phoenix Pullet | Worker | Epic | 4% | growth +17% | Voidbloom |
| 70 | Furnace Lion | Guardian | Legendary | 2% | Balanced · Screech | **King's Blaze** (Howl) |

### Hollow Egg (Level 27, 65,000 Coins)

| # | Pet | Type | Rarity | Odds | Power, or class and move | Favourite crop, or ultimate (kind) |
|---|---|---|---|---|---|---|
| 71 | Cave Cricket | Worker | Uncommon | 20% | yield +25% | Voidbloom |
| 72 | Echo Bat | Raider | Uncommon | 16% | Heavy · Flare | **Echo Storm** (Howl) |
| 73 | Gloom Salamander | Worker | Uncommon | 14% | size +20% | Voidbloom |
| 74 | Bonehorn Elk | Guardian | Rare | 12% | Reach · Ram | **Antler Fall** (Rain) |
| 75 | Tomb Scarab | Worker | Rare | 11% | sell +8% | Voidbloom |
| 76 | Grave Raven | Raider | Rare | 9% | Reach · Ash Step | **Black Feather Rain** (Rain) |
| 77 | Stalagmite Lizard | Guardian | Rare | 7% | Heavy · Wall | **Spires Below** (Line) |
| 78 | Glowcap Opossum | Worker | Epic | 5% | mutation +60% | Voidbloom |
| 79 | Silkwing Mantis | Guardian | Epic | 4% | Fast · Snare | **Midnight Web** (Cage) |
| 80 | Nightmare Stallion | Raider | Legendary | 2% | Heavy · Mark | **Ride of Shadows** (Wave) |

### Crystal Egg (Level 30, 100,000 Coins)

| # | Pet | Type | Rarity | Odds | Power, or class and move | Favourite crop, or ultimate (kind) |
|---|---|---|---|---|---|---|
| 81 | Quartz Pony | Worker | Rare | 20% | growth +14% | Emberroot |
| 82 | Prism Parrot | Worker | Rare | 16% | sell +8% | Duskgrain |
| 83 | Opal Chameleon | Raider | Rare | 14% | Balanced · Fade | **Prism Beam** (Beam) |
| 84 | Geode Pangolin | Guardian | Rare | 12% | Fast · Shelter | **Geode Burst** (Ring) |
| 85 | Sapphire Peacock | Worker | Epic | 11% | size +28% | Duskgrain |
| 86 | Shardhorn Rhino | Guardian | Epic | 9% | Reach · Ram | **Shard Storm** (Eruption) |
| 87 | Silver Stag | Harvester | Epic | 7% | harvests by itself: one tile at a time, every 2 s | — |
| 88 | Glimmer Firefly | Worker | Epic | 5% | mutation +60% | Thornberry |
| 89 | Diamondback Cobra | Raider | Legendary | 4% | Reach · Lash | **Diamond Coil** (Cage) |
| 90 | Mirrorwing Falcon | Guardian | Legendary | 2% | Fast · Screech | **Hall of Mirrors** (Copies) |

### Ruin Egg (Level 33, 160,000 Coins)

| # | Pet | Type | Rarity | Odds | Power, or class and move | Favourite crop, or ultimate (kind) |
|---|---|---|---|---|---|---|
| 91 | Sandstone Camel | Worker | Rare | 20% | yield +30% | Moonpepper |
| 92 | Relic Ibis | Worker | Rare | 16% | growth +14% | Moonpepper |
| 93 | Dune Fennec | Raider | Rare | 14% | Fast · Twin Leap | **Sandstorm** (Swarm) |
| 94 | Idol Baboon | Raider | Rare | 12% | Balanced · Mark | **Temple Drums** (Quake) |
| 95 | Rune Buffalo | Worker | Epic | 11% | size +28% | Stormgourd |
| 96 | Obelisk Crocodile | Guardian | Epic | 9% | Heavy · Wall | **Jaws of the Deep** (Crash) |
| 97 | Gilded Ibex | Harvester | Epic | 7% | harvests by itself: two tiles at a time, every 3 s | — |
| 98 | Oracle Cat | Worker | Epic | 5% | mutation +60% | Moonpepper |
| 99 | Sphinx Lioness | Guardian | Legendary | 4% | Balanced · Grip | **Riddle of Light** (Beam) |
| 100 | Dune Scorpion | Raider | Legendary | 2% | Reach · Lash | **Desert Sting** (Eruption) |

### Eclipse Egg (Level 36, 250,000 Coins)

| # | Pet | Type | Rarity | Odds | Power, or class and move | Favourite crop, or ultimate (kind) |
|---|---|---|---|---|---|---|
| 101 | Umbra Goose | Worker | Rare | 20% | sell +8% | Stormgourd |
| 102 | Halfmoon Mole | Worker | Rare | 16% | yield +30% | Glassmelon |
| 103 | Sunspot Cheetah | Raider | Rare | 14% | Fast · Slip | **Solar Flurry** (Flurry) |
| 104 | Corona Hawk | Guardian | Rare | 12% | Fast · Screech | **Ring of Fire** (Ring) |
| 105 | Penumbra Deer | Worker | Epic | 11% | growth +17% | Wyrmvine |
| 106 | Darkside Gorilla | Raider | Epic | 9% | Heavy · Upheaval | **Blackout** (Eclipse) |
| 107 | Orbit Beaver | Harvester | Epic | 7% | harvests by itself: rarest ripe crop first, every 2 s | — |
| 108 | Starfall Dove | Worker | Epic | 5% | mutation +60% | Wyrmvine |
| 109 | Eclipse Wolf | Raider | Legendary | 4% | Balanced · Mark | **Total Eclipse** (Eclipse) |
| 110 | Dawnshield Elephant | Guardian | Legendary | 2% | Heavy · Shelter | **First Light** (Eclipse) |

### Moonfall Egg (Level 40, 400,000 Coins)

| # | Pet | Type | Rarity | Odds | Power, or class and move | Favourite crop, or ultimate (kind) |
|---|---|---|---|---|---|---|
| 111 | Moonbeam Cow | Worker | Rare | 20% | yield +30% | Wyrmvine |
| 112 | Moonwatch Mastiff | Guardian | Rare | 16% | Balanced · Snare | **Moonlit Pack** (Pack) |
| 113 | Comet Jackrabbit | Raider | Rare | 14% | Heavy · Twin Leap | **Moonfall Kick** (Crash) |
| 114 | Silverleaf Sloth | Worker | Rare | 12% | size +24% | Voidbloom |
| 115 | Lunar Moth | Worker | Epic | 11% | mutation +60% | Glassmelon |
| 116 | Crescent Stork | Guardian | Epic | 9% | Fast · Stomp | **Crescent Sweep** (Beam) |
| 117 | Harvest Moose | Harvester | Epic | 7% | harvests by itself: a whole row at a time, every 5 s | — |
| 118 | Nebula Alpaca | Worker | Epic | 5% | sell +10% | Voidbloom |
| 119 | Starhide Bear | Guardian | Legendary | 4% | Balanced · Stomp | **Constellation Cage** (Cage) |
| 120 | Moonshade Tiger | Raider | Legendary | 2% | Balanced · Mark | **Lunar Passes** (Passes) |

## 5. Getting and using 120 pets

- **Free fighter at Level 5:** Gravel Hound or Ash Crow, the player's choice.
- **Silver Stag** can also be bought directly at Level 30 for 50,000 Coins, or with Robux.
- **Any Guardian or Raider can be bought exactly, with Robux** (D-086). Price by rarity: `SUCCESS_PLAN.md` B9.
- **Storage grows from 100 to 300 pets**, because 120 different pets and their copies do not fit in 100.
- **Essence (new, proposed).** With 10 pets in an egg, exact copies for merging come slowly. A player can release unwanted pets for Essence, and use Essence in place of a missing copy.

| | Common | Uncommon | Rare | Epic | Legendary |
|---|---|---|---|---|---|
| Essence from releasing one | 1 | 3 | 8 | 25 | 80 |
| Essence that replaces one copy | 3 | 9 | 24 | 75 | 240 |

  Releasing always asks first and never touches locked, equipped or bought pets. Essence is never sold.
- **The pet screen needs:** search, filters (farm, fight, class, rarity), sorting, locks, "new" marks, and one button each for "Best for farming" and "Best for fighting".
- **Field Guide rewards** for different pets found: 10, 25, 40, 60, 80, 100 and 120.

## 6. How to build this many without losing quality

| When | Pets |
|---|---|
| Stage 9C | The 8 Meadow Egg Workers. Until Stage 13 the egg holds only these, with their odds scaled to 100% |
| Stage 13 | Gravel Hound and Ash Crow |
| Stage 14 | Dusk, Thicket and Tide Eggs. **40 pets in total** |
| Stage 16 | Harvester behaviour, tested with Silver Stag |
| Stage 22 | Storm to Moonfall Eggs. **All 120** |
| Art phase | Final models, animations and effects for all 120 |

- **12 shared body types:** dog and wolf, cat, bear, hoofed, small furry, rabbit, bird, long bird, shell, lizard and snake, insect, water animal. Pets sharing a body share walking and running. Pet moves and ultimates stay their own.
- Build one egg, test it, then copy the method. Never build all 120 at once.
- During the functional stages each pet is a simple shape with its name, power and correct timing.
- **Check the cost first.** 30,000 ForgeGUI credits across 120 pets is 250 each, with nothing left for crops, map, sound or screens. Make one finished pet at the start of the art phase, measure the real cost, and show the user a budget before making the rest.
- Keep phones fast: at most 5 pets per player are out, so about 80 on a full server. Load models only when needed.

**Honest risk:** this is the largest single block of work in the game. If it delays the launch, tell the user early and offer a choice. Do not quietly lower quality or use recolours.
