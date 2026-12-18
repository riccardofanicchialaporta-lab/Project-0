"""All 120 launch pets (D-087, D-089). Edit here, then run generate.py. Design data, not game code."""
from collections import Counter
RN=dict(C="Common",U="Uncommon",R="Rare",E="Epic",L="Legendary",M="Mythic")
W,G,R,H="Worker","Guardian","Raider","Harvester"
T=dict(W=W,G=G,R=R,H=H)
# odds in percent, by the egg's rarity string, in listed order (always best rarity last)
ODDS={"CCCCUUURRE":[20,16,14,12,11,9,7,5,4,2],"CCCUUURRE":[22,18,15,13,11,9,6,4,2],"CCUUURRRE":[22,18,15,13,11,9,6,4,2],
"UUURRREEL":[22,18,15,13,11,9,6,4,2],"UURRREELM":[22,18,15,13,11,9,7,4,1],"RRREEELM":[24,20,17,14,11,8,5,1],"RRREELMM":[25,21,18,14,11,9,1,1]}
# Worker: name|W|power|crop|surprise (Legendary, Mythic). Fighter: name|type|class|move|ultimate|kind|surprise (Legendary, Mythic)
E=[("Meadow Egg",1,300,"CCCCUUURRE","""Dusk Rabbit|W|growth|Emberroot
Gravel Hound|G|Balanced|Grip|Pack of Stone|Pack
Ash Crow|R|Balanced|Ash Step|Murder of Crows|Wave
Clover Hen|W|yield|Emberroot
Stoneshell Turtle|W|size|Emberroot
Root Mole|W|yield|Duskgrain
Bramble Mouse|W|sell|Duskgrain
Ember Bee|W|mutation|Emberroot
Moonwool Sheep|W|size|Duskgrain
Lantern Fox|W|sell|Emberroot"""),
("Dusk Egg",8,2500,"CCCUUURRE","""Twilight Toad|W|growth|Duskgrain
Burr Hedgehog|G|Heavy|Brace|Thousand Quills|Rain
Soot Weasel|R|Fast|Twin Leap|Cinder Dash|Passes
Candle Cat|W|sell|Thornberry
Shade Ferret|R|Fast|Slip|Nine Shadows|Copies
Copper Goat|G|Reach|Ram|Copper Avalanche|Charge
Thornback Boar|G|Heavy|Brace|Briar Charge|Charge
Night Heron|R|Reach|Lash|Moonspear|Line
Embercrest Rooster|W|growth|Thornberry"""),
("Thicket Egg",12,5000,"CCUUURRRE","""Twig Squirrel|W|yield|Thornberry
Bark Badger|G|Balanced|Grip|Timberfall|Crash
Fern Fawn|W|mutation|Duskgrain
Briar Viper|R|Reach|Lash|Vinewhip Coil|Pull
Mushroom Hog|W|size|Thornberry
Rootback Tortoise|G|Heavy|Shelter|Rootquake|Quake
Hollow Woodpecker|W|mutation|Thornberry
Nightwatch Owl|G|Fast|Screech|Silent Dive|Dive
Wildcrown Lynx|R|Fast|Flare|Thicket Flurry|Flurry"""),
("Tide Egg",15,9000,"UUURRREEL","""Dew Frog|W|growth|Stormgourd
Brook Otter|R|Balanced|Twin Leap|Rapids Rush|Wave
Pearl Swan|W|size|Stormgourd
Shellguard Crab|G|Heavy|Wall|Tidal Pincers|Ring
Mist Newt|W|mutation|Stormgourd
Riptide Eel|R|Reach|Lash|Undertow|Pull
Harbor Seal|G|Balanced|Stomp|Breaker Roll|Rebound
Stormtide Gull|R|Fast|Flare|Skybreaker Dive|Dive
Lagoon Koi|W|yield|Moonpepper|Any extra crop it finds is always Large or bigger"""),
("Storm Egg",18,15000,"UURRREELM","""Static Lamb|W|sell|Stormgourd
Hail Hound|G|Fast|Snare|Hailstone Pack|Pack
Thunder Donkey|W|yield|Stormgourd
Squall Jackal|R|Heavy|Slip|Whirlwind Pull|Pull
Cloud Yak|G|Heavy|Stomp|Cloudstampede|Rebound
Rain Crane|W|growth|Moonpepper
Voltclaw Bear|R|Heavy|Upheaval|Chain Lightning Claws|Flurry
Stormhorn Ram|G|Reach|Ram|Thunder Charge|Charge|Where the charge ends, lightning strikes once more. Keep away from the end of its path
Phantom Fox|R|Reach|Fade|Spirit Hunt|Passes|The moon turns violet and the fox becomes three spirits. One glows before each pass, and only that one can hit you"""),
("Frost Egg",21,25000,"UURRREELM","""Snowdrift Hare|W|size|Moonpepper
Frostjaw Wolf|G|Balanced|Grip|Winter Howl|Howl
Rime Goose|W|sell|Moonpepper
Glacier Walrus|G|Reach|Wall|Iceshelf Break|Quake
Sleet Marten|R|Fast|Fade|Blizzard Copies|Copies
Hoarfrost Ox|W|yield|Glassmelon
Snowveil Leopard|R|Balanced|Slip|White Silence|Dive
Aurora Reindeer|W|growth|Glassmelon|At night, northern lights ripen one of its crops at once, every 15 minutes
Permafrost Mammoth|G|Reach|Ram|Age of Ice|Line|The whole arena freezes over. The line rises as a wall of ice that stays 3 s, and both players can hide behind it"""),
("Cinder Egg",24,40000,"UURRREELM","""Coal Piglet|W|mutation|Moonpepper
Flame Stoat|R|Fast|Twin Leap|Wildfire Chase|Swarm
Sunflare Quail|W|sell|Glassmelon
Slagback Armadillo|G|Reach|Shelter|Molten Roll|Rebound
Brand Bull|R|Heavy|Upheaval|Red Stampede|Eruption
Kiln Beetle|W|mutation|Glassmelon
Smoke Panther|R|Balanced|Fade|Smoke and Claw|Swarm
Furnace Lion|G|Balanced|Screech|King's Blaze|Howl|The roar comes twice: first in front, then behind. Run to its side
Ashborn Phoenix|W|growth|Wyrmvine|Every 10 minutes it burns up and is reborn, and one of its crops is ripe at once"""),
("Hollow Egg",27,65000,"UURRREELM","""Echo Bat|R|Heavy|Flare|Echo Storm|Howl
Gloom Salamander|W|size|Glassmelon
Bonehorn Elk|G|Reach|Ram|Antler Fall|Rain
Tomb Scarab|W|sell|Wyrmvine
Grave Raven|R|Reach|Ash Step|Black Feather Rain|Rain
Stalagmite Lizard|G|Heavy|Wall|Spires Below|Line
Silkwing Mantis|G|Fast|Snare|Midnight Web|Cage
Glowcap Opossum|W|mutation|Voidbloom|If its crop did not mutate, it gives it a second try when it ripens
Nightmare Stallion|R|Heavy|Mark|Ride of Shadows|Wave|A giant horse gallops across the sky, and the wave it leaves comes back once. Block twice"""),
("Crystal Egg",30,100000,"RRREEELM","""Opal Chameleon|R|Balanced|Fade|Prism Beam|Beam
Geode Pangolin|G|Fast|Shelter|Geode Burst|Ring
Sapphire Peacock|W|size|Wyrmvine
Shardhorn Rhino|G|Reach|Ram|Shard Storm|Eruption
Glimmer Firefly|W|mutation|Wyrmvine
Mirrorwing Falcon|G|Fast|Screech|Hall of Mirrors|Copies
Diamondback Cobra|R|Reach|Lash|Diamond Coil|Cage|The gap in the ring moves once, and a sparkle shows where it goes
Prism Unicorn|W|sell|Voidbloom|Mutated Voidbloom shines in seven colours and gets the sale bonus twice"""),
("Ruin Egg",33,160000,"RRREEELM","""Relic Ibis|W|growth|Wyrmvine
Dune Fennec|R|Fast|Twin Leap|Sandstorm|Swarm
Idol Baboon|R|Balanced|Mark|Temple Drums|Quake
Rune Buffalo|W|yield|Wyrmvine
Obelisk Crocodile|G|Heavy|Wall|Jaws of the Deep|Crash
Oracle Cat|W|sell|Voidbloom
Dune Scorpion|R|Reach|Lash|Desert Sting|Eruption|It digs under and the cracks open twice. The second time, the safe places swap
Sphinx Lioness|G|Balanced|Grip|Riddle of Light|Beam|She waits with closed eyes. Hit her then and the beam answers at once. Wait, and it is slow and easy to escape"""),
("Eclipse Egg",36,250000,"RRREEELM","""Umbra Goose|W|yield|Voidbloom
Sunspot Cheetah|R|Fast|Slip|Solar Flurry|Flurry
Corona Hawk|G|Fast|Screech|Ring of Fire|Ring
Penumbra Deer|W|growth|Voidbloom
Darkside Gorilla|R|Heavy|Upheaval|Blackout|Eclipse
Starfall Dove|W|size|Voidbloom
Dawnshield Elephant|G|Heavy|Shelter|First Light|Eclipse|The safe light moves once, like a sunrise crossing the floor
Eclipse Wolf|R|Balanced|Mark|Total Eclipse|Eclipse|A sky-sized wolf swallows the moon. Two lights stay on, and the one that flickers is false"""),
("Moonfall Egg",40,400000,"RRREELMM","""Moonwatch Mastiff|G|Balanced|Snare|Moonlit Pack|Pack
Comet Jackrabbit|R|Heavy|Twin Leap|Moonfall Kick|Crash
Crescent Stork|G|Fast|Stomp|Crescent Sweep|Beam
Moonbeam Cow|W|growth|Wyrmvine
Nebula Alpaca|W|sell|Wyrmvine
Moonshade Tiger|R|Balanced|Mark|Lunar Passes|Passes|The last pass comes from above instead. Watch for its shadow
Starhide Bear|G|Balanced|Stomp|Constellation Cage|Cage|Stars join into a giant bear in the sky, then fall in the order they lit up
Moonmother Moth|W|mutation|Voidbloom|Each night she lands on one Voidbloom, and it is sure to mutate""")]
# name|rarity|how it harvests|special ability. Sold directly, never in an egg.
HV=[l.split("|") for l in """Silver Stag|R|one tile every 4 s|Nearest ripe crop first
Orbit Beaver|R|one tile every 4 s|Most valuable ripe crop first
Gilded Ibex|R|two tiles every 8 s|Hops on the spot and picks both sides at once
Harvest Moose|R|three tiles every 12 s|Ploughs a straight line with its antlers
Lantern Raccoon|E|one tile every 2 s|Replants the same crop if you have the seed
Sickle Crane|E|a whole row every 10 s|Cuts the row in one sweep
Hoarder Hamster|E|one tile every 2 s|10% chance to bring the seed back
Twilight Lemur|E|one tile every 2 s|Twice as fast at night
Goldenfield Retriever|L|one tile every second|Fetches mutated and Giant crops first, and replants
Sunsack Pelican|L|one tile every second|Flies your normal crops to market for you, for 90% of their price
Scythewing Eagle|L|four tiles every 4 s|Dives on Giant and Colossal crops and lands them at your gate, ready to carry
Thousandhand Octopus|L|eight tiles every 8 s|Eight arms pick and replant together
Midas Ox|M|the whole farm at once|Each crop it picks has a 3% chance to turn Golden
Worldroot Elk|M|the whole farm at once|Replants everything, with a 15% chance to bring each seed back
Cometmane Horse|M|the whole farm at once|Replants in a trail of stars, and those crops grow 10% faster""".split("\n")]
HSHOP=dict(R=(30,250_000,399),E=(35,1_000_000,699),L=(42,4_000_000,1199),M=(50,15_000_000,1999))
CROPS="Emberroot Duskgrain Thornberry Stormgourd Moonpepper Glassmelon Wyrmvine Voidbloom".split()
EGGS=[e[:4] for e in E]
rows=[]
for name,lv,price,rar,txt in E:
    P=[l.split("|") for l in txt.split("\n")]
    assert len(P)==len(rar)==len(ODDS[rar]) and sum(ODDS[rar])==100,name
    for k,f in enumerate(P): rows.append(dict(n=f[0],t=T[f[1]],x=f[2:],egg=name,r=RN[rar[k]],o=ODDS[rar][k],i=len(rows)+1))
for f in HV: rows.append(dict(n=f[0],t=H,x=f[2:],egg=None,r=RN[f[1]],i=len(rows)+1))
F=[r for r in rows if r['t'] in (G,R)]; WK=[r for r in rows if r['t']==W]
# checks
assert Counter(r['t'] for r in rows)=={W:45,G:30,R:30,H:15} and len({r['n'] for r in rows})==120
assert len({r['x'][2] for r in F})==60,"ultimate names repeat"
assert len({r['x'][3] for r in F})==20 and set(Counter(r['x'][3] for r in F).values())=={3}
assert all(14<=v<=16 for v in Counter(r['x'][0] for r in F).values())
assert all(sum(r['t']==t and r['r']=="Mythic" for r in rows)>=3 for t in T.values())
assert len({(r['x'][0],r['x'][1]) for r in WK})==40,"a crop and power pair is missing"
assert len({(r['x'][0],r['x'][1],r['r']) for r in WK})==45,"two Workers are the same"
assert all(r['x'][1] in CROPS for r in WK)
for r in F+WK: assert (len(r['x'])==(5 if r['t']!=W else 3))==(r['r'] in("Legendary","Mythic")),r
if __name__=="__main__":
    print(Counter((r['t'],r['r']) for r in rows)); print(Counter(r['x'][0] for r in F)); print("all checks passed")
