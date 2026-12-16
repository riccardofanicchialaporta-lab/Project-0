from pathlib import Path
from pets import *
EFF=dict(growth=("Crops grow faster",[10,12,14,17,20]),size=("Big sizes are more likely",[17,20,24,28,33]),**{"yield":("Chance of one extra crop",[20,25,30,35,40])},mutation=("Mutations are more likely",[35,42,50,60,70]),sell=("Crops sell for more",[6,7,8,10,12]))
RI=["Common","Uncommon","Rare","Epic","Legendary"]
MV=[("Guardian","Grip","Bites and holds the enemy for 1 s"),("Guardian","Brace","The next hit you take is thrown back"),("Guardian","Screech","Stops an attack the enemy is starting"),("Guardian","Ram","A far push that cannot be blocked"),("Guardian","Wall","Raises a small wall in front of you for 3 s"),("Guardian","Snare","Leaves a trap on the ground that holds for 1 s"),("Guardian","Stomp","A shockwave slows the enemy for 2 s"),("Guardian","Shelter","Blocks the next two hits from any side, for up to 3 s"),
("Raider","Ash Step","You jump back and leave a cloud"),("Raider","Slip","You dash behind the enemy"),("Raider","Fade","You are hard to see for 1.5 s, but can still be hit"),("Raider","Flare","Your next hit cannot be blocked. Bright glow as a warning"),("Raider","Twin Leap","Refills your dodge and speeds you up for 2 s"),("Raider","Upheaval","The ground cracks under the enemy after 0.6 s and trips them"),("Raider","Lash","Pulls the enemy closer"),("Raider","Mark","Your next fourth hit does +5")]
PT=[("Pack","Three run in side by side","Jump, or stand between two"),("Charge","Runs straight through","Dodge sideways. It cannot turn"),("Dive","Vanishes, then strikes from above","Watch the shadow and dodge"),("Line","The ground bursts in a long line","Step sideways"),("Ring","A ring spreads along the ground","Jump over it"),("Wave","A wide wall sweeps forward","Block it"),("Copies","Many rush in, only one is real","The real one leaves footprints"),("Flurry","Five fast slashes, then a big one","Block the first and it ends"),("Passes","Passes through three times","Guard in rhythm"),("Swarm","Many small ones hunt for 2 s","Dodge at the last moment"),("Cage","Lights circle you and burst in turn","Escape through the gap"),("Crash","Leaps and lands in a marked circle","Leave the circle"),("Rain","Things fall on marked spots","Keep moving"),("Beam","A long beam turns slowly","Slide under it or run behind"),("Pull","A whirl drags you in, then bursts","Dodge out before the burst"),("Rebound","Bounces off the walls","Stay in the middle and step aside"),("Quake","The ground shakes three times","Jump on each beat"),("Howl","A cone of sound in front","Get to the side or behind"),("Eruption","Glowing cracks, then fire","Stand between the cracks"),("Eclipse","The arena goes dark except one spot","Reach the light")]
assert {m[1] for m in MV}=={r['x'][1] for r in F} and {p[0] for p in PT}=={r['x'][3] for r in F}
for r in F: assert (r['t'],r['x'][1]) in {(m[0],m[1]) for m in MV},r
c=Counter(r['t'] for r in rows); rc=Counter(r['r'] for r in rows)
o=[]
a=o.append
a(f"""# Nightgarden — Pet Catalogue

**Status:** official launch list (D-087). The user asked on 2026-12-16 for at least 120 pets at launch.
**Total: {len(rows)} pets** in 12 eggs: {c['Worker']} Workers, {c['Guardian']} Guardians, {c['Raider']} Raiders, {c['Harvester']} Harvesters. By rarity: {', '.join(f'{rc[k]} {k}' for k in RI)}.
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
|---|---|---|---|""")
for e in EGGS:
    k=Counter(RAR[e[3]]); a(f"| {e[0]} | {e[1]} | {e[2]:,} | "+", ".join(f"{k[x]} {RN[x]}" for x in "CUREL" if k[x])+" |")
a(f"""
**Odds in every egg**, in the order the pets are listed: {' / '.join(map(str,ODDS))} percent. Always shown before buying, with a picture of each pet. Eggs cost Coins only.

## 2. Worker powers

Each Worker has one power. Its strength depends on rarity. It is **1.5 times as strong on its favourite crop**, so different Workers suit different farms. The existing limits on stacking stay (D-071).

| Power | """+" | ".join(RI)+""" |
|---|---|---|---|---|---|""")
for k,(d,v) in EFF.items(): a(f"| **{k}**: {d.lower()} | "+" | ".join(f"+{x}%" for x in v)+" |")
a("""
There are no Legendary Workers at launch. The column is for updates.

## 3. Fighting pets

The class sets how the player fights (`COMBAT_DESIGN.md` 5.1). Each pet also has a **pet move** and an **ultimate**.

**Pet moves**

| Type | Move | What it does |
|---|---|---|""")
for m in MV: a(f"| {m[0]} | {m[1]} | {m[2]} |")
a("""
**Ultimates.** There are 20 kinds, each used by exactly three pets. **All 60 have their own name, look, sound and animation.** The kind only decides how it works and how to avoid it, so players can learn 20 answers instead of 60. Legendary pets add one extra surprise to their kind, shown to the user before it is built.

| Kind | What happens | How to avoid it |
|---|---|---|""")
for p in PT: a(f"| {p[0]} | {p[1]} | {p[2]} |")
a("\n## 4. All 120 pets\n")
n=0
for e in EGGS:
    a(f"### {e[0]} (Level {e[1]}, {e[2]:,} Coins)\n\n| # | Pet | Type | Rarity | Odds | Power, or class and move | Favourite crop, or ultimate (kind) |\n|---|---|---|---|---|---|---|")
    for r in [r for r in rows if r['egg']==e[0]]:
        x=r['x']
        if r['t']=="Worker": p,q=f"{x[0]} +{EFF[x[0]][1][RI.index(r['r'])]}%",x[1]
        elif r['t']=="Harvester": p,q="harvests by itself: "+x[0],"—"
        else: p,q=f"{x[0]} · {x[1]}",f"**{x[2]}** ({x[3]})"
        a(f"| {r['i']} | {r['n']} | {r['t']} | {r['r']} | {r['o']}% | {p} | {q} |")
    a("")
a(f"""## 5. Getting and using 120 pets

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

**Honest risk:** this is the largest single block of work in the game. If it delays the launch, tell the user early and offer a choice. Do not quietly lower quality or use recolours.""")
open(Path(__file__).resolve().parents[2] / "docs" / "PET_CATALOGUE.md", "w").write("\n".join(o)+"\n")
print("written",len(o))
