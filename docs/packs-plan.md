# Three packs: the plan

A plan to read and change around. No number in it is balanced.

**Built so far:** Beasts, all 30, for Brood Matron, Old Mole and the Stoker, with Blood Scent, the Titan, the limit of 120 units and the fast copy in Rust ([rounds.md](rounds.md#packs)). Humans, all 30, for Night Agent, Grease Monk, Iron Sergeant and The Marshal, with the builders and their 12 guns, the War Engine, the Battle Bus, oil, theft across packs and the fast copy ([rounds.md](rounds.md#builders)). Names in *italics* are my suggestions.

**Built since, Plants:** all 30 units, Grows and those that look at it, for Copy Vine, The Architect and Duplicator. How it came out is in [rounds.md](rounds.md#the-plants-pack).

**Changed again in version 20:** every hero has a pack of his own, on one of these three: [part 8](#8-a-pack-for-every-hero).

**Changed since:** the Brood Hive (3) took the Brood Nest's place in Beasts and the Nurse Bee warms eggs, so eggs are 3 units of 30 and the light build has no finisher. Humans got the Barricader (2), the Arbalest (3) and the Drop Beacon (4), and Ambulance and Herald go with structures now: 33 units, 11 for structures. Plants got the Drowsebell (2) and the Everoak (3): 32 units. See [rounds.md](rounds.md#late-in-a-fight).

## 1. In short

A commander plays one pack, and his shop has only that pack's 30 units, six in each tier.

| Pack | Its gimmick | In the shop now | From the shelf | New | Total |
|---|---|---|---|---|---|
| **Beasts** | *Blood Scent*: the more of your units have died, the faster your beasts attack | 17 | 13 | 0 | 30 |
| **Humans** | *Builders*: they set down guns in the middle of the fight | 20 | 10 | 0 | 30 |
| **Plants** | *Grows*: some plants get stronger every round you keep them | 18 | 12 | 0 | 30 |

So we do have enough units. All 35 from the shelf already have their art. I tried each of them in a fight of rounds: 24 need nothing but data, their pack's gimmick aside, and 11 need a few lines of code each.

The three gimmicks are kept apart on purpose: beasts pay off **within a fight, late**, humans **within a fight, by where they stand**, plants **between fights, by patience**. Only 5 to 9 units of a pack carry its gimmick. The rest is good without it.

**What you decide:**

| | Question | I recommend |
|---|---|---|
| 1 | Is a commander tied to one pack? | **Yes.** It is easier to learn and to balance, and his rule can be about his pack. Free choice of both means 30 pairs, some of them dead (a rule for light units with a pack that has few). A rotating pack takes away the commander one likes. If players feel tied: after ten wins with a commander, let him play any pack, as a reward. |
| 2 | Are these the right three gimmicks? | **Yes, as above.** If one has to go, keep Blood Scent and Grows. Builders is the least surprising. |
| 3 | 30 units a pack and nothing new for now? | **Yes.** With 30 in the shop good players had a third more merged units in round 11 than with 55, and nearly as many kinds in their army (measured). |
| 4 | Beasts first, for Brood Matron and Old Mole only? | **Yes.** All others keep the shared shop meanwhile, so nothing you have now breaks. |
| 5 | A limit of about 120 units a side? | **Yes**, before the second pack. Brood Matron is above it today (about 120 on average, up to 190), and with Beasts alone she had 156 on average late in a run. Past the limit a unit sends fewer, but stronger ones, worth the same. |

## 2. The packs

How to read the tables. The numbers behind the units in the small tables of answers are tiers. **From:** the shop, or the shelf. **Part:** *starts* a theme, *links* it, *pays off*, *ends it* (a finisher), or is simply *good*. Tiers and casters are those of the work now under way on the other branch; "stays" or "moves" is said where I differ from it.

### Beasts

**Blood Scent:** *+8% attack speed for every tenth of your units that is gone, max +40%.* Cheap ones die first, the big ones finish. It is about your losses, not about your wins, and it counts the share, not the number, so more bodies do not make more of it.

Two smaller themes: **Swarm** (many light units, ends in the Brood Nest) and **Up close** (big melee units, ends in the Mammoth). A swarm in front of a few giants is Blood Scent; either alone works too.

| Tier | Unit | From | Its job | Part | What changes |
|---|---|---|---|---|---|
| 1 | Dire Wolf | shop | Fast melee, ten at a time | starts Blood, Swarm | |
| 1 | Quillback | shop | Fragile gun, hits flyers | good | |
| 1 | Snapper | shop | Wall that digs in to heal | good | stays in tier 1, with less health: the pack needs a wall there |
| 1 | Gazer | shop | Scout and eyes | good | moves from 2 to 1: every pack has its scout in tier 1 |
| 1 | Dart Wasp | shelf | Dives at flyers and armored units and dies of it | starts Blood, Swarm | |
| 1 | Brood Egg | shelf | Hatches a random beast 4 s into the fight | good | of any tier you have reached; has to learn to hatch in rounds |
| 2 | Puffer | shop | Runs in and explodes, against light | starts Blood, Swarm | |
| 2 | Brute Bear | shop | Wall, against armored | pays off Blood; starts Up close | gets Blood Scent |
| 2 | Nurse Bee | shop | Healer | good | |
| 2 | Burrower | shop | Unseen, hits a line | good | |
| 2 | Longneck | shelf | Very long gun, very frail | good | |
| 2 | *Howler* (Alpha Wolf) | shelf | Light allies near it attack faster | links Swarm | light only; a new name, as there is a Pack Alpha |
| 3 | Rhino | shop | Charges and stuns | pays off Blood; Up close | gets Blood Scent |
| 3 | Glaive Bat | shop | Fast flyer, hits three | pays off Blood | gets Blood Scent |
| 3 | Bloodsucker | shop | Caster: pulls long guns and casters out | good | |
| 3 | Flesh Tailor | shelf | Sews the dead onto your toughest unit: more health and damage for this fight | links Blood | gathers from your dead, not from theirs |
| 3 | Plague Grub | shelf | Cloud: allies in it take half damage | links Up close | |
| 3 | Whip Worm | shelf | Sweeps a wide arc before it | good | |
| 4 | Bile Toad | shop | Long-range splash | good | |
| 4 | Blightwing | shop | Flyer against armored | good | |
| 4 | Pack Alpha | shelf | Leaps in, allies near it hit harder | pays off Blood, Up close | gets Blood Scent |
| 4 | Sky Eagle | shelf | Slow flyer, long-range splash that stuns | good | |
| 4 | Devourer | shelf | Eats a weakened enemy whole | good | has to learn to eat units: in rounds it only heals itself |
| 4 | Gobbler | shelf | Enemies round it run for 3 s | good | |
| 5 | Mammoth | shop | Biggest wall | **ends Up close** | |
| 5 | Brood Nest | shop | Keeps hatching | **ends Swarm** | |
| 5 | Titan | shelf | A giant that sleeps under the land | **ends Blood** | gets Blood Scent; comes up behind the enemy when half of your units are gone |
| 5 | Dragon | shelf | Breathes fire, calls a meteor | good, a finish by itself | |
| 5 | Brood Moth | shop | Very long range, its shots hatch | good | |
| 5 | Sporecap | shop | Caster that roots crowds | good | |

The Titan is this pack's Golden Retriever: you see your line break, and then he comes.

| Flyers | Light swarms | Armored | Invisible | Casters | Long guns |
|---|---|---|---|---|---|
| Quillback, Dart Wasp 1; Glaive Bat 3 | Puffer, Burrower 2; Whip Worm 3; Bile Toad 4 | Dart Wasp 1; Brute Bear 2; Blightwing 4 | Gazer 1 | Bloodsucker, Glaive Bat 3; Pack Alpha 4 | Dire Wolf 1; Bloodsucker 3; Titan 5 |

**Weak on purpose:** it has to get close and has little that shoots far. What holds it in place beats it: frozen, stunned or walled off by Plants, slowed by Sappers. An enemy who kills the giants first leaves Blood Scent nobody to work for.

### Humans

**Builders:** *Sets down a gun in the fight for 15 s.* The guns hold the ground where the armies meet, and the enemy has to shoot them or walk past them. An army has at most 12 standing at once; a better builder makes a better gun, not more.

Two smaller themes: **Infantry** (light units on foot with officers, ends in the Battle Bus) and **Oil and fire** (the Chemist's oil slows; anything of yours that burns sets it alight).

| Tier | Unit | From | Its job | Part | What changes |
|---|---|---|---|---|---|
| 1 | Guard | shop | Wall | starts Infantry | |
| 1 | Conscript | shop | Twelve cheap guns, hit flyers | starts Infantry | |
| 1 | Medic | shop | Healer | links Infantry | |
| 1 | Raider | shop | Bombs that knock back, leaps out | good | |
| 1 | Spotter | shelf | Scout and eyes | good | scout instead of a damage bonus for those near |
| 1 | Welder | shelf | Sets down a flame gun, against swarms | starts Builders; Fire | builds where the fight is, not on its plot |
| 2 | Archer | shop | Steady gun, drinks to shoot faster | starts Infantry | |
| 2 | Buggy | shop | Fast, burns a line | good; Fire | |
| 2 | Flamer | shop | Fire up close | good; Fire | moves from 1 to 2, the Welder takes its place |
| 2 | Sapper | shop | Slows, against armored | good | moves from 3 to 2: the pack has nothing against armored earlier |
| 2 | Mechanic | shelf | Lightning gun, shoots whoever has most health | starts Builders | builds where the fight is |
| 2 | Chemist | shelf | Throws oil that slows and burns | starts Fire | oil instead of his glue gun |
| 3 | Ambulance | shop | Flying healer | links Infantry | moves from 2 to 3, heals more |
| 3 | Snap Mine | shop | Waits underground, one big blast | good | |
| 3 | Gunship | shop | Rockets, hides | good; Fire | |
| 3 | Bomber | shop | Guards an area from the air | good | |
| 3 | Bombardier | shelf | Mortar gun, long-range splash | starts Builders; Fire | builds where the fight is |
| 3 | Herald | shelf | Flag bearer: allies near him attack faster | links Infantry | |
| 4 | Rover | shop | Hits harder the longer it aims | good | |
| 4 | Howitzer | shop | The long gun | good; Fire | |
| 4 | Marksman | shop | Unseen sniper and caster | good | |
| 4 | Hacker | shop | Flying caster, drops auto-guns | pays off Builders | |
| 4 | Tinkerer | shelf | Allies near him get abilities and energy back twice as fast | links Builders | |
| 4 | Warden | shelf | Heavy melee: charges, raises a wall | good | |
| 5 | War Engine | shelf | Huge walker with rockets | **ends Builders** | all your guns shoot 60% faster while it lives |
| 5 | Battle Bus | shelf | Archers fire from inside and cannot be hit there | **ends Infantry** | comes loaded, goes with the front, all other light units hit harder while it lives |
| 5 | Cruiser | shop | Giant flyer, one colossal shot | good, a finish by itself | |
| 5 | Thunderer | shop | Giant, rockets that stun | good | moves from 3 to 5 at full size: a giant should not be a middle unit |
| 5 | Walker | shop | Hits two at once from far | good | |
| 5 | Skyhawk | shop | Long-range flyer that lands | good | |

| Flyers | Light swarms | Armored | Invisible | Casters | Long guns |
|---|---|---|---|---|---|
| Conscript 1; Archer 2; Rover 4 | Welder 1; Flamer, Buggy 2; Bombardier 3 | Sapper, Mechanic 2; Howitzer 4 | Spotter 1 | Gunship 3; Marksman 4 (drains energy) | Raider 1; Buggy 2; Gunship 3 |

**Weak on purpose:** a thin front, two real melee units (Guard, Warden) for thirty. Whoever is among them at once wins: Rhinos and Pack Alphas, Nightthorns, a back column of Old Mole. Guns cannot follow, so what outranges them (Sun Reed, Brood Moth) is safe from them.

### Plants

**Grows** (up to +100% since version 19: [rounds.md](rounds.md#what-a-house-gains-for-good))**:** *+10% health and damage for each round you keep it, max +50%.* Six cheap plants grow. Full grown they are worth a little over twice as much (as good as a unit one to two tiers higher), but they are a little weak when bought. Moving them is free. Merging keeps the growth of the older one. It hangs on rounds, not on wins.

Two smaller themes: **Sky** (nine flyers, ends in the Canopy Ark) and **Hold and shell** (walls, frost and marks keep them away while the long guns work).

| Tier | Unit | From | Its job | Part | What changes |
|---|---|---|---|---|---|
| 1 | Thornblade | shop | Wall that charges | starts Grows | grows |
| 1 | Twinbud | shelf | Weak gun; after three rounds a Bigbloom, big with splash | starts Grows | turns between fights, not in the middle of one |
| 1 | Watchpod | shop | Scout and eyes | good | |
| 1 | Glaive Fern | shop | Gun against light | good | |
| 1 | Nightthorn | shop | Unseen, one deadly cut | good | |
| 1 | Bramble Strider | shop | Gun against armored, leaps out | good | moves from 2 to 1, where it was weak |
| 2 | Burstpod | shop | Rolling blast against crowds | good | |
| 2 | Glass Bud | shelf | Shoots faster the more of them stand together | starts Grows | grows; walks with the army instead of staying on its plot |
| 2 | Longthorn | shelf | Long gun against armored | starts Grows; Hold | grows |
| 2 | Ironthorn | shelf | Armored wall that draws the enemy | starts Hold | |
| 2 | Ember Poppy | shelf | Marks the toughest enemy: everybody reaches him from farther | links Hold | must not disturb whom the others aim at |
| 2 | Hush Moss | shelf | Flyer: enemies under its web cannot attack | starts Sky; Hold | its web does nothing in rounds yet |
| 3 | Bulb Ward | shop | Armor for those near, walls | links Hold | |
| 3 | Snapvine | shop | Flyer that freezes who walks in | starts Sky; Hold | |
| 3 | Seed Gate | shop | Flyer that brings Thornblades | starts Sky | |
| 3 | Heartwood | shelf | Walking tree: shields near it come back in the fight | starts Grows; Hold | grows; walks slowly instead of standing still |
| 3 | Gourd Roller | shelf | Slow, rolls a gourd into the crowd | starts Grows; Hold | grows |
| 3 | Root Smith | shelf | Every round one of your plants grows one step more | links Grows | tends plants instead of building guns (those are for Humans) |
| 4 | Sporecaller | shop | Caster: poison rain | good | |
| 4 | Sun Reed | shop | Long beam across a row | pays off Hold | |
| 4 | Dew Lens | shop | Flying beam against armored | good; links Sky | |
| 4 | Pollen Mother | shop | Flyer that sends drones | good; links Sky | |
| 4 | Kite Bloom | shop | Fast flyer, lifts one enemy out | good; links Sky | |
| 4 | Grave Bloom | shelf | The dead stand up once | pays off Grows | only those that are full grown |
| 5 | Elder Bloom | shop | Splash and stun up close | **ends Grows** | its bonus for "plants" would now be one for everybody; it goes to those that grow |
| 5 | Canopy Ark | shop | Hides allies, slows enemies | **ends Sky** | |
| 5 | Storm Lotus | shop | The longest reach | **ends Hold**; Sky | |
| 5 | Ironbark | shop | Cannon against armored, behind a barrier | pays off Hold | |
| 5 | Nightshade | shelf | Unseen, cuts all round it | good | |
| 5 | Blight Lord | shelf | Stronger for every ally near; takes an ally's life instead of dying | good, a finish by itself | five lives at most |

| Flyers | Light swarms | Armored | Invisible | Casters | Long guns |
|---|---|---|---|---|---|
| Bramble Strider, Twinbud 1; Glass Bud 2; Kite Bloom 4 | Glaive Fern 1; Burstpod 2; Gourd Roller 3; Sun Reed 4 | Bramble Strider 1; Longthorn 2; Dew Lens 4; Ironbark 5 | Watchpod 1 | Nightthorn 1; Sporecaller 4 (burns energy) | Nightthorn 1; Burstpod 2; Nightshade 5 |

**Weak on purpose:** a slow start, and no healer: shields come back, health does not. Beasts win before anything has grown, or by being among the long guns (Bloodsucker, Titan). Humans strip the shields (Marksman) and fly round the front (Gunship).

## 3. What has to be built

JSON only: numbers and words the game knows. Small: some lines and a test. Large: a job of its own.

| What | In one sentence | Size |
|---|---|---|
| Pack by commander | The shop offers only the commander's pack, and a unit may have another tier there than in the shared shop | small |
| Blood Scent | Five beasts attack faster by the share of your units that is gone | small |
| The Titan wakes | He waits below until half of your units are gone, every further Titan a tenth later | small |
| Builders | Welder, Mechanic and Bombardier build for energy, near the enemy | JSON only (tried: works) |
| Limit on guns | 12 of an army stand at once, the oldest goes | small |
| War Engine for guns | Takes over the Root Smith's bonus for guns | JSON only |
| Battle Bus | Starts with riders and walks with the fighters | small |
| Grows | A plant's rounds are kept with it in the saved army and shown on its plot | small, plus a sign to draw |
| Twinbud, Root Smith, Elder Bloom, Grave Bloom | Each looks at how far a plant has grown | small each |
| Mends | Brood Egg, Devourer, Flesh Tailor, Hush Moss, Ember Poppy do in rounds what they say | small each |
| Limit on units | Past about 120 a side, fewer and stronger ones | small |
| New opponents | Scripted armies out of the new shops | large, mostly computing time |
| The fast copy for the balance lab | 25 of the 35 units, and the new rules, once more in Rust | large; not needed to play |

**What keeps each gimmick from running away:**

| | Limit | The strongest abuse I found | What stops it | Who counters it in each pack |
|---|---|---|---|---|
| Blood Scent | +40%, five kinds of unit | Chaff that dies at once, then Titans with everything | The copper in Titans is missing in the first half; further Titans come later; the bonus adds to that of the Brood Nest, it does not multiply | Those who hold or break the big ones: Blightwing; Sapper, Howitzer; Snapvine, Dew Lens |
| | | The Stoker's armored units die, fill the bonus and come back | It counts who is gone *now*: whoever gets up lowers it again | |
| Builders | 12 guns, 15 s each | A board of builders behind a wall | Guns are worth nothing when time runs out; they cannot follow; past 12 a builder is a weak gun | Whoever outranges guns: Bile Toad, Brood Moth; Howitzer; Sun Reed, Storm Lotus |
| | | Tinkerers for endless guns | The limit; two Tinkerers do not add up | |
| Grows | +50%, six kinds, nobody above tier 3 | Fill the board with growers in rounds 1 to 4 | Weak when bought, so early losses; five times a tier 1 is still what a tier 5 unit is worth | Whoever wins early or gets behind: Dire Wolf, Titan; Buggy, Marksman; Nightthorn |
| | | One old plant kept to merge fresh ones into | Allowed: that is the point of patience, and the limit holds | |
| | | The Architect's bonus on full-grown plants | The two add up, they do not multiply; to be watched | |

## 4. Commanders

| Commander | Pack | Why | What changes for him |
|---|---|---|---|
| **Brood Matron** | Beasts | 13 of the 30 are light (6 of 17 now), most of them cheap | needs the limit on units; nothing light in tier 5, so she ends in the Brood Nest |
| **Old Mole** | Beasts | Bears and Rhinos behind the enemy are what his rule wants; today he has few who live there | his Titan comes up on the same side: two waves in the back |
| **The Stoker** | Beasts | 17 of 30 are armored; dead giants that get up look like his fire insects | strongest pairing with Blood Scent, so he comes second |
| **Night Agent** | Humans | A burglar | his theft is now the only way to own units of another pack: he shines at last |
| **Grease Monk** | Humans | A mechanic; three free rerolls find builders and oil | stronger with a smaller shop: maybe two rerolls |
| **Iron Sergeant** | Humans | Promotions | stronger too: his free unit is one of six and often the one he needs |
| **The Marshal** | Humans | Guns, Howitzer, Snap Mine and Bomber stand still | none |
| **Copy Vine** | Plants | A plant; gets the third of a kind cheaply, best for growers bought early | none |
| **The Architect** | Plants | Full rows early fit plants that should be in place early; frail long guns gain most from damage | watch him: he and the Duplicator were each the best of all in one of the last two runs of the lab |
| **Duplicator** | Plants | Merging two is worth most where the merged one keeps its growth, and twelve plots ask for few, good plants | watch him too |

Three, four and three: no pack lacks one. The next commander should be for Beasts or Plants. The shelved Shepherd (the dead fight for you) fits Beasts; the Dragon would need another hero, as his is a unit now. The shelved Gardener's rule (who stands still takes root) fits Plants.

`docs/rounds.md` says today that a commander is not to be tied to a faction. That sentence goes when the switch comes.

## 5. New units

**None are needed.** One in reserve, if playing shows that Blood Scent starts too late:

| Name | Pack, tier | Job | Look | Why nothing on the shelf does it |
|---|---|---|---|---|
| *Fatling* | Beasts 2, light | Hardly fights. When it dies, allies round it are healed | A round, bristly piglet with a swollen, glowing belly | Our dying units all hurt the enemy; none gives its own side anything for it |

On the shelf in reserve, and good in rounds: Prowler, Harpooner, Fuse Sister, Sage (Humans); Spiked Rhino, Rot Bear (Beasts); Discord Lily, Sun Bulb (Plants). If the Humans' front proves too thin, the Prowler or the Harpooner goes in first.

## 6. The order of work

1. **The smallest version to play.** Beasts for Brood Matron and Old Mole; the other eight keep the shared shop of 55. It has 27 units: the 17 of today, nine from the shelf that need no code (Dart Wasp, Longneck, *Howler*, Whip Worm, Plague Grub, Pack Alpha, Sky Eagle, Gobbler, Dragon) and the Titan. To build: the shop by commander, Blood Scent, the Titan. Opponents are the armies there are now.
   You play it for these questions: do you notice Blood Scent without reading about it? Does the Titan feel like a finish? Do you lean on it in about every second run, not in every one? Is a shop of 30 better to play than one of 55?
2. **Beasts complete:** Brood Egg, Flesh Tailor and Devourer, the Stoker, the limit on units, the fast copy, and one rough look in the lab for anything absurd.
3. **Humans.** Second because nearly all of it is data, and they are furthest behind today.
4. **Plants.** Last because Grows reaches into the shop, the saved armies and the look of a plot.
5. **The switch:** all commanders on their packs, the shared shop gone, new opponents.
6. **Only then balancing.** The first sum to look at is pack against pack, round by round: with today's units Plants beat Beasts nine times in ten in round 12.

Why Beasts first, and not Humans: the gimmick is the smallest to build and the easiest to feel in one fight, and the pack shows best what the shelf is good for. Today it is strong early and collapses late, just where its new units are.

## 7. Appendix

### Every shelved unit

I put every one of them, and the variants named below, into a fight of rounds, three houses of a kind beside a small mixed army, and looked at what it did. "Rust" is whether the port knows it (`screep-fight . ported` with the unit added to the houses). What a kit does "in its room" it does on the whole land here.

**Humans**

| Unit (`kind`) | Verdict | Why; what hangs on rooms or orders | Rust |
|---|---|---|---|
| Chemist (`chemist`) | fits, changed | glue gun is built at once on his own plot, 8 tiles behind the fight (`rebuild`); gets `oil` in its place | no |
| Welder (`welder`) | fits, changed | the same; without `rebuild` and with an `energy` cost it builds at the enemy | no |
| Mechanic (`mechanic`) | fits, changed | the same | no |
| Bombardier (`bombardier`) | fits, changed | the same; most useful of the four after it | no |
| Astronaut (`astronaut`) | does not fit | works like them, but a fourth gun of the same kind; reserve | no |
| Warden (`warden`) | fits | charges and raises his wall by himself | yes |
| Sage (`sage`) | fits, reserve | shields those near him by himself | no |
| War Engine (`war_engine`) | fits, changed | aura and rockets work; `tend` for guns is new on him | yes, `tend` no |
| Hauler (`hauler`) | does not fit | a transport: nobody boards without an order | yes |
| Tinkerer (`tinkerer`) | fits | aura only | yes |
| Battle Bus (`battle_bus`) | fits, changed | drives empty: boarding is an order. Riders from the start, and it has to count as a fighter | no |
| Prowler (`prowler`) | fits, reserve | shocks those round it when hit | no |
| Cook (`cook`) | does not fit | pot stands on his plot, like the guns; a third healer | no |
| Herald (`herald`) | fits | aura only | yes |
| Science Balloon (`science_balloon`) | fits, reserve | shields the most hurt; the Ambulance's place is taken | no |
| Harpooner (`harpooner`) | fits, reserve | hooks into crowds by himself | no |
| Fuse Sister (`fuse_sister`) | fits, reserve | her bombs work | no |
| The Fence (`fence`) | does not fit | pays chips; here no fight pays anything | no |
| Grease Monk, Night Agent, Iron Sergeant | do not fit | they fight well, but are commanders; the oil goes to the Chemist | no, no, yes |

**Beasts**

| Unit (`kind`) | Verdict | Why; what hangs on rooms or orders | Rust |
|---|---|---|---|
| Pack Alpha (`pack_alpha`) | fits | leaps and lifts by itself | yes |
| Sky Eagle (`eagle`) | fits | has rich art, though it was thought to have none | no |
| Dragon (`dragon`) | fits | cone and meteor work; weaker than as a hero | no |
| Titan (`titan`) | fits, changed | tunnelling to rooms means nothing here; waking is new | no |
| Gobbler (`gobbler`) | fits | fear works | no |
| Longneck (`longneck`) | fits | plain stats | yes |
| Whip Worm (`whip_worm`) | fits | latches and lashes by itself | no |
| Dart Wasp (`dart_wasp`) | fits | dives by itself, spreads over targets | no |
| Brood Egg (`brood_egg`) | fits, changed | never hatches: it waits for a numbered wave | no |
| Plague Grub (`plague_grub`) | fits | puts its cloud over those in melee | no |
| Tunnel Worm (`tunnel_worm`) | does not fit | links two rooms by order; cannot move | no |
| Devourer (`devourer`) | fits, changed | "swallows" and heals, but its victim lives on; its tricks are those of the zombies | no |
| Flesh Tailor (`flesh_tailor`) | fits, changed | works with enemy dead | no |
| Husk Shepherd (`husk_shepherd`) | does not fit | works, but adds up to eight bodies each, and is the hero of a shelved commander | no |
| Brood Matron, Old Mole | do not fit | commanders; his digging to rooms does nothing | no |

**Plants**

| Unit (`kind`) | Verdict | Why; what hangs on rooms or orders | Rust |
|---|---|---|---|
| Heartwood (`heartwood`) | fits, changed | cannot move, feeds within 8 tiles of its plot; with a speed it walks along | no |
| Nightshade (`nightshade`) | fits | unseen, leaps out when hurt | yes |
| Grave Bloom (`grave_bloom`) | fits, changed | raises anybody on the whole land, the cheapest too | no |
| Pitcher Pit (`pitcher_pit`) | does not fit | cannot move, needs the enemy's road past it | no |
| Gourd Roller (`gourd_roller`) | fits | rolls by itself; its speed of 1.5 slows the march of all | no |
| Glass Bud (`glass_bud`) | fits, changed | cannot move (`replant`); walking works | no |
| Hush Moss (`hush_moss`) | fits, changed | casts, but enemies hit on under the web: the same fight without it ends the same | no |
| Twinbud (`twinbud`), Bigbloom | fits, changed | two grow together in a fight by themselves; now between fights | no, yes |
| Ember Poppy (`ember_poppy`) | fits, changed | works, but while a mark is out the whole side aims by the old rules | no |
| Recall Lotus (`recall_lotus`) | does not fit | calls allies from other rooms; never casts here | no |
| Discord Lily (`discord_lily`) | fits, reserve | enemies do hit each other | no |
| Root Smith (`root_smith`) | fits, changed | his briar guns work well; they go, the tending of plants is new | no |
| Blight Lord (`blight_lord`) | fits, changed | may take a life every second without end | no |
| Copy Vine (`copyvine`) | does not fit | a commander; copies nobody without an order | no |

**Specials** (none is planned: they have a look of their own and belong to no pack). Hero Egg, Keystone, Lodestone and Fate Die need rooms, rounds or orders. Duplicator and Whetstone work once and are gone. Scapegoat and Last Bell work.

**Variants** (64). Any can be a unit of its own, as Marksman and Thunderer are. Used: Spotter (`spotter`), Alpha Wolf (`hound`), Ironthorn (`ironthorn`), Longthorn (`longthorn`); the port knows all but Ironthorn (its taunt). Tried and fit for the reserve: Swift Wolf, Rot Bear, Spiked Rhino, Iron Rhino, Great Toad, Igniter, Night Bat, Burst Nest; Berserker, Combat Medic, Saint, Command Car, Lineman, Demolisher, Outrider, Incinerator; Sun Bulb, Stone Bulb. Those of the Chemist, Welder, Mechanic, Astronaut and Bombardier that make a gun last "all round" mean nothing here. The rest are the same unit with other numbers.

So of the 35 from the shelf the port knows 10: Spotter, Herald, Tinkerer, Warden, War Engine (without `tend`), Longneck, Alpha Wolf, Pack Alpha, Longthorn, Nightshade.

### Where the packs stand today

Measured with the port on the rules of `0d814ed`: the lab's best plans shop with only one pack's present units on offer, and fight armies out of the shared shop. The plans were made for the shared shop, so these are rough, about 120 fights a cell, give or take 9 points.

| Wins against | Round 3 | 6 | 9 | 12 |
|---|---|---|---|---|
| Humans, against the shared shop | 48% | 37% | 35% | 39% |
| Beasts, against the shared shop | 56% | 48% | 26% | 32% |
| Plants, against the shared shop | 37% | 57% | 64% | 68% |
| Any six a tier, against the shared shop | 52% | 48% | 53% | 54% |
| Beasts against Plants | 67% | 41% | 21% | 9% |
| Plants against Humans | 25% | 68% | 67% | 75% |
| Humans against Beasts | 33% | 46% | 44% | 53% |

A smaller shop as such changes little; which units are in it changes everything. In round 11, with 30 kinds instead of 55: 5.0 instead of 3.8 units of level 2, 13.6 instead of 14.4 kinds, armies of the same size.

### What others do

- **Super Auto Pets:** 252 pets in all; Turtle has 58 to 60, Golden about 62, Star 56, Puppy 46 of its own and ten borrowed. That is about ten to each of six tiers (the last is from memory). The Golden Pack's trumpets are gained and spent by a few pets of nearly every tier (Pied Tamarin 1, Black Necked Stilt 2, Surgeon Fish 3, Saiga Antelope 4, Highland Cow and Wildebeest 6), and what is left becomes the Golden Retriever when the team has fainted. Puppy has toys and plain buffs, Star has strawberries and is held to be the hardest. The makers noted that food teams dealt too little with the opponent: why Grows has limits and lives in the fight as well.
- **Hearthstone Battlegrounds:** five of six types in a game, since all at once would thin out every strategy; heroes tied to a missing type sit out; some minions have no type.
- **Teamfight Tactics:** counters are built into a set, so that a strong line-up still has an answer.
- Sources, read through a search tool's extracts, as the pages themselves were out of reach: [pets](https://superautopets.fandom.com/wiki/Pets), [which pack](https://superautopets.wiki.gg/wiki/Which_Pack_Should_I_Buy%3F), [Stilt](https://superautopets.wiki.gg/wiki/Black_Necked_Stilt), [0.27](https://superautopets.wiki.gg/wiki/Version_0.27), [minion pools](https://outof.games/hearthstone/1432-hearthstones-battlegrounds-implements-shifting-minion-pools), [set learnings](https://teamfighttactics.leagueoflegends.com/en-au/news/dev/dev-tft-rise-of-the-elements-learnings/).

## 8. A pack for every hero

Since version 20 every hero has a pack of his own again, drawn up round his rule ([rounds.md](rounds.md#heroes-and-their-packs)). What each is for, and who is only his among those of his faction. **Guests** are from other factions.

### Beasts: Blood Scent

- **Brood Matron: many small ones, twice.** 12 of 25 are light. Wolves, wasps and Puffers die for the scent and come again, with Howlers, Plague Grub and Flesh Tailor behind them; or Quillbacks and Glaive Bats behind Bears. The Brood Nest, back for her alone, ends it, or a Mammoth over all who bite. Guests: Nightshade, and the Brood Nest, which is in no pack. Only hers: Howler, Glaive Bat, Plague Grub, Gobbler, Brood Nest, Brood Moth.
- **Old Mole: giants behind the enemy.** Bears, Burrowers, Rhinos and Pack Alphas gain most from his back column, Drowsebells put the enemy to sleep first, and a Brood Hive or an egg back there hatches among his long guns. The Titan and the Blight Lord end it. In front stand Ironthorns, who draw the enemy's eyes. Guests: Ironthorn, Drowsebell, Warden, Blight Lord. No long guns of his own: he goes and gets theirs.
- **The Stoker: armor that gets up.** 24 of 26 are armored, from tier 1 on, where Beasts have few: Bramble Strider, Ironthorn, Sapper, Burstpod, Everoak. A wall that dies twice before Sappers and Bombers, or Beasts up close for the scent. Mammoth, Titan and Dragon end it. Guests: the five, Bomber, Ambulance, Warden: the most of all, as he came last without them.

### Plants: Grows

- **Copy Vine: one more of the same, every round.** Growers that are bought early and copied for 1 copper; a Snapper or a Gobbler that eats the copies; or the sky: Hush Moss, Snapvine, Bomber, Kite Bloom, Pollen Mother and Sky Eagle under the Canopy Ark. Guests: Snapper, Howler, Bomber, Ambulance, Gobbler, Sky Eagle.
- **The Architect: hard hitters in full lines.** Cheap ones fill a column by round 2 (Quillback, Raider, Twinbud), then long guns stand in rows behind Bulb Wards, Hush Moss and Heartwoods: Longthorn, Gourd Roller, Sun Reed, Howitzer. Storm Lotus and Ironbark end it. Guests: Raider, Quillback, Medic, Sapper, Howitzer.
- **Duplicator: high levels of what grows.** Six growers and the Elder Bloom, who lifts them, with Grave Blooms to raise them once more; or few and big: Everoak, Rover, Blight Lord, Mammoth, whose level 2 takes two. Guests: Ambulance, Rover, Mammoth.

### Humans: Builders

- **Night Agent: nobody sees him come.** The invisible ones of all three: Nightthorn, Burrower, Snap Mine, Gunship, Marksman, Nightshade, and the Canopy Ark, who hides the rest. Medic, Herald and Tinkerer make more of whatever he steals, and builders hold the front meanwhile. Guests: Nightthorn, Burrower, Nightshade, Canopy Ark.
- **Grease Monk: oil, fire and machines.** Pairs that have to be found, which is what his rerolls are for: the Chemist and whoever sets his oil alight (Welder, Flamer, Buggy, Gunship, Howitzer, Sun Reed, Dragon), or guns and the War Engine. Guests: Burstpod, Sun Reed, Dragon.
- **Iron Sergeant: infantry that is promoted.** Guards, Conscripts, Archers and Thornblades, many cheap kinds that level soon, with Medic, Herald and Tinkerer to train them and Howlers beside them. The Battle Bus ends it. Slow to start and strong late. Guests: Thornblade, Howler, Ironthorn, Gobbler.
- **The Marshal: a line that does not move.** Who shoots from where he stands: Sappers, Longthorns, Arbalests, Bombers, Howitzers, Marksmen, Drop Beacons, behind Snappers that dig in and barricades. Storm Lotus, War Engine or Skyhawk end it. Guests: Snapper, Longthorn, Burstpod, Sun Reed, Storm Lotus.

**In no pack at all:** Longneck, Root Smith and Sporecaller.

How strong they are, and what is off: [balance/2026-12-29-heroes.md](balance/2026-12-29-heroes.md).
