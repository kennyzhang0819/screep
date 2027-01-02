# One unit for every StarCraft II unit

Every army unit of StarCraft II has one of ours with the same gimmick. Names, looks and numbers are our own and a gimmick may be tuned (a faster cooldown, say), but what makes the unit itself stays. `roles.md` has the older units; this page has the ones added to complete the set, and the parts of the engine they use. What the casters can do has grown since: see [their abilities](#the-casters-abilities).

## Where things live

- `data/squad/packs/<pack>.json`: stats. `sim/squad.gd`: what several packs share. `sim/kit_<pack>.gd`: abilities and traits only one pack has, called through hooks: `can_use`, `use`, `tick`, `attack`, `landed`, `zone`.
- `tests/kits/<pack>.gd`: a test of every gimmick, run by `squad_check.gd -- part=kits`.
- Art modules in `tools/pixel/rich/`: `humans_new`, `humans_air`, `beasts_new`, `beasts_air`, `plants_new`, `plants_air`, and `icons_new` for ability icons. Attack looks in `view/looks/<module>.gd`.

## Abilities, and moving them between units

A unit has one ability (`ability`, a dictionary) or up to three or so (`abilities`, a list of the same dictionaries, in the order of their squares on the card; the first is its `ability` too, for the squad run and for Q). Each entry is whole in itself: its `name` says what it does, the rest are its numbers. When to cast it and at whom, its words, its icon and its effects all go by the entry, never by the kind, pack or weight of who has it or by whether he flies. So any unit may have any of them.

**To move one,** cut its line out of one unit in `data/squad/packs/*.json` and paste it into the list of another. To give the Bile Toad the Sporecap's Mind Leash:

```json
"sporecap": {..., "abilities": [
  {"name": "fungus", ...},
  {"name": "sprout", ...}
]},
"toad": {..., "abilities": [
  {"name": "leash", "aim": true, "reach": 8.0, "time": 7.0, "energy": 75, "cd": 1.0}
]}
```

- A unit that already has an `ability` gets a list with both: `"abilities": [{the old one}, {the new one}]`, and loses the `ability` key. A path (`variants`) with a list has only that; one with `ability` replaces the list of its base.
- Damage, healing and shields of an ability go up with its caster's level and with the `might` of his house, so an ability that moves to a unit of another `might` hits as much harder or softer. Times, areas and energy stay.
- Its texts are in `data/rounds/texts.json`: the text of the spell moves along to the new unit's `tips`, and `says` of both tells what they do now. A unit that is lent one for a test is told the text of whoever has it (`Texts.spell`).
- The tests need nothing: those about one caster first put every ability back where it was (`tests/home.gd`), with the numbers of the packs. Only a card with too much text fails, and says whose `says` to shorten.
- `tests/rounds_check.gd` (`check_dealt`) lends every ability of a caster to a Guard and to a Glaive Bat, and `tools/rust/check.py` deals all of them out anew at random in some of its copies, for both the scripts and the port.
- In a lab's change file a list goes by names: `{"units": {"sporecap": {"abilities": {"leash": {"time": 6}}}}}`.

**What they share.** All abilities of a unit are paid out of its one energy bar (`D.ENERGY`: 75 at first, 100 at most, 4 a second), each with an `energy` cost; those without one have only their cooldown `cd`, and each has its own (`u.ab` for the first, `u.waits` for the others).

**Which one it casts** (`_cast` in `sim/mission_auto.gd`): every ability that could go off now is worth something, by what the enemies in it cost their owner and how much of them it takes out of the fight, over its energy (`advise` and `worth` in `sim/kit_casters.gd`; 1 is an average enemy gone for 50 energy). The best one goes off if it is worth BAR. With every look at which there was something, but nothing good enough, that falls by EASE down to FLOOR, so a caster waits about three seconds for a crowd and then takes what there is. An ability that is alone on its unit and is not one of the casters' (`PLANNED`) goes off as soon as there is somebody for it. An ability is worth nothing against whom one of the same already covers, so several casters spread theirs. Whoever is stunned, lifted or shut off cannot cast.

**A new ability** needs: `use` in a kit (and `zone` if it lasts), its place in `PLANNED` with its worth, or a line in `_aim`; the same in `rust/sim/src/casters.rs`; its name in `view/words.gd`, its text in `data/rounds/texts.json`, an icon in `tools/pixel/rich/icons_new.py` and its look in `view/extras/casters.gd`; a line in `check_dealt`.

### Spells

As in StarCraft II, **damage of an ability is a spell and is dealt in full**, whoever has the ability: no armor and nothing that takes a share off a blow counts (`aura_cut`, The Marshal's `dig_in`, a Plague Grub's cloud, `brace`, a Scapegoat, armor of buildings), nor does stealth. Whatever else an ability does works on undetected units too, aimed at one body or over an area, with damage or without. Shields and barriers still take it first, and what raises damage still does (`expose`, mirages, bonuses). Less armor than none (`corrode`) means nothing to it.

- **In the code** it is the last argument of `_hurt_bug` and `_hurt_squad`. A zone that an ability leaves to `_blow` or `napalm` has `"spell": true`. In Rust: `strike` and `Zone::spell`. So the rule goes along with an ability to any other unit.
- **An attack is none,** nor are guns that are set down, bites, and what bursts on death. One in the data is with `"spell": true` on the stats it is fired with: the Snap Mine's, whose source (the Widow Mine) deals spell damage. The bomb a Raider throws now and then (`toss`, the Reaper's KD8 Charge) is an ability too.
- **Not hit at all:** riders in a bus, sleepers and those on their way up (`wakes`), whoever is in the other side's `taken`, and flyers by what hits only the ground.
- The tooltip says it by itself for an ability of a list (`Words.pierces`); the `desc` of a unit with a single one says it in words.

### The casters' abilities

| `name` | Players read | What it does | Fields |
|---|---|---|---|
| `fungus` | Root Rot | roots and hurts all in a circle | `radius`, `dmg` over `time` |
| `leash` | Mind Leash | takes an enemy over for a while; the caster stands and does nothing else | `time` |
| `sprout` | Spore Brood | young come up just short of the nearest enemy | `sows` (whom), `n`, `life` |
| `nuke` | Doomfall | a great blast after a wait | `radius`, `dmg`, `fuse` |
| `deadeye` | Deadeye | one great hit after an aim; lost if the caster is stopped or loses `nerve` of his health meanwhile | `dmg`, `charge`, `nerve` |
| `blackout` | Blackout | takes shields, barriers and energy in a circle | `radius`, `soak`, `drain`, `fuse` |
| `storm` | Rot Rain | hurts all in a circle; does not add up | `radius`, `dmg` over `time` |
| `backfire` | Backfire | burns all energy of one caster, `dmg` for each point | `dmg` |
| `abduct` | Tongue Snare | pulls one enemy to the caster and dazes him; goes for long guns and support | `stun` |
| `haze` | Choking Haze | whoever stands in it reaches no farther than `range`; flyers are above it | `radius`, `range`, `time` |
| `cling` | Clinging Swarm | sticks to a flyer and hurts all flyers round him, and stays where he falls; does not add up | `radius`, `dmg` over `time` |
| `build` | Set Turret | sets down a gun, a barricade or a repair post | `turret`, `life`, `max` |
| `lull` | Slumber Chime | all in a circle sleep until they are hurt | `radius`, `time` |
| `jam` | Shutdown | one armored unit neither moves, attacks nor casts, nor sends anybody out | `time` |
| `corrode` | Rust Rocket | less armor for all in a circle; below 0 every hit does more | `radius`, `armor`, `time`, `fuse` |
| `rampart` | Thorn Wall | a wall in the enemy's way | `len`, `hp`, `time` |
| `mirage` | Mirage | copies of an ally that do no damage | `n`, `hp` (share), `more` (times the damage they take), `time` |
| `stasis` | Frost Trap | a trap that freezes who walks into it | `radius`, `time`, `arm`, `max` |
| `reveal` | Spotlight | enemies in a circle take more damage and cannot hide | `radius`, `more`, `time` |

All have `reach`, `energy` and `cd`. How they end:

- **Mind Leash:** the body that is taken waits in the other side's `taken`; a unit of ours with its health, shield, energy and mode stands in for it (`_take`, `_hold`). When the time is up, or the captor dies or is stunned, or nobody else is left over there, the body stands where its double stood, as hurt as that is. If the double falls, the body has fallen, and leaves the Stoker his shell. While it is away it counts for its own side: in the clock's reckoning, and as somebody who is left. Young, mirages and the last unit of a side cannot be taken.
- **Mirages** have the stats of `D.sham`: a body and a weapon, nothing else. Enemies fear them like the real ones. They count for nobody: a side with nothing but mirages has lost.
- What is laid on an enemy is seconds on its stand-in (`FADES` in `sim/mission.gd`: `jam`, `blind`, `rend_t`, `spotted`, `fetched`), and is gone with whoever has it.
- A cast that lasts keeps its caster still (`busy_to`), renewed tick by tick by its zone.

## Shared engine parts

- `hidden` is stealth: attacks do `D.STEALTH` less to it while it is undetected ([rounds.md](../rounds.md)); `u.veil` seconds of the same, given by a cloak or canopy. `sim.hidden(u)` says whether it has stealth now, `sim.undetected(u)` whether nobody detects it either. In a match its stand-in has `dim`.
- `under` in a mode's `passive`: dug in below the floor. Allies and bugs walk over it; it touches nothing.
- `mingle` trait: walks among the bugs as one of them, who leave it alone (`ignored`, as is a Pitcher Pit, or they would bite it from its rim; in a match both are attacked like any other), and touches nothing, above ground (`untouched` covers both).
- A unit with `burst` and `charge` rolls (`rolling`): on its way it slips between its friends. A `death` blast may have a `bonus` by weight.
- A shot carries `by`, the id of the unit that fired it.
- `D.rests(kind)`: its mode is for resting, so the scripted players do not start a wave in it.
- A mode's `set` may change `air`: the unit takes off or lands.
- A mode with `circle` {reach, radius}: `set_mode(id, true, at)` places the circle, kept in `u.mark`. With `circle` {radius} in `set` too, the unit fires only at bugs inside it.
- Role `beam`: a steady ray, `dmg` a second, at one bug (`u.beam` its id, `u.firing`). `ramp` {step, max}: `u.heat` grows by `step` a second up to `max` while it stays on the same bug.
- `warp` {radius} trait: troops for the area below it arrive under the unit instead of in the middle of it (`landing`): bought, rolled or summoned, in battle too.
- `stride` trait: a ground unit that walks over rock, ledges and bodies, into any area (`footing`); its area is the floor it last stood over, it comes to rest only on an area's floor, and others pass under it. Only another who strides holds it up: in a round it goes round him where he stands and fights.
- `leads` trait: presses on toward whom it strikes until 2 tiles off, walks at its own speed while its army marches in step, and is drawn above all others on the ground. For a boss.
- `door` {cut, front} trait: takes `cut` less from single shots from the front (`stopped` in `sim/clash_side.gd`). `front` is the cosine of how far to the side it reaches.
- `sprout` with `behind`: throws to whoever stands farthest back.
- `twin` {kind, time, hp}: `time` seconds after it falls it gets up with that share of its health, if one of `kind` stands then. `next` {kind, time}: leaves that form of itself where it falls. `parts` [{kind, at: [ahead, aside]}]: units with the trait `part` that hang on it; while one lives nothing can be done to the body. All in `sim/kit_bosses.gd`, for rounds only.
- `like` of a unit: all of another's entry, with what this one says laid over it as a variant's is ([enemy-design.md](../enemy-design.md)).
- `renews` trait: once, at this share of its health, the shields of all of its side are full again ([enemy-design.md](../enemy-design.md)).
- `lands` of a `quake` or `nova`: seconds from the cast to the blow, at the place where it stood as it began. A stun does not stop it.
- `fissure`, `spiral`, `lobs`, `swathe`: what bosses do from far off, in `sim/kit_wrath.gd` ([enemy-design.md](../enemy-design.md)).
- `unbowed` trait: not turned, not eaten whole, not raised again. For bosses.
- `sight` {radius, more} trait: bugs within the radius are `expose`d, and in a match those with stealth are detected.
- `double`: two shots at one bug each time it fires.
- `hits`: `"ground"` on an ability (Earthshake, Rolling Sun) keeps it off flyers, as on a unit.
- On bugs: `expose(b, more, time)` (every hit on it does `more` extra; `b.expose`, `b.expose_t`), `b.pin` seconds rooted but still biting, `b.lift` seconds held in the air (helpless, melee cannot reach it), `fling(b, to)` throws it (event `fling` {pos, to, id, kind}).
- Events for the view: `cast` {ability, pos, from, id, kind} for every ability, `mode`, `boom` {pos, radius, kind}, `line` {pos, to, width, kind}, `hatch`.

## Humans (Terran)

| Kind | Name | Source | Weight, size (n) | Gimmick that must hold | Data |
|---|---|---|---|---|---|
| `raider` | Raider | Reaper | light, 18 | Jet pack: Q leaps over walls and ledges. Lobs a small charge by itself that throws bugs back. Heals fast when it has not been hit for a while | ability `hop`; passive `toss` {every, range, radius, dmg, push}, `rest_regen` {hp, after} |
| `snapmine` | Snap Mine | Widow Mine | light, 24 | Harmless until burrowed (E). Burrowed: unseen, `under`, allies walk over it; one huge guided missile with splash, then a long reload | mode `burrow`, set role ranged, big `dmg`, `splash`, low `rate`, range 6, passive `hidden`, `under` |
| `hacker` | Hacker | Raven | light, 24, air | Unarmed flying machine. Q drops an auto-gun that shoots for a while, for energy | ability `build` with turret `autogun`, `energy`; new turret `autogun` in `D.TURRETS` (single target gun) |
| `ambulance` | Ambulance | Medivac | heavy, 34, air | Flies, carries ground troops AND heals the hurt one near it | role `heal`, `carry` |
| `skyhawk` | Skyhawk | Viking | heavy, 30 | E changes form. In the air: slow, very long-range twin missiles, made for heavy targets. Landed: a walker with a fast short gun against light | starts `air`; mode `land` set {air false, ...} |
| `bomber` | Bomber | Liberator | heavy, 34, air | In the air a light splash gun. E: deploys on a circle you pick and hits only what is inside it, extremely hard, one bug at a time | mode `defend` with `circle` |
| `chopper` | Gunship | Banshee | light, 24, air | Rocket volleys at the ground. Q cloaks it while energy lasts | ability `cloak` (`u.veil`, `drain` energy a second, casting again ends it) |
| `cruiser` | Cruiser | Battlecruiser | heavy, 48, air | Slow, huge, armoured, a stream of small lasers. Q: one colossal shot at one bug after a charge-up | ability `yamato` {aim, reach, charge, dmg, energy}; zone kind `yamato` {t, target, from, pos} while charging |

Also: `marksman` (Ghost) gets Q `nuke`: a marked spot, a long wait, an enormous blast (zone kind `nuke` {t, radius, fuse}).

More fields and events of this pack:

- Passive `salvo` (chopper 3, skyhawk in the air 2): shots per attack, each doing the full `dmg`, landing one after another.
- `build` with `max`: how many of its own guns may stand at once (a turret's `owner` is its builder's id).
- `u.cloaked` while a cloak is on; `drain` is the net loss of energy a second. Event `uncloak` {id, kind, pos} when it ends.
- A raider's charge is a shot with `toss` (lobbed); event `toss` {id, kind, pos, to} when it is thrown, then `boom` and a `fling` for each bug.
- Zone `yamato` also has `owner`, `radius`, `charge` (its whole length). At the end: event `yamato` {id, kind, pos, to} and a fast shot of kind `cruiser` with `yamato` true, then `boom` of kind `yamato`.
- A flying human belongs to the area it is over; a skyhawk lands in the area nearest it.

## Beasts (Zerg)

| Kind | Name | Source | Weight, size | Gimmick | Data |
|---|---|---|---|---|---|
| `puffer` | Puffer | Baneling | light, 16 | Cheap roller. When bugs come near it rolls out by itself and bursts on contact: acid splash, strong against light. Bursts when killed too | `charge` with long range, `burst`, `death` |
| `sporecap` | Sporecap | Infestor | heavy, 26 | No attack. Q: a fungal burst that roots every bug in it to the spot and hurts it over time | ability `fungus` {aim, radius, reach, dmg, time, energy}; zone kind `fungus`, `b.pin` |
| `gazer` | Gazer | Overseer | heavy, 26, air | Unarmed eye that sees: bugs near it are `expose`d. Q: sends out a changeling the bugs take for their own; it walks among them and exposes the ones round it | `carry`; passive `sight` {radius, more}; ability `changeling` {kind, life, energy} |
| `changeling` | Changeling | Changeling | light, 16, `hatch` | Looks almost like a zombie. Never attacked, never attacks | `hidden`, `mingle`, `sight`, dmg 0 |
| `moth` | Brood Moth | Brood Lord | heavy, 44, air | Slow siege flyer with very long range; every shot is a live moth larva that lands and fights on | passive `sow` {kind, life, max}, done in `landed` |
| `mothling` | Mothling | Broodling | light, 14, `hatch` | Tiny, seconds to live | |
| `blightwing` | Blightwing | Corruptor | heavy, 32, air | Tough flyer that spits at heavy targets; what it hits is corrupted and takes more from everyone | passive `corrupt` {more, time} |
| `mosquito` | Bloodsucker | Viper | heavy, 32, air | Q: abduct: a long tongue yanks one bug, however heavy, out of the crowd to the spot below it. Drinks from a nearby ally of yours to refill energy when low | ability `abduct` {aim, reach, energy}; passive `consume` {below, hp, energy, every, reach}; event `consume` {pos, to} |

Also: `nurse` (Queen) gets a sting when nobody in reach needs healing (passive `sting` {dmg, rate, range}; its shot has the kind of its nurse); `snapper` (Roach) gets mode `burrow`: unseen, `under`, heals very fast, does not fight; `croc` (Lurker) burrowed gets `under`.

## Plants (Protoss)

| Kind | Name | Source | Weight, size | Gimmick | Data |
|---|---|---|---|---|---|
| `glaive_fern` | Glaive Fern | Adept | light, 20 | Strong against light. Q: sends a shade to a spot; after a few seconds she is where the shade is | ability `shade` {aim, reach, time, cd}; `u.shade` {pos, from, to, t, time}, absent when there is none; event `shade` {pos, to, id, kind} as she arrives |
| `sun_reed` | Sun Reed | Colossus | heavy, 44 | Very tall and thin-legged: walks over rock, ledges and other bodies (`stride`). Beams sweep sideways, burning a wide row of light bugs | passive `stride`; top-level `sweep` {half, width}; event `sweep` {pos, a, b, id, kind} |
| `burstpod` | Burstpod | Disruptor | heavy, 26 | No attack. Q: a ball of light rolls out to a spot and goes off with a massive blast | ability `nova_ball` {aim, reach, radius, dmg, speed, cd}; zone kind `nova_ball` {pos, to, t}, ends in a `boom` of its kind; rock stops it early |
| `nightthorn` | Nightthorn | Dark Templar | light, 20 | Always unseen; very slow, enormous single cuts. Q: a short blink | `hidden`, ability `hop` |
| `watchpod` | Watchpod | Observer | light, 14, air | Tiny, unseen, unarmed; bugs in its sight are exposed. E: stands still and sees much farther | `hidden`, `sight`, mode `watch` |
| `kite_bloom` | Kite Bloom | Phoenix | light, 22, air | Very fast flyer with double shots. Q: lifts one bug off the ground, helpless, as long as it holds the beam; it does nothing else meanwhile | `double`; ability `lift` {aim, reach, time, energy, drain}: `drain` energy a second while it holds; `u.holding` the bug's id, -1 or absent when none |
| `dew_lens` | Dew Lens | Void Ray | heavy, 32, air | Beam that burns hotter the longer it stays on one target. Q: aligns: much more against heavy for a while | role `beam`, `ramp`; ability `align` {time, more, cd}; `u.aligned` seconds left |
| `snapvine` | Snapvine | Oracle | heavy, 28, air | Fast flyer, close beam that shreds light bugs. Q: a stasis trap: the first bugs to touch it freeze, with everything round them | role `beam`; ability `stasis` {aim, reach, radius, time, arm, max, energy}: ready after `arm` seconds, `max` lying at once; zone kind `stasis` {armed}, ends in a `boom` of its kind; frozen bugs get `b.stasis` seconds and `b.stun` |
| `seed_gate` | Seed Gate | Warp Prism | heavy, 34, air | Flying transport. E: opens a field: troops you buy or roll for that area arrive under it, even in battle | `carry`; mode `phase` set passive `warp` {radius} |
| `storm_lotus` | Storm Lotus | Tempest | heavy, 44, air | The longest reach of all, a slow heavy ball of lightning, made for heavy targets | plain stats, range 13 or more |
| `canopy_ark` | Canopy Ark | Mothership | heavy, 60, air, great hero (tier 1) | Allies under its canopy are unseen (never itself). Q: a time field where bugs crawl | passive `canopy` {radius} (sets `veil`); ability `timewarp` {aim, reach, radius, slow, time, energy}; zone kind `timewarp` |

Also: `pollen_mother` (Carrier) becomes a true carrier: no gun of its own; passive `drones` {n, dmg, rate, rebuild, reach, speed, life}, each a small body in `u.drones` ({pos, target, cd, aim, life}) that flies out, shoots and comes back, and is replaced over time (`life` seconds in the field, a new one every `rebuild`). Its shots are `shoot` events with `drone` true, from where the drone is.

## How they fight here

Units take orders in battle. Some also move by themselves through a trait (a rolling Puffer, drones, young); a move order overrides the roll and makes a Kite Bloom drop what it holds. A mode roots its unit unless it `walks`, as a landed Skyhawk does. Anti-air became "against heavy", from before there were ghouls, and, with no cloaked bugs, detection became "sight": bugs that are seen take more damage.

## The second batch: 30 units and the Specials

What each does is in its `desc` and in docs/next-ideas.md. Files come in groups: `humans_more` (troops), `humans_heroes`, the same for beasts and plants, and `specials`, `specials_more`. A group has `data/squad/packs/<pack>.<more|heroes>.json` (merged into its pack by the part of the name before the first dot; `words` in it holds the names and texts of its abilities and traits), `sim/kit_<group>.gd`, `view/extras/<group>.gd`, `view/looks/<group>.gd`, `tools/pixel/rich/<group>.py` and `tests/kits/<group>.gd` (`-- part=kits kit=<group>` runs one alone).

**Specials** are a fourth pack of no faction: no ship takes them, and they have their own colours (`marble`, `marble_dark`, `gold`, `opal`).

Parts of the engine they brought:

- Hooks of the kits in `Squad.MORE`, on top of the older ones: `spelled` (a bug with `b.spell`), `soften` (a bite before armor), `felled` (a bug's death), `fallen` (a unit's death, true if it lives on), `dues` (chips as the round ends), `advise` (where the scripted player casts). Its order matters: Squad calls some entries by index.
- `u.boon` {dmg, rate, speed as shares; armor, range, hp flat}, for the unit's life. `u.size` scales its drawing. `u.form`: a stats dictionary it has in place of its own for now. `u.look`: another set of sprites it wears.
- `t.haste`: a turret's extra fire rate. A turret with `heal` mends instead of shooting (`stew`, the Cook's pot).
- `sim.blocks`: cells walled off for the whole run by a Keystone; `_route()` works out all paths again.
- `sim.nursery`: Hero Eggs that lived through the round; `_open_round` hatches them. `too_late(kind)`: an egg is neither sold nor rolled in the last round.
- `sim.embers`: bugs marked by an Ember Poppy, reached from farther by shooters of its room (`ember_reach`).
- `Squad.ALLIED`: abilities of `SINGLE` that take one of ours.
- `under` as a plain trait: lies in the floor without a mode (Pitcher Pit). `replant`: a rooted troop that a move order sets down elsewhere before the round.
- A ground transport (`carry` without `air`, the Battle Bus) stays in its room; with `ports` its riders fight from it.
- `"fire": true` on the stats of a unit or a gun makes its attack light oil.
- `view/extras` files may also have `aim(ci, u, a, p)`, to draw an ability being aimed themselves.

| Kind | Name | Pack | Weight, size | Abilities and traits |
|---|---|---|---|---|
| `conscript` | Conscript | humans | light, 18 | plain stats |
| `battle_bus` | Battle Bus | humans | heavy, 40 | `ports`, `crew`, `aura` |
| `prowler` | Prowler | humans | light, 22 | `jolt` |
| `cook` | Cook | humans | light, 20 | Q `build` |
| `herald` | Herald | humans | light, 22 | `aura` |
| `science_balloon` | Science Balloon | humans | heavy, 30 | `mantle` |
| `grease_monk` | Grease Monk | humans | light, 20 | Q `oil` with a `spark` |
| `harpooner` | Harpooner | humans | heavy, 26 | Q `harpoon` |
| `fuse_sister` | Fuse Sister | humans | light, 20 | Q `fuse_bomb` |
| `fence` | The Fence | humans | light, 20 | `dues` |
| `longneck` | Longneck | beasts | light, 24 | plain stats |
| `whip_worm` | Whip Worm | beasts | heavy, 28 | E `latch` |
| `dart_wasp` | Dart Wasp | beasts | light, 14 | `dive`, `charge` |
| `brood_egg` | Brood Egg | beasts | heavy, 24 | `egg` |
| `plague_grub` | Plague Grub | beasts | light, 20 | Q `murk` |
| `tunnel_worm` | Tunnel Worm | beasts | heavy, 34 | Q `bore`, `maw` |
| `devourer` | Devourer | beasts | heavy, 28 | Q `devour` |
| `flesh_tailor` | Flesh Tailor | beasts | light, 20 | Q `sew`, `scraps` |
| `husk_shepherd` | Husk Shepherd | beasts | light, 22 | `herd` |
| `brood_matron` | Brood Matron | beasts | heavy, 40 | Q `toss_young`, `frenzy` |
| `pitcher_pit` | Pitcher Pit | plants | heavy, 30 | `hidden`, `under`, `replant`, `gulp` |
| `gourd_roller` | Gourd Roller | plants | heavy, 30 | `gourd` |
| `glass_bud` | Glass Bud | plants | heavy, 24 | `link` |
| `hush_moss` | Hush Moss | plants | light, 22 | Q `hush` |
| `twinbud` | Twinbud | plants | light, 18 | plain stats; turns into the next in rounds |
| `bigbloom` | Bigbloom | plants | heavy, 28 | plain stats |
| `ember_poppy` | Ember Poppy | plants | light, 18 | `ember` |
| `recall_lotus` | Recall Lotus | plants | heavy, 28 | Q `recall` |
| `discord_lily` | Discord Lily | plants | light, 22 | Q `discord` |
| `root_smith` | Root Smith | plants | heavy, 26 | `nurtures` |
| `blight_lord` | Blight Lord | plants | heavy, 34 | `court`, `usurp` |
| `hero_egg` | Hero Egg | specials | heavy, 24 | `incubate` |
| `duplicator` | Duplicator | specials | light, 20 | Q `duplicate` |
| `keystone` | Keystone | specials | heavy, 24 | Q `wall_in` |
| `whetstone` | Whetstone | specials | light, 18 | Q `hone` |
| `scapegoat` | Scapegoat | specials | heavy, 24 | `scapegoat` |
| `last_bell` | Last Bell | specials | heavy, 26 | Q `last_toll` |
| `lodestone` | Lodestone | specials | heavy, 26 | `lodestone` |
| `fate_die` | Fate Die | specials | light, 18 | `fate` |

Since the Plants pack ([rounds.md](../rounds.md#the-plants-pack)) some of them are not as they were in the squad run:

- **Glass Bud and Heartwood walk** along with the army. `replant` is still there, for the Pitcher Pit.
- **Twinbud** turns into a Bigbloom between fights. Its ability `twine`, and the Root Smith's `build` of a `briar` and his `tend`, work as ever, but nobody has them now; the tests lend them.
- **Root Smith** has `nurtures`, which does nothing in a fight.
- **Hush Moss** (`hush`): nobody on the ground under the web attacks (`_attack` in `sim/mission.gd`). They can still move and cast.
- **Ember Poppy** (`ember`): whoever has nobody in his own reach shoots at the marked enemy from up to `more` tiles farther, instead of walking. All others aim as if there were no mark (`_unit_target` in `sim/clash_side.gd`). Guns and walls are not marked.
- **Ironthorn** (`taunt`): whoever it pulls goes for it, if it can hit it, and else aims as ever.
- **Blight Lord** (`usurp`): `most` lives, then he dies.
- **Grave Bloom** (`revive`): with `ripe` only for those full grown.

**In rounds** ([rounds.md](../rounds.md#packs)) some of them do it otherwise, told by `"rival" in sim`: an egg hatches by the pack of its commander (`hatch_out` in `sim/clash_side.gd`), a Flesh Tailor gathers from her own dead (`gather`), a Devourer eats the other side's body and copies nothing, and Dart Wasps take anybody once there is nobody left to dive at. `wakes` {at, later} (Titan) is a trait only rounds know: he sleeps under the land until so much of the army is gone.

**The later Beasts in rounds** ([rounds.md](../rounds.md#the-later-beasts)): `feasts`, `breeds`, `drags`, `stalks`, `lays` with `walks`, and a `leash` that is `spent`. `sim/kit_beasts_wild.gd` has them; `after` there is called once a tick by `sim/clash_side.gd` with who has died on either side.

**The later Humans in rounds** ([rounds.md](../rounds.md#the-later-humans)): `building` and `shelter` (`sim/kit_humans_fort.gd`), `heals` with a weight and `repairs` (`_heal` in `sim/squad.gd`), and mines laid `ahead` (`mine_spot`). Blood price (`pays`, `twice`, `rage`, `rushes`, `swathes`, `tithe`, `stands`, and `heeds` of a `jolt`) is in `sim/kit_humans_blood.gd`, which a side asks through `_bleed` and `_again`. What ranks do in a fight (`drilled`, `honors`, `hails`, `rank` of a spell, `best` of a crew) is in `sim/kit_humans_ranks.gd`.

**The later Plants in rounds** ([rounds.md](../rounds.md#the-later-plants)): `dew`, `gleam`, `grove` and the ability `tangle`, all in `sim/kit_plants_bonds.gd`, and poison (`venom`, `seeds`, `reaps`, `bursts`) in `sim/kit_plants_venom.gd`, which a side asks through `_poison`, `_envenom` and `_cured`. What others take of a hit is dealt in `soften` there. The Mother Tree is `grove_mother`: `mother_tree` is a base of the old match, and a unit of that name would get its size.

**Humans in rounds** ([rounds.md](../rounds.md#builders)):

- `build` with `near` (Welder, Mechanic, Bombardier) is thrown at the nearest enemy within `reach` that the gun can hit, to land `near` tiles short of him; without it (Hacker) the gun stands a step ahead of its builder. `rebuild` is only for runs: of the builders the Astronaut and the paths whose guns last still have it. A gun with `"hits": "ground"` in `D.TURRETS` passes over flyers.
- `battery` {more} (War Engine): `t.haste` on every gun of the army, renewed each tick (`t.hasty` is the last one).
- `crew` {kind, n} (Battle Bus): who rides in it from the start (`_man` in `sim/clash_side.gd`). Riders are in `u.cargo`, each with the id of the bus in `rides`; `ride` lets them fight.
- `oil` without a `spark` (Chemist) waits for something with `"fire": true`: a key of a unit's stats, or of a gun in `D.TURRETS`.

## What a kit's tick is for

Calling every kit for every unit was a large part of a big battle, so each kit names in `TICKS` the pack, passives and abilities its `tick` does something for, and Squad skips it for all others (`_tickers`). A mark a kit puts on a unit of any kind (`u.reel`, `u.grow`) goes in `MARKS` in `sim/squad.gd`: a unit that has one gets every kit. Forget either and the new tick is never called.
