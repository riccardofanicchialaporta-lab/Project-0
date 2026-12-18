from pathlib import Path
from pets import *
# Strength on every crop, by rarity, then the limit. On the favourite crop it is 1.5 times as strong.
# A Mythic at Level 15 (+56%) stays under each limit on normal crops and reaches it on its favourite.
EFF=dict(growth=("Crops grow faster",[10,12,14,17,20,24],45),size=("Big sizes are more likely",[17,20,24,28,33,40],75),**{"yield":("Chance of one extra crop",[20,25,30,35,40,48],75)},mutation=("Mutations are more likely",[35,42,50,60,70,85],150),sell=("Crops sell for more",[6,7,8,10,12,15],30))
for _,v,cap in EFF.values(): assert v==sorted(v) and v[-1]*1.56<=cap<=v[-1]*1.56*1.5
RI=["Common","Uncommon","Rare","Epic","Legendary","Mythic"]
MV=[("Guardian","Grip","Bites and holds the enemy for 1 s"),("Guardian","Brace","The next hit you take is thrown back"),("Guardian","Screech","Stops an attack the enemy is starting"),("Guardian","Ram","A far push that cannot be blocked"),("Guardian","Wall","Raises a small wall in front of you for 3 s"),("Guardian","Snare","Leaves a trap on the ground that holds for 1 s"),("Guardian","Stomp","A shockwave slows the enemy for 2 s"),("Guardian","Shelter","Blocks the next two hits from any side, for up to 3 s"),
("Raider","Ash Step","You jump back and leave a cloud"),("Raider","Slip","You dash behind the enemy"),("Raider","Fade","You are hard to see for 1.5 s, but can still be hit"),("Raider","Flare","Your next hit cannot be blocked. Bright glow as a warning"),("Raider","Twin Leap","Refills your dodge and speeds you up for 2 s"),("Raider","Upheaval","The ground cracks under the enemy after 0.6 s and trips them"),("Raider","Lash","Pulls the enemy closer"),("Raider","Mark","Your next fourth hit does +5")]
PT=[("Pack","Three run in side by side","Jump, or stand between two"),("Charge","Runs straight through","Dodge sideways. It cannot turn"),("Dive","Vanishes, then strikes from above","Watch the shadow and dodge"),("Line","The ground bursts in a long line","Step sideways"),("Ring","A ring spreads along the ground","Jump over it"),("Wave","A wide wall sweeps forward","Block it"),("Copies","Many rush in, only one is real","The real one leaves footprints"),("Flurry","Five fast slashes, then a big one","Block the first and it ends"),("Passes","Passes through three times","Guard in rhythm"),("Swarm","Many small ones hunt for 2 s","Dodge at the last moment"),("Cage","Lights circle you and burst in turn","Escape through the gap"),("Crash","Leaps and lands in a marked circle","Leave the circle"),("Rain","Things fall on marked spots","Keep moving"),("Beam","A long beam turns slowly","Slide under it or run behind"),("Pull","A whirl drags you in, then bursts","Dodge out before the burst"),("Rebound","Bounces off the walls","Stay in the middle and step aside"),("Quake","The ground shakes three times","Jump on each beat"),("Howl","A cone of sound in front","Get to the side or behind"),("Eruption","Glowing cracks, then fire","Stand between the cracks"),("Eclipse","The arena goes dark except one spot","Reach the light")]
assert {m[1] for m in MV}=={r['x'][1] for r in F} and {p[0] for p in PT}=={r['x'][3] for r in F}
for r in F: assert (r['t'],r['x'][1]) in {(m[0],m[1]) for m in MV},r
c=Counter(r['t'] for r in rows); rc=Counter(r['r'] for r in rows)
o=[]
a=o.append
a(f"""# Nightgarden — Pet Catalogue

**Status:** official launch list (D-087, changed by D-089: 45 Workers, 15 Harvesters, Mythic as the best rarity).
**Total: {len(rows)} pets.** {c['Worker']} Workers, {c['Guardian']} Guardians and {c['Raider']} Raiders from 12 eggs, and {c['Harvester']} Harvesters bought directly. By rarity: {', '.join(f'{rc[k]} {k}' for k in RI)}.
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
|---|---|---|---|---|---|""")
for e in EGGS:
    k=Counter(e[3]); a(f"| {e[0]} | {e[1]} | {e[2]:,} | {len(e[3])} | "+", ".join(f"{k[x]} {RN[x]}" for x in "CURELM" if k[x])+" | "+" / ".join(map(str,ODDS[e[3]]))+" |")
a("""
Odds are always shown before buying, with a picture of each pet. Eggs cost Coins only. The last pet in each list is the hardest to get.

## 2. Workers: one power, one favourite crop

**A Worker boosts farming on every crop. On its favourite crop the boost is 1.5 times as strong.** So any Worker is useful, and the best farm picks Workers that love the crop it grows now. Swapping is free (D-073).

- All 40 pairs of crop and power exist, so no crop is left out.
- The egg board, the pet card and the seed shop all show the crop's picture next to the pet.
- When a Worker helps its favourite crop, a small heart shows over that tile, so the player sees the extra boost.
- Stacking stays as built: same power on the same crop counts 100%, then 50%, then 25%. The limits below are the most one crop can get from all pets together.

| Power, on every crop | """+" | ".join(RI)+""" | Limit |
|---|---|---|---|---|---|---|---|""")
for k,(d,v,cap) in EFF.items(): a(f"| **{k}**: {d.lower()} | "+" | ".join(f"+{x}%" for x in v)+f" | {cap}% |")
a("""
**Legendary and Mythic Workers also do something special** with their favourite crop:

| Pet | Rarity | Special |
|---|---|---|""")
for x in WK:
    if len(x['x'])==3: a(f"| {x['n']} | {x['r']} | {x['x'][2]} |")
a("""
## 3. Fighting pets

The class sets how the player fights (`COMBAT_DESIGN.md` 5.1). Each pet also has a **pet move** and an **ultimate**.

**Pet moves**

| Type | Move | What it does |
|---|---|---|""")
for m in MV: a(f"| {m[0]} | {m[1]} | {m[2]} |")
a("""
**Ultimates.** There are 20 kinds, each used by exactly three pets. **All 60 have their own name, look, sound and animation.** The kind only decides how it works and how to avoid it, so players can learn 20 answers instead of 60. Legendary and Mythic pets add a surprise, listed below.

| Kind | What happens | How to avoid it |
|---|---|---|""")
for p in PT: a(f"| {p[0]} | {p[1]} | {p[2]} |")
a("""
**Legendary and Mythic surprises.** Every surprise keeps the fair rules: the same total damage, a clear warning, at most 2.5 s, and a way to avoid it (`COMBAT_DESIGN.md` 5.3).

| Pet | Type | Rarity | Ultimate | Surprise |
|---|---|---|---|---|""")
for x in sorted((x for x in F if len(x['x'])==5),key=lambda x:x['r'],reverse=True): a(f"| {x['n']} | {x['t']} | {x['r']} | **{x['x'][2]}** ({x['x'][3]}) | {x['x'][4]} |")
a("""
## 4. Harvesters: the big goal

Harvesters pull ripe crops for you. They are **never in an egg**. You buy the exact one you want, with Robux, or with a lot of Coins late in the game.

| Rarity | Opens at Level | Price in Coins | Price in Robux |
|---|---|---|---|""")
for k,(lv,co,ro) in HSHOP.items(): a(f"| {RN[k]} | {lv} | {co:,} | {ro:,} |")
a("""
| # | Harvester | Rarity | How it picks | Special |
|---|---|---|---|---|""")
for x in rows:
    if x['t']==H: a(f"| {x['i']} | {x['n']} | {x['r']} | {x['x'][0]} | {x['x'][1]} |")
a("""
- A full farm has 18 tiles. The Coin prices are about 45 minutes, 2 hours, 7 hours and 28 hours of perfect farming with the best crop of that level, before pets and bonuses. Real players need longer. Check this in testing.
- The Level is needed for Robux too, so nobody skips learning the game.
- One of each per player, and only one Harvester works at a time. It uses a normal pet slot. It works only while the owner is online, on the Crop Farm only.
- It stops when the bag is full, and never touches locked crops.
- **Hand pulling stays worth it:** Harvesters never get a Perfect Pull, and Giant and Colossal crops still have to be carried to market by the player.
- Copies cannot be bought, so Harvesters are levelled with Essence.

## 5. The 105 egg pets
""")
for e in EGGS:
    a(f"### {e[0]} (Level {e[1]}, {e[2]:,} Coins)\n\n| # | Pet | Type | Rarity | Odds | Power, or class and move | Its only crop, or ultimate (kind) |\n|---|---|---|---|---|---|---|")
    for r in [r for r in rows if r['egg']==e[0]]:
        x=r['x']
        if r['t']=="Worker": p,q=f"{x[0]} +{EFF[x[0]][1][RI.index(r['r'])]}%",x[1]
        else: p,q=f"{x[0]} · {x[1]}",f"**{x[2]}** ({x[3]})"
        a(f"| {r['i']} | {r['n']} | {r['t']} | {r['r']} | {r['o']}% | {p} | {q} |")
    a("")
a(f"""## 6. Getting and using 120 pets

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
- Spend the most time on the {rc['Legendary']} Legendary and {rc['Mythic']} Mythic pets. They are what players chase, show to friends and buy.
- During the functional stages each pet is a simple shape with its name, power and correct timing.
- **Check the cost first.** 30,000 ForgeGUI credits across 120 pets is 250 each, with nothing left for crops, map, sound or screens. Make one finished pet at the start of the art phase, measure the real cost, and show the user a budget before making the rest.
- Keep phones fast: at most 5 pets per player are out, so about 80 on a full server. Load models only when needed.

**Honest risk:** this is the largest single block of work in the game. If it delays the launch, tell the user early and offer a choice. Do not quietly lower quality or use recolours.""")
open(Path(__file__).resolve().parents[2] / "docs" / "PET_CATALOGUE.md", "w").write("\n".join(o)+"\n")
print("written",len(o))
