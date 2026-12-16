from collections import Counter
EGGS=[("Meadow Egg",1,300,"A"),("Dusk Egg",8,2500,"B"),("Thicket Egg",12,5000,"B"),("Tide Egg",15,9000,"C"),("Storm Egg",18,15000,"C"),("Frost Egg",21,25000,"C"),("Cinder Egg",24,40000,"C"),("Hollow Egg",27,65000,"C"),("Crystal Egg",30,100000,"D"),("Ruin Egg",33,160000,"D"),("Eclipse Egg",36,250000,"D"),("Moonfall Egg",40,400000,"D")]
RAR={"A":"CCCCUUURRE","B":"CCCUUURREE","C":"UUURRRREEL","D":"RRRREEEELL"}
ODDS=[20,16,14,12,11,9,7,5,4,2]
RN=dict(C="Common",U="Uncommon",R="Rare",E="Epic",L="Legendary")
W,G,R,H="Worker","Guardian","Raider","Harvester"
P="""Dusk Rabbit|W|growth|Emberroot
Gravel Hound|G|Balanced|Grip|Pack of Stone|Pack
Ash Crow|R|Balanced|Ash Step|Murder of Crows|Wave
Clover Hen|W|yield|Emberroot
Stoneshell Turtle|W|size|Duskgrain
Root Mole|W|yield|Thornberry
Bramble Mouse|W|sell|Duskgrain
Ember Bee|W|mutation|Emberroot
Moonwool Sheep|W|size|Moonpepper
Lantern Fox|W|sell|Emberroot
Twilight Toad|W|growth|Duskgrain
Burr Hedgehog|G|Heavy|Brace|Thousand Quills|Rain
Soot Weasel|R|Fast|Twin Leap|Cinder Dash|Passes
Shade Ferret|R|Fast|Slip|Nine Shadows|Copies
Dusk Moth|W|mutation|Duskgrain
Copper Goat|G|Reach|Ram|Copper Avalanche|Charge
Thornback Boar|G|Heavy|Brace|Briar Charge|Charge
Night Heron|R|Reach|Lash|Moonspear|Line
Embercrest Rooster|W|growth|Thornberry
Candle Cat|W|sell|Thornberry
Moss Snail|W|size|Thornberry
Twig Squirrel|W|yield|Duskgrain
Bark Badger|G|Balanced|Grip|Timberfall|Crash
Fern Fawn|W|growth|Stormgourd
Briar Viper|R|Reach|Lash|Vinewhip Coil|Pull
Mushroom Hog|W|size|Emberroot
Rootback Tortoise|G|Heavy|Shelter|Rootquake|Quake
Hollow Woodpecker|W|mutation|Thornberry
Nightwatch Owl|G|Fast|Screech|Silent Dive|Dive
Wildcrown Lynx|R|Fast|Flare|Thicket Flurry|Flurry
Dew Frog|W|growth|Moonpepper
Reed Duck|W|sell|Stormgourd
Brook Otter|R|Balanced|Twin Leap|Rapids Rush|Wave
Shellguard Crab|G|Heavy|Wall|Tidal Pincers|Ring
Pearl Swan|W|size|Stormgourd
Mist Newt|W|mutation|Stormgourd
Riptide Eel|R|Reach|Lash|Undertow|Pull
Lagoon Koi|W|yield|Moonpepper
Harbor Seal|G|Balanced|Stomp|Breaker Roll|Rebound
Stormtide Gull|R|Fast|Flare|Skybreaker Dive|Dive
Static Lamb|W|sell|Moonpepper
Gale Swift|W|growth|Glassmelon
Hail Hound|G|Fast|Snare|Hailstone Pack|Pack
Thunder Donkey|W|yield|Stormgourd
Squall Jackal|R|Heavy|Slip|Whirlwind Pull|Pull
Rain Crane|W|size|Glassmelon
Cloud Yak|G|Heavy|Stomp|Cloudstampede|Rebound
Stormhorn Ram|G|Reach|Ram|Thunder Charge|Charge
Voltclaw Bear|R|Heavy|Upheaval|Chain Lightning Claws|Flurry
Phantom Fox|R|Reach|Fade|Spirit Hunt|Passes
Snowdrift Hare|W|mutation|Moonpepper
Icicle Finch|W|mutation|Glassmelon
Frostjaw Wolf|G|Balanced|Grip|Winter Howl|Howl
Glacier Walrus|G|Reach|Wall|Iceshelf Break|Quake
Rime Goose|W|sell|Glassmelon
Sleet Marten|R|Fast|Fade|Blizzard Copies|Copies
Aurora Reindeer|W|growth|Wyrmvine
Hoarfrost Ox|W|yield|Glassmelon
Snowveil Leopard|R|Balanced|Slip|White Silence|Dive
Permafrost Mammoth|G|Reach|Ram|Age of Ice|Line
Coal Piglet|W|yield|Wyrmvine
Cinder Gecko|W|size|Wyrmvine
Flame Stoat|R|Fast|Twin Leap|Wildfire Chase|Swarm
Slagback Armadillo|G|Reach|Shelter|Molten Roll|Rebound
Sunflare Quail|W|sell|Wyrmvine
Brand Bull|R|Heavy|Upheaval|Red Stampede|Eruption
Kiln Beetle|W|mutation|Wyrmvine
Smoke Panther|R|Balanced|Fade|Smoke and Claw|Swarm
Phoenix Pullet|W|growth|Voidbloom
Furnace Lion|G|Balanced|Screech|King's Blaze|Howl
Cave Cricket|W|yield|Voidbloom
Echo Bat|R|Heavy|Flare|Echo Storm|Howl
Gloom Salamander|W|size|Voidbloom
Bonehorn Elk|G|Reach|Ram|Antler Fall|Rain
Tomb Scarab|W|sell|Voidbloom
Grave Raven|R|Reach|Ash Step|Black Feather Rain|Rain
Stalagmite Lizard|G|Heavy|Wall|Spires Below|Line
Glowcap Opossum|W|mutation|Voidbloom
Silkwing Mantis|G|Fast|Snare|Midnight Web|Cage
Nightmare Stallion|R|Heavy|Mark|Ride of Shadows|Wave
Quartz Pony|W|growth|Emberroot
Prism Parrot|W|sell|Duskgrain
Opal Chameleon|R|Balanced|Fade|Prism Beam|Beam
Geode Pangolin|G|Fast|Shelter|Geode Burst|Ring
Sapphire Peacock|W|size|Duskgrain
Shardhorn Rhino|G|Reach|Ram|Shard Storm|Eruption
Silver Stag|H|one tile at a time, every 2 s
Glimmer Firefly|W|mutation|Thornberry
Diamondback Cobra|R|Reach|Lash|Diamond Coil|Cage
Mirrorwing Falcon|G|Fast|Screech|Hall of Mirrors|Copies
Sandstone Camel|W|yield|Moonpepper
Relic Ibis|W|growth|Moonpepper
Dune Fennec|R|Fast|Twin Leap|Sandstorm|Swarm
Idol Baboon|R|Balanced|Mark|Temple Drums|Quake
Rune Buffalo|W|size|Stormgourd
Obelisk Crocodile|G|Heavy|Wall|Jaws of the Deep|Crash
Gilded Ibex|H|two tiles at a time, every 3 s
Oracle Cat|W|mutation|Moonpepper
Sphinx Lioness|G|Balanced|Grip|Riddle of Light|Beam
Dune Scorpion|R|Reach|Lash|Desert Sting|Eruption
Umbra Goose|W|sell|Stormgourd
Halfmoon Mole|W|yield|Glassmelon
Sunspot Cheetah|R|Fast|Slip|Solar Flurry|Flurry
Corona Hawk|G|Fast|Screech|Ring of Fire|Ring
Penumbra Deer|W|growth|Wyrmvine
Darkside Gorilla|R|Heavy|Upheaval|Blackout|Eclipse
Orbit Beaver|H|rarest ripe crop first, every 2 s
Starfall Dove|W|mutation|Wyrmvine
Eclipse Wolf|R|Balanced|Mark|Total Eclipse|Eclipse
Dawnshield Elephant|G|Heavy|Shelter|First Light|Eclipse
Moonbeam Cow|W|yield|Wyrmvine
Moonwatch Mastiff|G|Balanced|Snare|Moonlit Pack|Pack
Comet Jackrabbit|R|Heavy|Twin Leap|Moonfall Kick|Crash
Silverleaf Sloth|W|size|Voidbloom
Lunar Moth|W|mutation|Glassmelon
Crescent Stork|G|Fast|Stomp|Crescent Sweep|Beam
Harvest Moose|H|a whole row at a time, every 5 s
Nebula Alpaca|W|sell|Voidbloom
Starhide Bear|G|Balanced|Stomp|Constellation Cage|Cage
Moonshade Tiger|R|Balanced|Mark|Lunar Passes|Passes""".split("\n")
T=dict(W=W,G=G,R=R,H=H)
rows=[]
for i,l in enumerate(P):
    f=l.split("|"); e=EGGS[i//10]; r=RAR[e[3]][i%10]
    rows.append(dict(n=f[0],t=T[f[1]],x=f[2:],egg=e[0],r=RN[r],o=ODDS[i%10],i=i+1))
assert len(rows)==120 and len({r['n'] for r in rows})==120 and sum(ODDS)==100
F=[r for r in rows if r['t'] in (G,R)]
assert len({r['x'][2] for r in F})==60,"dup ultimate names"
if __name__=="__main__":
    print(Counter(r['t'] for r in rows)); print(Counter((r['t'],r['x'][0]) for r in F)); print(Counter(r['x'][0] for r in F))
    print("patterns",Counter(r['x'][3] for r in F)); print("moves",Counter((r['t'],r['x'][1]) for r in F))
    print("effects",Counter(r['x'][0] for r in rows if r['t']==W)); wc=Counter((r['x'][0],r['x'][1],r['r']) for r in rows if r['t']==W); print("dup worker combos",[k for k,v in wc.items() if v>1])
    print("rar",Counter(r['r'] for r in rows),Counter(r['r'] for r in F),"F by class/rar",Counter((r['x'][0],r['r']) for r in F if r['r'] in('Epic','Legendary')))
