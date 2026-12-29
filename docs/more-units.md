# More units, and three builds a faction

Every hero buys from the whole pack of his faction. A faction has no trait of its own: what it can do is what its units do, and there are three ways to win with it, as every class of Slay the Spire has. **Nothing of that is ever said on screen:** no tag, no name, no hint. The names below are for us.

A build has something in tier 1 or 2 that makes one want it, two or three units that feed it, a payoff in tier 4 or 5, and a weakness. **Bold** is new, *slanted* is a unit there is with something added.

## Beasts

| | Bodies | Deaths | Feast |
|---|---|---|---|
| The idea | More and more of them, for as long as the fight lasts | The cheap ones fall and the rest pay it back | One or two giants, fed all run |
| 1 | Brood Egg | Dire Wolf, Dart Wasp, **Carrion Rat** | Snapper |
| 2 | **Clutch Spider**, Nurse Bee, Howler | Puffer, Longneck | **Pangolin**, who eats too |
| 3 | Brood Hive, **Blowfly** | **Blowfly**, **Mind Leech**, Flesh Tailor, Rhino | Glaive Bat |
| 4 | Pack Alpha | Pack Alpha, **Locust**, Devourer | Devourer, Gobbler |
| 5 | Brood Nest, Brood Moth | Titan | *Dragon*: all units that eat deal more damage |
| Mixes by | Blowfly, Rat (eats young too) | Pack Alpha | Devourer (eats, and is faster for the dead) |
| Loses to | splash: Bile Toad, Buggy, Burstpod | who kills the big ones first: long guns | who takes one unit out: Mind Leech, Hacker, Kite Bloom |

- **Thin:** Feast has nothing between a Snapper and tier 3, and nothing that ends it. So the Pangolin eats, and the Dragon lifts all who eat, as the Elder Bloom does those who grow. **Food** is only what one would have bought anyway: *Brood Egg* counts twice when eaten.
- **Good for anybody:** Gazer, Quillback, Brute Bear, Burrower, Bloodsucker, Plague Grub, Whip Worm, **Antlion**, Bile Toad, Blightwing, Sky Eagle, Mammoth, Sporecap.

## Humans

| | Fortress | Drill | Machines |
|---|---|---|---|
| The idea | Guns and walls hold a place | A few men trained all run | Armor that is repaired faster than it breaks |
| 1 | Welder, **Guard Tower** | Guard, Medic, Conscript | **Guard Tower** |
| 2 | Mechanic, Barricader | **Sergeant**, Archer | **Rigger**, Sapper |
| 3 | Bombardier, **Minelayer**, Ambulance, Herald | Herald | Arbalest, Bomber, **Harpooner** |
| 4 | Drop Beacon, Hacker, Tinkerer | Tinkerer, *Marksman* learns twice as fast | Rover, Howitzer, Warden |
| 5 | War Engine, **Walking Keep** | Battle Bus | *Walker*: all other armored units attack faster; War Engine, Thunderer, Cruiser |
| Mixes by | Herald (trains, and keeps guns standing) | Medic, Herald | Guard Tower, War Engine, Walking Keep: armored, and the Rigger repairs buildings |
| Loses to | whoever outranges guns or flies over them: Sky Eagle, Storm Lotus | splash, and a quick start | extra damage vs armored: Sapper, Blightwing, Longthorn |

- **Thin:** Drill has trainers who are worth something once, as they are placed. The **Sergeant** (2, light, new) trains the units beside him a little every round, so that who stands next to whom is a plan. Machines had nobody who holds them together: the Rigger, and what the Walker lifts.
- **Fortified ground is what one unit does:** `Walking Keep: Allies near your buildings take less damage while it lives.` It is a building itself. The Guard Tower is a plain long gun that cannot move.
- **Good for anybody:** Raider, Spotter, Buggy, Flamer, Chemist, **Prowler**, **Saboteur**, Snap Mine, Gunship, Skyhawk.
- The **Medic** heals light units only, the **Rigger** armored ones and buildings, the Ambulance everybody.

## Plants

| | Growth | Links | Shields |
|---|---|---|---|
| The idea | Patience: stronger each round, or another plant | The more stand together, the better | Nothing gets through, and it comes back |
| 1 | Thornblade, Twinbud, **Sapling** | *Glaive Fern*: more damage for each ally near it | **Dewcup** |
| 2 | Longthorn, **Snaptrap**, Glass Bud | Glass Bud | Ironthorn |
| 3 | Root Smith, Gourd Roller, Heartwood | **Bindweed**, **Sunbloom**, Bulb Ward | Heartwood, Bulb Ward |
| 4 | Grave Bloom | **Tangle Lily** | *Dew Lens*: more damage while it has a shield |
| 5 | Elder Bloom | Blight Lord | **Mother Tree**, Ironbark |
| Mixes by | Glass Bud, Heartwood | Bindweed: shared damage falls on shields that come back | Heartwood grows too |
| Loses to | a quick start, before anything has grown | splash, pulls and fear | Marksman, who takes shields off; long steady fire |

- **Thin:** Links had only the Glass Bud and the Blight Lord. Shields had nobody early (so the Dewcup is in tier 1) and nothing that gains by them before tier 5 (the Dew Lens).
- **Good for anybody:** Watchpod, Nightthorn, Bramble Strider, Burstpod, Ember Poppy, Hush Moss, Drowsebell, Snapvine, Seed Gate, Everoak, Sporecaller, Sun Reed, Pollen Mother, Kite Bloom, Canopy Ark, Storm Lotus, Nightshade.

## The new units

| | Beasts | Humans | Plants |
|---|---|---|---|
| 1 | Carrion Rat | Guard Tower | Sapling (then Oldwood), Dewcup |
| 2 | Clutch Spider, Pangolin | Prowler, Rigger, Saboteur, Sergeant | Snaptrap (then Maneater) |
| 3 | Mind Leech, Blowfly | Harpooner, Minelayer | Bindweed, Sunbloom |
| 4 | Antlion, Locust | | Tangle Lily |
| 5 | Brood Nest, back | Walking Keep | Mother Tree |
| All | 38 | 41 | 39 |

## Viable is something to show

`tools/lab/builds.json` has these nine, and `lab.py balance --parts builds` plays them: a player who likes nothing but one build, against the usual mix. 45 to 55% is what is aimed at, and what is found is written here.

## Order

Beasts as they are, then what Feast lacks; then Humans; then Plants. Each with rules in scripts and Rust, tests, art and texts, and pushed when it is whole.
