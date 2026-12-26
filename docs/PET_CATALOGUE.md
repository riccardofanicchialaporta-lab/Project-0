# Nightgarden — Pet Catalogue

**Status:** official launch list (D-087, changed by D-089: 45 Workers, 15 Harvesters, Mythic as the best rarity).
**Total: 120 pets.** 45 Workers, 30 Guardians and 30 Raiders from 12 eggs, and 15 Harvesters bought directly. By rarity: 9 Common, 20 Uncommon, 38 Rare, 28 Epic, 13 Legendary, 12 Mythic.
**Names and numbers are Claude's proposals.** The user can change any of them. Five pets are built: Dusk Rabbit, Stoneshell Turtle, Root Mole, Ember Bee and Lantern Fox.

Rules:
- **Every pet is its own animal with its own look.** Recolours never count toward the 120.
- A builder does not invent pets. To change one, edit `tools/pet_catalogue/pets.py`, run `generate.py` beside it, and this file is rebuilt and checked for duplicates.
- Pets are data: a new one is a new row plus a model and animations, never new game code.
- Tone: a real animal you recognise, with one cool fantasy twist (D-064). No cute pastel, no horror.
- How fighting works: `COMBAT_DESIGN.md`. Merging and selling: `SUCCESS_PLAN.md` B2 and B9.

---

## 1. The 12 eggs

| Egg | Opens at Level | Price in Coins | Pets | Rarities inside | Odds in percent, in listed order |
|---|---|---|---|---|---|
| Meadow Egg | 1 | 300 | 10 | 4 Common, 3 Uncommon, 2 Rare, 1 Epic | 20 / 16 / 14 / 12 / 11 / 9 / 7 / 5 / 4 / 2 |
| Dusk Egg | 8 | 3,750 | 9 | 3 Common, 3 Uncommon, 2 Rare, 1 Epic | 22 / 18 / 15 / 13 / 11 / 9 / 6 / 4 / 2 |
| Thicket Egg | 12 | 7,500 | 9 | 2 Common, 3 Uncommon, 3 Rare, 1 Epic | 22 / 18 / 15 / 13 / 11 / 9 / 6 / 4 / 2 |
| Tide Egg | 15 | 13,500 | 9 | 3 Uncommon, 3 Rare, 2 Epic, 1 Legendary | 22 / 18 / 15 / 13 / 11 / 9 / 6 / 4 / 2 |
| Storm Egg | 18 | 22,500 | 9 | 2 Uncommon, 3 Rare, 2 Epic, 1 Legendary, 1 Mythic | 22 / 18 / 15 / 13 / 11 / 9 / 7 / 4 / 1 |
| Frost Egg | 21 | 37,500 | 9 | 2 Uncommon, 3 Rare, 2 Epic, 1 Legendary, 1 Mythic | 22 / 18 / 15 / 13 / 11 / 9 / 7 / 4 / 1 |
| Cinder Egg | 24 | 60,000 | 9 | 2 Uncommon, 3 Rare, 2 Epic, 1 Legendary, 1 Mythic | 22 / 18 / 15 / 13 / 11 / 9 / 7 / 4 / 1 |
| Hollow Egg | 27 | 97,500 | 9 | 2 Uncommon, 3 Rare, 2 Epic, 1 Legendary, 1 Mythic | 22 / 18 / 15 / 13 / 11 / 9 / 7 / 4 / 1 |
| Crystal Egg | 30 | 150,000 | 8 | 3 Rare, 3 Epic, 1 Legendary, 1 Mythic | 24 / 20 / 17 / 14 / 11 / 8 / 5 / 1 |
| Ruin Egg | 33 | 240,000 | 8 | 3 Rare, 3 Epic, 1 Legendary, 1 Mythic | 24 / 20 / 17 / 14 / 11 / 8 / 5 / 1 |
| Eclipse Egg | 36 | 375,000 | 8 | 3 Rare, 3 Epic, 1 Legendary, 1 Mythic | 24 / 20 / 17 / 14 / 11 / 8 / 5 / 1 |
| Moonfall Egg | 40 | 600,000 | 8 | 3 Rare, 2 Epic, 1 Legendary, 2 Mythic | 25 / 21 / 18 / 14 / 11 / 9 / 1 / 1 |

Odds are always shown before buying, with a picture of each pet. Eggs cost Coins only. The last pet in each list is the hardest to get.

## 2. Workers: one power, one favourite crop

**A Worker boosts farming on every crop. On its favourite crop the boost is 1.5 times as strong.** So any Worker is useful, and the best farm picks Workers that love the crop it grows now. Swapping is free (D-073).

- All 40 pairs of crop and power exist, so no crop is left out.
- The egg board, the pet card and the seed shop all show the crop's picture next to the pet.
- When a Worker helps its favourite crop, a small heart shows over that plant, so the player sees the extra boost.
- Stacking stays as built: same power on the same crop counts 100%, then 50%, then 25%. The limits below are the most one crop can get from all pets together.

| Power, on every crop | Common | Uncommon | Rare | Epic | Legendary | Mythic | Limit |
|---|---|---|---|---|---|---|---|
| **growth**: crops grow faster | +10% | +12% | +14% | +17% | +20% | +24% | 45% |
| **size**: big sizes are more likely | +17% | +20% | +24% | +28% | +33% | +40% | 75% |
| **yield**: chance of one extra crop | +20% | +25% | +30% | +35% | +40% | +48% | 75% |
| **mutation**: mutations are more likely | +35% | +42% | +50% | +60% | +70% | +85% | 150% |
| **sell**: crops sell for more | +6% | +7% | +8% | +10% | +12% | +15% | 30% |

**Legendary and Mythic Workers also do something special** with their favourite crop:

| Pet | Rarity | Special |
|---|---|---|
| Lagoon Koi | Legendary | Any extra crop it finds is always Large or bigger (on every crop) |
| Aurora Reindeer | Legendary | In Glow Time, northern lights ripen one Glassmelon at once, at most every 15 minutes |
| Ashborn Phoenix | Mythic | Every 10 minutes it burns up and is reborn, and one Wyrmvine is ripe at once |
| Glowcap Opossum | Legendary | If a Voidbloom did not mutate, it gets one second try when it ripens |
| Prism Unicorn | Mythic | Mutated Voidbloom shines in seven colours and gets the sale bonus twice |
| Moonmother Moth | Mythic | Each Glow Time she lands on one Voidbloom, and it is sure to mutate |

Built in `Pets/WorkerSpecials` (numbers in `Config.WorkerSpecials`). They work only while the owner is online. When a power was last used is saved, so swapping pets or rejoining never makes it ready sooner.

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

**Ultimates.** There are 20 kinds, each used by exactly three pets. **All 60 have their own name, look, sound and animation.** The kind only decides how it works and how to avoid it, so players can learn 20 answers instead of 60. Legendary and Mythic pets add a surprise, listed below.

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

**Legendary and Mythic surprises.** Every surprise keeps the fair rules: the same total damage, a clear warning, at most 2.5 s, and a way to avoid it (`COMBAT_DESIGN.md` 5.3).

| Pet | Type | Rarity | Ultimate | Surprise |
|---|---|---|---|---|
| Phantom Fox | Raider | Mythic | **Spirit Hunt** (Passes) | A violet moon rises in the day sky and the fox becomes three spirits. One glows before each pass, and only that one can hit you |
| Permafrost Mammoth | Guardian | Mythic | **Age of Ice** (Line) | The whole arena freezes over. The line rises as a wall of ice that stays 3 s, and both players can hide behind it |
| Nightmare Stallion | Raider | Mythic | **Ride of Shadows** (Wave) | A giant horse gallops across the sky, and the wave it leaves comes back once. Block twice |
| Sphinx Lioness | Guardian | Mythic | **Riddle of Light** (Beam) | She waits with closed eyes. Hit her then and the beam answers at once. Wait, and it is slow and easy to escape |
| Eclipse Wolf | Raider | Mythic | **Total Eclipse** (Eclipse) | A sky-sized wolf swallows the sun. Two lights stay on, and the one that flickers is false |
| Starhide Bear | Guardian | Mythic | **Constellation Cage** (Cage) | Stars join into a giant bear in the sky, then fall in the order they lit up |
| Stormhorn Ram | Guardian | Legendary | **Thunder Charge** (Charge) | Where the charge ends, lightning strikes once more. Keep away from the end of its path |
| Furnace Lion | Guardian | Legendary | **King's Blaze** (Howl) | The roar comes twice: first in front, then behind. Run to its side |
| Diamondback Cobra | Raider | Legendary | **Diamond Coil** (Cage) | The gap in the ring moves once, and a sparkle shows where it goes |
| Dune Scorpion | Raider | Legendary | **Desert Sting** (Eruption) | It digs under and the cracks open twice. The second time, the safe places swap |
| Dawnshield Elephant | Guardian | Legendary | **First Light** (Eclipse) | The safe light moves once, like a sunrise crossing the floor |
| Moonshade Tiger | Raider | Legendary | **Lunar Passes** (Passes) | The last pass comes from above instead. Watch for its shadow |

## 4. Harvesters: the big goal

Harvesters pull ripe crops for you. They are **never in an egg**. You buy the exact one you want, with Robux, or with a lot of Coins late in the game.

| Rarity | Opens at Level | Price in Coins | Price in Robux |
|---|---|---|---|
| Rare | 30 | 375,000 | 399 |
| Epic | 35 | 1,500,000 | 699 |
| Legendary | 42 | 6,000,000 | 1,199 |
| Mythic | 50 | 22,500,000 | 1,999 |

| # | Harvester | Rarity | How it picks | Special |
|---|---|---|---|---|
| 106 | Silver Stag | Rare | one plant every 4 s | Nearest ripe crop first |
| 107 | Orbit Beaver | Rare | one plant every 4 s | Most valuable ripe crop first |
| 108 | Gilded Ibex | Rare | two plants every 8 s | Hops on the spot and picks both sides at once |
| 109 | Harvest Moose | Rare | three plants every 12 s | Ploughs out three neighbours at once |
| 110 | Lantern Raccoon | Epic | one plant every 2 s | Replants the same crop if you have the seed |
| 111 | Sickle Crane | Epic | three plants every 10 s | Cuts three neighbours in one sweep |
| 112 | Hoarder Hamster | Epic | one plant every 2 s | 10% chance to bring the seed back |
| 113 | Twilight Lemur | Epic | one plant every 2 s | Twice as fast in Glow Time |
| 114 | Goldenfield Retriever | Legendary | one plant every second | Fetches mutated and Giant crops first, and replants |
| 115 | Sunsack Pelican | Legendary | one plant every second | Flies your normal crops to market for you, for 90% of their price |
| 116 | Scythewing Eagle | Legendary | four plants every 4 s | Dives on Giant and Colossal crops and lands them at your gate, ready to carry |
| 117 | Thousandhand Octopus | Legendary | eight plants every 8 s | Eight arms pick and replant together |
| 118 | Midas Ox | Mythic | the whole farm at once | Each crop it picks has a 3% chance to turn Golden |
| 119 | Worldroot Elk | Mythic | the whole farm at once | Replants everything, with a 15% chance to bring each seed back |
| 120 | Cometmane Horse | Mythic | the whole farm at once | Replants in a trail of stars, and those crops grow 10% faster |

- A farm holds 24 plants at first and 120 with all ten fields (D-153; the prices here are 1.5 times the old ones for it). The Coin prices were set for the old farm of 18 plants: about 45 minutes, 2 hours, 7 hours and 28 hours of perfect farming with the best crop of that level, before pets and bonuses. With 120 plants it goes faster. Real players need longer. Check this in testing.
- The Level is needed for Robux too, so nobody skips learning the game.
- One of each per player, and only one Harvester works at a time. It uses a normal pet slot. It works only while the owner is online, on the Crop Farm only.
- It stops when the bag is full, and never touches locked crops.
- **Hand pulling stays worth it:** Harvesters never get a Perfect Pull, and Giant and Colossal crops still have to be carried to market by the player.
- Copies cannot be bought, so Harvesters are levelled with Essence.

## 5. The 105 egg pets

### Meadow Egg (Level 1, 300 Coins)

| # | Pet | Type | Rarity | Odds | Power, or class and move | Its only crop, or ultimate (kind) |
|---|---|---|---|---|---|---|
| 1 | Dusk Rabbit | Worker | Common | 20% | growth +10% | Emberroot |
| 2 | Gravel Hound | Guardian | Common | 16% | Balanced · Grip | **Pack of Stone** (Pack) |
| 3 | Ash Crow | Raider | Common | 14% | Balanced · Ash Step | **Murder of Crows** (Wave) |
| 4 | Clover Hen | Worker | Common | 12% | yield +20% | Emberroot |
| 5 | Stoneshell Turtle | Worker | Uncommon | 11% | size +20% | Emberroot |
| 6 | Root Mole | Worker | Uncommon | 9% | yield +25% | Duskgrain |
| 7 | Bramble Mouse | Worker | Uncommon | 7% | sell +7% | Duskgrain |
| 8 | Ember Bee | Worker | Rare | 5% | mutation +50% | Emberroot |
| 9 | Moonwool Sheep | Worker | Rare | 4% | size +24% | Duskgrain |
| 10 | Lantern Fox | Worker | Epic | 2% | sell +10% | Emberroot |

### Dusk Egg (Level 8, 3,750 Coins)

| # | Pet | Type | Rarity | Odds | Power, or class and move | Its only crop, or ultimate (kind) |
|---|---|---|---|---|---|---|
| 11 | Twilight Toad | Worker | Common | 22% | growth +10% | Duskgrain |
| 12 | Burr Hedgehog | Guardian | Common | 18% | Heavy · Brace | **Thousand Quills** (Rain) |
| 13 | Soot Weasel | Raider | Common | 15% | Fast · Twin Leap | **Cinder Dash** (Passes) |
| 14 | Candle Cat | Worker | Uncommon | 13% | sell +7% | Thornberry |
| 15 | Shade Ferret | Raider | Uncommon | 11% | Fast · Slip | **Nine Shadows** (Copies) |
| 16 | Copper Goat | Guardian | Uncommon | 9% | Reach · Ram | **Copper Avalanche** (Charge) |
| 17 | Thornback Boar | Guardian | Rare | 6% | Heavy · Brace | **Briar Charge** (Charge) |
| 18 | Night Heron | Raider | Rare | 4% | Reach · Lash | **Moonspear** (Line) |
| 19 | Embercrest Rooster | Worker | Epic | 2% | growth +17% | Thornberry |

### Thicket Egg (Level 12, 7,500 Coins)

| # | Pet | Type | Rarity | Odds | Power, or class and move | Its only crop, or ultimate (kind) |
|---|---|---|---|---|---|---|
| 20 | Twig Squirrel | Worker | Common | 22% | yield +20% | Thornberry |
| 21 | Bark Badger | Guardian | Common | 18% | Balanced · Grip | **Timberfall** (Crash) |
| 22 | Fern Fawn | Worker | Uncommon | 15% | mutation +42% | Duskgrain |
| 23 | Briar Viper | Raider | Uncommon | 13% | Reach · Lash | **Vinewhip Coil** (Pull) |
| 24 | Mushroom Hog | Worker | Uncommon | 11% | size +20% | Thornberry |
| 25 | Rootback Tortoise | Guardian | Rare | 9% | Heavy · Shelter | **Rootquake** (Quake) |
| 26 | Hollow Woodpecker | Worker | Rare | 6% | mutation +50% | Thornberry |
| 27 | Nightwatch Owl | Guardian | Rare | 4% | Fast · Screech | **Silent Dive** (Dive) |
| 28 | Wildcrown Lynx | Raider | Epic | 2% | Fast · Flare | **Thicket Flurry** (Flurry) |

### Tide Egg (Level 15, 13,500 Coins)

| # | Pet | Type | Rarity | Odds | Power, or class and move | Its only crop, or ultimate (kind) |
|---|---|---|---|---|---|---|
| 29 | Dew Frog | Worker | Uncommon | 22% | growth +12% | Stormgourd |
| 30 | Brook Otter | Raider | Uncommon | 18% | Balanced · Twin Leap | **Rapids Rush** (Wave) |
| 31 | Pearl Swan | Worker | Uncommon | 15% | size +20% | Stormgourd |
| 32 | Shellguard Crab | Guardian | Rare | 13% | Heavy · Wall | **Tidal Pincers** (Ring) |
| 33 | Mist Newt | Worker | Rare | 11% | mutation +50% | Stormgourd |
| 34 | Riptide Eel | Raider | Rare | 9% | Reach · Lash | **Undertow** (Pull) |
| 35 | Harbor Seal | Guardian | Epic | 6% | Balanced · Stomp | **Breaker Roll** (Rebound) |
| 36 | Stormtide Gull | Raider | Epic | 4% | Fast · Flare | **Skybreaker Dive** (Dive) |
| 37 | Lagoon Koi | Worker | Legendary | 2% | yield +40% | Moonpepper |

### Storm Egg (Level 18, 22,500 Coins)

| # | Pet | Type | Rarity | Odds | Power, or class and move | Its only crop, or ultimate (kind) |
|---|---|---|---|---|---|---|
| 38 | Static Lamb | Worker | Uncommon | 22% | sell +7% | Stormgourd |
| 39 | Hail Hound | Guardian | Uncommon | 18% | Fast · Snare | **Hailstone Pack** (Pack) |
| 40 | Thunder Donkey | Worker | Rare | 15% | yield +30% | Stormgourd |
| 41 | Squall Jackal | Raider | Rare | 13% | Heavy · Slip | **Whirlwind Pull** (Pull) |
| 42 | Cloud Yak | Guardian | Rare | 11% | Heavy · Stomp | **Cloudstampede** (Rebound) |
| 43 | Rain Crane | Worker | Epic | 9% | growth +17% | Moonpepper |
| 44 | Voltclaw Bear | Raider | Epic | 7% | Heavy · Upheaval | **Chain Lightning Claws** (Flurry) |
| 45 | Stormhorn Ram | Guardian | Legendary | 4% | Reach · Ram | **Thunder Charge** (Charge) |
| 46 | Phantom Fox | Raider | Mythic | 1% | Reach · Fade | **Spirit Hunt** (Passes) |

### Frost Egg (Level 21, 37,500 Coins)

| # | Pet | Type | Rarity | Odds | Power, or class and move | Its only crop, or ultimate (kind) |
|---|---|---|---|---|---|---|
| 47 | Snowdrift Hare | Worker | Uncommon | 22% | size +20% | Moonpepper |
| 48 | Frostjaw Wolf | Guardian | Uncommon | 18% | Balanced · Grip | **Winter Howl** (Howl) |
| 49 | Rime Goose | Worker | Rare | 15% | sell +8% | Moonpepper |
| 50 | Glacier Walrus | Guardian | Rare | 13% | Reach · Wall | **Iceshelf Break** (Quake) |
| 51 | Sleet Marten | Raider | Rare | 11% | Fast · Fade | **Blizzard Copies** (Copies) |
| 52 | Hoarfrost Ox | Worker | Epic | 9% | yield +35% | Glassmelon |
| 53 | Snowveil Leopard | Raider | Epic | 7% | Balanced · Slip | **White Silence** (Dive) |
| 54 | Aurora Reindeer | Worker | Legendary | 4% | growth +20% | Glassmelon |
| 55 | Permafrost Mammoth | Guardian | Mythic | 1% | Reach · Ram | **Age of Ice** (Line) |

### Cinder Egg (Level 24, 60,000 Coins)

| # | Pet | Type | Rarity | Odds | Power, or class and move | Its only crop, or ultimate (kind) |
|---|---|---|---|---|---|---|
| 56 | Coal Piglet | Worker | Uncommon | 22% | mutation +42% | Moonpepper |
| 57 | Flame Stoat | Raider | Uncommon | 18% | Fast · Twin Leap | **Wildfire Chase** (Swarm) |
| 58 | Sunflare Quail | Worker | Rare | 15% | sell +8% | Glassmelon |
| 59 | Slagback Armadillo | Guardian | Rare | 13% | Reach · Shelter | **Molten Roll** (Rebound) |
| 60 | Brand Bull | Raider | Rare | 11% | Heavy · Upheaval | **Red Stampede** (Eruption) |
| 61 | Kiln Beetle | Worker | Epic | 9% | mutation +60% | Glassmelon |
| 62 | Smoke Panther | Raider | Epic | 7% | Balanced · Fade | **Smoke and Claw** (Swarm) |
| 63 | Furnace Lion | Guardian | Legendary | 4% | Balanced · Screech | **King's Blaze** (Howl) |
| 64 | Ashborn Phoenix | Worker | Mythic | 1% | growth +24% | Wyrmvine |

### Hollow Egg (Level 27, 97,500 Coins)

| # | Pet | Type | Rarity | Odds | Power, or class and move | Its only crop, or ultimate (kind) |
|---|---|---|---|---|---|---|
| 65 | Echo Bat | Raider | Uncommon | 22% | Heavy · Flare | **Echo Storm** (Howl) |
| 66 | Gloom Salamander | Worker | Uncommon | 18% | size +20% | Glassmelon |
| 67 | Bonehorn Elk | Guardian | Rare | 15% | Reach · Ram | **Antler Fall** (Rain) |
| 68 | Tomb Scarab | Worker | Rare | 13% | sell +8% | Wyrmvine |
| 69 | Grave Raven | Raider | Rare | 11% | Reach · Ash Step | **Black Feather Rain** (Rain) |
| 70 | Stalagmite Lizard | Guardian | Epic | 9% | Heavy · Wall | **Spires Below** (Line) |
| 71 | Silkwing Mantis | Guardian | Epic | 7% | Fast · Snare | **Midnight Web** (Cage) |
| 72 | Glowcap Opossum | Worker | Legendary | 4% | mutation +70% | Voidbloom |
| 73 | Nightmare Stallion | Raider | Mythic | 1% | Heavy · Mark | **Ride of Shadows** (Wave) |

### Crystal Egg (Level 30, 150,000 Coins)

| # | Pet | Type | Rarity | Odds | Power, or class and move | Its only crop, or ultimate (kind) |
|---|---|---|---|---|---|---|
| 74 | Opal Chameleon | Raider | Rare | 24% | Balanced · Fade | **Prism Beam** (Beam) |
| 75 | Geode Pangolin | Guardian | Rare | 20% | Fast · Shelter | **Geode Burst** (Ring) |
| 76 | Sapphire Peacock | Worker | Rare | 17% | size +24% | Wyrmvine |
| 77 | Shardhorn Rhino | Guardian | Epic | 14% | Reach · Ram | **Shard Storm** (Eruption) |
| 78 | Glimmer Firefly | Worker | Epic | 11% | mutation +60% | Wyrmvine |
| 79 | Mirrorwing Falcon | Guardian | Epic | 8% | Fast · Screech | **Hall of Mirrors** (Copies) |
| 80 | Diamondback Cobra | Raider | Legendary | 5% | Reach · Lash | **Diamond Coil** (Cage) |
| 81 | Prism Unicorn | Worker | Mythic | 1% | sell +15% | Voidbloom |

### Ruin Egg (Level 33, 240,000 Coins)

| # | Pet | Type | Rarity | Odds | Power, or class and move | Its only crop, or ultimate (kind) |
|---|---|---|---|---|---|---|
| 82 | Relic Ibis | Worker | Rare | 24% | growth +14% | Wyrmvine |
| 83 | Dune Fennec | Raider | Rare | 20% | Fast · Twin Leap | **Sandstorm** (Swarm) |
| 84 | Idol Baboon | Raider | Rare | 17% | Balanced · Mark | **Temple Drums** (Quake) |
| 85 | Rune Buffalo | Worker | Epic | 14% | yield +35% | Wyrmvine |
| 86 | Obelisk Crocodile | Guardian | Epic | 11% | Heavy · Wall | **Jaws of the Deep** (Crash) |
| 87 | Oracle Cat | Worker | Epic | 8% | sell +10% | Voidbloom |
| 88 | Dune Scorpion | Raider | Legendary | 5% | Reach · Lash | **Desert Sting** (Eruption) |
| 89 | Sphinx Lioness | Guardian | Mythic | 1% | Balanced · Grip | **Riddle of Light** (Beam) |

### Eclipse Egg (Level 36, 375,000 Coins)

| # | Pet | Type | Rarity | Odds | Power, or class and move | Its only crop, or ultimate (kind) |
|---|---|---|---|---|---|---|
| 90 | Umbra Goose | Worker | Rare | 24% | yield +30% | Voidbloom |
| 91 | Sunspot Cheetah | Raider | Rare | 20% | Fast · Slip | **Solar Flurry** (Flurry) |
| 92 | Corona Hawk | Guardian | Rare | 17% | Fast · Screech | **Ring of Fire** (Ring) |
| 93 | Penumbra Deer | Worker | Epic | 14% | growth +17% | Voidbloom |
| 94 | Darkside Gorilla | Raider | Epic | 11% | Heavy · Upheaval | **Blackout** (Eclipse) |
| 95 | Starfall Dove | Worker | Epic | 8% | size +28% | Voidbloom |
| 96 | Dawnshield Elephant | Guardian | Legendary | 5% | Heavy · Shelter | **First Light** (Eclipse) |
| 97 | Eclipse Wolf | Raider | Mythic | 1% | Balanced · Mark | **Total Eclipse** (Eclipse) |

### Moonfall Egg (Level 40, 600,000 Coins)

| # | Pet | Type | Rarity | Odds | Power, or class and move | Its only crop, or ultimate (kind) |
|---|---|---|---|---|---|---|
| 98 | Moonwatch Mastiff | Guardian | Rare | 25% | Balanced · Snare | **Moonlit Pack** (Pack) |
| 99 | Comet Jackrabbit | Raider | Rare | 21% | Heavy · Twin Leap | **Moonfall Kick** (Crash) |
| 100 | Crescent Stork | Guardian | Rare | 18% | Fast · Stomp | **Crescent Sweep** (Beam) |
| 101 | Moonbeam Cow | Worker | Epic | 14% | growth +17% | Wyrmvine |
| 102 | Nebula Alpaca | Worker | Epic | 11% | sell +10% | Wyrmvine |
| 103 | Moonshade Tiger | Raider | Legendary | 9% | Balanced · Mark | **Lunar Passes** (Passes) |
| 104 | Starhide Bear | Guardian | Mythic | 1% | Balanced · Stomp | **Constellation Cage** (Cage) |
| 105 | Moonmother Moth | Worker | Mythic | 1% | mutation +85% | Voidbloom |

## 6. Getting and using 120 pets

- **Free fighter at Level 5:** Gravel Hound or Ash Crow, the player's choice.
- **Any Guardian or Raider can be bought exactly, with Robux** (D-086). Price by rarity: `SUCCESS_PLAN.md` B9.
- **Storage grows from 100 to 300 pets**, because 120 different pets and their copies do not fit in 100.
- **Essence (new, proposed).** With 8 to 10 pets in an egg, exact copies for merging come slowly. A player can release unwanted pets for Essence, and use Essence in place of a missing copy.

| | Common | Uncommon | Rare | Epic | Legendary | Mythic |
|---|---|---|---|---|---|---|
| Essence from releasing one | 1 | 3 | 8 | 25 | 80 | 250 |
| Essence that replaces one copy | 3 | 9 | 24 | 75 | 240 | 750 |

  Releasing always asks first and never touches locked, equipped or bought pets. Essence is never sold.
- **The pet screen needs:** search, filters (farm, fight, class, rarity), sorting, locks, "new" marks, and one button each for "Best for farming" and "Best for fighting".
- **Field Guide rewards** for different pets found: 10, 25, 40, 60, 80, 100 and 120.

## 7. Look, and where the ideas come from

| Rarity | What every pet of that rarity must have |
|---|---|
| Common, Uncommon | A real animal with one clear fantasy feature |
| Rare | A glowing part and its own idle animation |
| Epic | Moving material, such as flowing smoke, water or crystal, and a trail |
| Legendary | About 1.5 times bigger, its own hatch scene, and footprints or light on the ground |
| **Mythic** | Twice as big and easy to spot from far away. The sky changes for a moment when it hatches or uses its special. Its own music, and a message to the whole server |

Harvesters have no egg, so theirs is an arrival scene after buying. Big pets shrink while standing among crops, so they never hide anything.

**Inspiration (looked up 2026-12-16).** The names are our own. We take the idea that works, never another game's names, art or moves. Copying could get the game taken down, and Roblox shows look-alike games to fewer people.

| Game | What players love there | How it lives in Nightgarden |
|---|---|---|
| Steal An Egg | Names made of an animal and a strong place or sky word; glowing sky, ice and deep-sea looks; very rare top pets | Every egg is a place with its own look, from Meadow to Moonfall. Names follow the same simple pattern |
| Grow a Garden | Its most wanted pets each do **one surprising thing** you can explain in a sentence | Every Legendary and Mythic has one special you can see happen |
| Throw An Egg Into Space, Snipe For Animals | Getting a rare animal is a big moment | Mythic hatch scene and server message |
| Pet Simulator 99 | Huge pets that everyone notices | Legendary and Mythic pets are much bigger |
| The Strongest Battlegrounds | Ultimates that fill the screen, and one that punishes whoever attacks at the wrong time | Mythic ultimates change the sky and arena. Sphinx Lioness answers back if you hit her too early |
| Chess Battlegrounds | Every fighter has a clear theme in its moves | Each ultimate comes from what the animal really does: a ram charges, a scorpion digs |

Little written information was found about the rare animals in Throw An Egg Into Space and Snipe For Animals, so those two gave only the general idea. Sources: `MARKET_RESEARCH.md`.

## 8. How to build this many without losing quality

| When | Pets |
|---|---|
| Stage 9C | The 8 Meadow Egg Workers. Until Stage 13 the egg holds only these, with their odds scaled to 100% |
| Stage 13 | Gravel Hound and Ash Crow |
| Stage 14 | Dusk, Thicket and Tide Eggs. **37 pets in total** |
| Stage 16 | All 15 Harvesters and their shop. **52 pets in total** |
| Stage 22 | Storm to Moonfall Eggs. **All 120** |
| Art phase | Final models, animations and effects for all 120 |

- **12 shared body types:** dog and wolf, cat, bear, hoofed, small furry, rabbit, bird, long bird, shell, lizard and snake, insect, water animal. Pets sharing a body share walking and running. Pet moves and ultimates stay their own.
- Build one egg, test it, then copy the method. Never build all 120 at once.
- Spend the most time on the 13 Legendary and 12 Mythic pets. They are what players chase, show to friends and buy.
- During the functional stages each pet is a simple shape with its name, power and correct timing.
- **Check the cost first.** 30,000 ForgeGUI credits across 120 pets is 250 each, with nothing left for crops, map, sound or screens. Make one finished pet at the start of the art phase, measure the real cost, and show the user a budget before making the rest.
- Keep phones fast: at most 5 pets per player are out, so about 80 on a full server. Load models only when needed.

**Honest risk:** this is the largest single block of work in the game. If it delays the launch, tell the user early and offer a choice. Do not quietly lower quality or use recolours.
