# What each unit is for

Every unit does the job of the StarCraft II unit it comes from, so no two feel alike. `catalog.csv` lists the sources; this page says what must stay true when numbers change. The numbers themselves are in the pack JSON.

## Light and heavy

- Every unit and bug has a `weight`: `light` (flesh, small, quick) or `heavy` (plated or huge).
- `bonus` is extra damage a hit does to one weight: `"bonus": {"light": 9}`. It works on every kind of attack.
- The zombie is light, and its bite does extra to light units (`BUGS.basic.bonus`). So light units want to be fast, far away or many, and heavy ones hold the line.
- Brutes and hulks are heavy: big and slow, with armor that takes a flat share off every hit (never more than 80% of it). Many small hits do little to them; big hits, a bonus against heavy and spells ([kits.md](kits.md#spells)) break them. All the zombies are in [../enemies.md](../enemies.md).
- **It must show.** Light units are drawn small or medium in cloth, leather, bare skin, hide, leaf or petal, with no metal plate; what they carry may be metal. Heavy units are medium or big, in plate, shell, stone or thick bark. `tests/squad_check.gd` checks the drawn sizes.

## Walls, guns and long guns

So that a planned formation wins (docs/rounds.md), a unit is one of these, in its numbers:

- **Walls** (Guard, Thornblade, Rhino, Brute Bear, Mammoth, Snapper) take much, deal little and are slow. The Flamer goes with them. Dire Wolf and Puffer fight up close too, but are swarms: quick and frail.
- **Guns** reach 3 to 5 tiles, deal much and take little.
- **Long guns** reach 7 tiles or more, so that they fire over a whole army, and are just as frail for their price, heavy or not.

## Energy

Spellcasters pay for their ability with energy (`"energy": cost` in the ability) instead of a long cooldown: a bar of 100 that starts at 75 and fills by 4 a second, also between waves (`ENERGY`). A rested caster can cast twice in a row, then has to wait. Casters: Medic, Nurse Bee, Sporecaller, Bulb Ward and their paths; Sage, Night Agent, Copy Vine, Grave Bloom and Elder Bloom. Muscle and machines keep cooldowns, as in the source: stim, seed hop, the Thunderer's barrage, a hero's leap or meteor.

## Flyers

- Flyers pass over rock and ground bodies but push apart from each other, so they cannot stack.
- Zombies on the ground cannot touch a flyer, but for the slinger, whose hooks reach 6.5 tiles. Ghouls fly themselves and fight in the air. Melee units on the ground cannot reach a ghoul, nor can anything of a unit marked `"hits": "ground"`: see [parity.md](parity.md).

## Humans

In rounds they are a pack of 30 with a gimmick of its own, Builders ([rounds.md](../rounds.md#builders)).

| Unit | Source | Weight | Its job, and what makes it different |
|---|---|---|---|
| Guard | Zealot | light | Sturdy melee line; the one that never leaves its post |
| Archer | Marine | light | Cheap steady shooter; stims itself in a fight, paying health for speed (medics pay it back) |
| Flamer | Firebat | light | Short fire cone, strong against light |
| Medic | Medic | light | Heals light units, cannot fight; its big mend costs energy |
| Sapper | Marauder | heavy | Tough shooter whose shells slow; made to kill heavy things |
| Builders (Welder, Mechanic, Bombardier) | SCV, Scientist and other workers | light | Set down guns in the fight, near the enemy, for a while |
| Chemist | Scientist | light | Throws oil that slows, and burns once something of ours that burns touches it |
| Spotter | - | light | Eyes: makes those near it take more damage and seen. Cannot attack |
| Herald | - | light | Allies near him attack faster; all structures last longer and take less damage |
| Barricader | - | light | A weak shooter who sets down one wall a fight |
| Arbalest | - | heavy | Very long gun that shoots faster the longer the fight lasts |
| Drop Beacon | - | heavy | Rooted: calls down random structures at the front |
| Howitzer | Siege Tank | heavy | Roots for huge range and splash, blind up close |
| Walker | Goliath | heavy | Twin guns that fire at two bugs at once |
| Buggy | Hellion | light | Very fast and fragile; burns a whole line at once, strong against light |
| Rover | Cyclone | heavy | Locks on: each shot at the same bug hits harder |
| Hauler | Hercules | heavy | Unarmed air transport |

Paths keep the job and push it: Marksman (Ghost) snipes unseen and takes shields and energy away, Outrider (Vulture) leaves mines, Thunderer (Thor) adds a barrage, Lineman (EMP) stuns.

## Beasts

In rounds they are a pack of 30 with a gimmick of its own, Blood Scent ([rounds.md](../rounds.md#packs)).

| Unit | Source | Weight | Its job, and what makes it different |
|---|---|---|---|
| Dire Wolf | Zergling | light | Small, fastest on foot, dies in a few bites, one buy gives two, and bites the faster the more of ours bite the same one |
| Quillback | Hydralisk | light | High damage at range on a thin body |
| Snapper | Roach | heavy | Cheap, tough, short range, heals fast |
| Bile Toad | Ravager | light | Lobs over the line |
| Burrower | Lurker | heavy | Harmless above ground; burrowed it is unseen and its spines hit everything in a line |
| Glaive Bat | Mutalisk | light | Fast flyer whose glaive bounces to two more bugs |
| Brute Bear | Aberration | heavy | One big slow body with big hits |
| Rhino | Ultralisk | heavy | Cleaves, and its charge dazes what it lands on |
| Mammoth | Wild Ultralisk | heavy | The biggest wall; stomps |
| Brood Nest | Swarm Host | heavy | Never fights: hatches short-lived biters; beasts near it walk faster and heal |
| Brood Hive | Hatchery | heavy | Rooted: lays five eggs, each with random beasts in it |
| Carrion Rat | - | light | A swarm that lives on the dead of both sides |
| Clutch Spider | - | light | Lays eggs as it walks along |
| Pangolin | - | heavy | A wall that taunts and hurts whoever bites it |
| Mind Leech | - | light | Gives its life to take one enemy over for a while |
| Blowfly | - | light | Young come out of your dead near it |
| Antlion | - | heavy | Drags all round it into its jaws |
| Locust | - | light | A flying swarm that goes for guns and healers behind the front |
| Guard Tower | - | heavy | A long gun that stands where it was built |
| Rigger | - | heavy | Heals armored units and repairs what was set up |
| Saboteur | - | light | A bomb on one tough enemy, which goes off with a part of what he has taken |
| Sergeant | - | light | Trains whoever stands beside his house, each round |
| Minelayer | - | light | Mines before the enemy's feet |
| Walking Keep | - | heavy | A slow gun near which, as near any building, allies take less |
| Sapling, Oldwood | - | light, heavy | A small wall that is a great one after four rounds |
| Snaptrap, Maneater | - | light, heavy | Bites, and once grown swallows enemies whole |
| Dewcup | - | light | Shields whoever is being hit |
| Bindweed | - | light | Has its neighbours share what they take |
| Sunbloom | - | light | Its neighbours hit harder |
| Tangle Lily | - | light | Ties enemies so that a hit on one hurts them all |
| Mother Tree | - | heavy | More shield for all, which grows back under fire |
| Nurse Bee | Queen | light | Heals, and warms all eggs |

## Plants

| Unit | Source | Weight | Its job, and what makes it different |
|---|---|---|---|
| Thornblade | Centurion | light | Charges, and the landing dazes every bug around it |
| Bramble Strider | Stalker | heavy | Blinks (its Swift path is light) |
| Bulb Ward | Sentry | light | Hardly fights: armours allies near it, grows a wall on demand and makes mirages of the strongest ally |
| Ironbark | Immortal | heavy | Slow anti-heavy cannon; the first bite raises a barrier that soaks a burst |
| Sporecaller | High Templar | light | Very fragile, almost no attack; its spore storm melts a crowd, and Backfire turns the energy of a caster against him |
| Heartwood | Pylon | heavy | A slow walking tree: the shields of plants near it come back even in a fight |
| Everoak | - | heavy | A wall that grows during the fight, in health and damage |
| Drowsebell | - | light | Cannot attack: puts a group to sleep until somebody hurts it |

## Heroes

A hero earns its price with something no troop can do, not with size. Most are small and light, and some hardly fight. Each has one trick.

| Hero | Source | Weight | Its trick |
|---|---|---|---|
| Night Agent | Nova (Domination) | light | Takes over a bug, brute or not: it fights for you for 25 s |
| Tinkerer | Egon Stetmann | light | Allies near him get energy and abilities back twice as fast |
| Sage | Karass (Shield Restore) | light | Shields every ally around it |
| Warden | Talandar | heavy | Walls the lane off |
| Iron Sergeant | Sgt. Hammer | heavy | The longest siege gun |
| Gobbler | The Turking (Terrifying Gobble) | light | Every bug around it runs back the way it came |
| Old Mole | the Nydus Worm's job | light | Digs to any room and takes eight ground allies of any pack along |
| Pack Alpha | Dehaka | heavy | Leaps in; allies around it hit harder |
| Sky Eagle | Guardian | heavy | Slow air artillery with the longest reach on the move |
| Copy Vine | Imitator | light | Grows a second one of any troop for 20 s, but not of a hero |
| Nightshade | Zeratul | light | Unseen, and blinks |
| Pollen Mother | Carrier | heavy | No gun of its own: six drones fly out, each at its own bug |
| War Engine (great) | Xanthos | heavy | Speeds up every gun of the army |
| Dragon (great) | Yagdra | heavy | Flies, and calls a meteor |
| Titan (great) | Brutalisk (Deep Tunnel) | heavy | The one giant that can go to any room: it tunnels |
| Grave Bloom (great) | Void Reanimator | light | Stands the fallen up again, once each, while its energy lasts; in rounds only those full grown |
| Elder Bloom (great) | Archon | heavy | Nearly all bark; a stunning nova |

## Standing and charging

Idle units chase a little way and come back; units on Hold stay put. Two kinds of exception: a unit with `charge` dashes at a bug in its range even on Hold, stays out for a moment (`CHARGE_STAY`) and walks back to its post, so it leaves a gap; and young or turned zombies (`hatch`) run at the bugs by themselves.

## Traits these jobs use

In a unit's JSON. `passive` traits: `charge` {range, speed, cd, stun, radius}, `hidden` (stealth: takes less from attacks until detected; in a mode's `set` it holds only there), `barrier` {soak, time, every}, `lock` {step, max} (more damage for each shot at the same bug), `spawn` {kind, n, every, life}, `mine` {dmg, radius, every, max}, `deep` (tunnels to any room), `den` {radius, speed, heal} (its own pack on the ground near it), `root` {feed} (bark for the plants in its room), `revive` {hp, energy}, and `aura.armor`, `aura.cut` (share of damage not taken), `aura.charge` (how much faster others recharge) `aura.for` (only for others who are `air`, `melee`, `light`, `heavy` or of a pack: `D.is_for`), and `aura.army` in place of its `radius` (everybody of ours, wherever he stands), `gang` {rate, most} (attacks faster by `rate` for every ally who has just hit the same enemy). Attack speed from an aura makes steady flames and rays burn as much hotter. Top level: `multi` (targets shot at once), `bounce` (extra bugs a shot jumps to), `line` (half width of a hit on everything out to the range), `stun`, `brood` (bodies per buy). Abilities: `stim` {time, cost, rate, speed}, `storm` {radius, dmg, time, slow}, `dominate` {reach, time}, `copy` {reach, time, hp}, `dig` {radius, n, speed}, `shield` {radius, soak, time}, `fear` {radius, time}; any ability may have an `energy` cost.

A path that must drop a trait of its base sets it to null.
