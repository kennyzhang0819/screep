# Enemies and bosses

What makes the enemies of other games good, what of it carries over to a fight that nobody commands, and from that the enemies and bosses of six lands. How a run and the armies work: [zombie-run.md](zombie-run.md). Read on 30 December 2026, from search results only: the pages themselves could not be opened from here, so numbers of other games are left out.

## What others do

| Game | What it does | What we take |
|---|---|---|
| Slay the Spire | Each boss of an act tests another weakness of a deck: many small cards, many powers, damage that is not spread ([acts and bosses](https://slay-the-spire.fandom.com/wiki/Bosses)). Donu and Deca strengthen each other, so the order matters. What an enemy is about to do is shown before one decides. | One question for each boss, and one of three bosses drawn, so that a run cannot be built for one. We show the army in the shop: that is our intent. |
| Slay the Spire 2 | The [Kaiser Crab](https://allthings.how/every-boss-in-slay-the-spire-2-organized-by-act-and-location/) is two claws; once both are gone the crab flees. Random intents were cut back, as they felt unfair ([report](https://outsidergaming.com/slay-the-spire-2-random-enemy-intents/)). | The boss of parts: the parts are the fight. Nothing about an enemy is left to luck once he is seen. |
| StarCraft II co-op | [Mutators](https://liquipedia.net/starcraft2/Co-op_Missions) change one rule each: enemies who are brought back to life, a plague that spreads, units that flee in fear. | One rule per enemy. The one who brings back, poison and fear are ours to use. |
| Plants vs. Zombies | A screen door stops peas, but not fumes or what is lobbed; the [Gargantuar](https://plantsvszombies.wiki.gg/wiki/Gargantuar_(PvZ)) throws his Imp over the defense; graves send zombies until they are eaten. | The Doorman, the Hurler and the Grave. Each has an answer one can see from its shape. |
| Teamfight Tactics | In monster rounds the [Rift Herald](https://wiki.leagueoflegends.com/en-us/Monster_(Teamfight_Tactics)) charges the back line, wolves are for area damage, others for where one stands. | An enemy may ask where units stand, not only which. |
| Super Auto Pets | Snipers hit the healthiest or the last pet, so [the order of a team](https://superautopets.wiki.gg/wiki/Strategies) is a decision. | The Hexer takes the strongest: one big unit alone is a risk. |
| Monster Train | Bosses come in [variants](https://www.pcgamer.com/monster-train-friends-and-foes-update-adds-champions-bosses-artifacts-more/) that can stand in for each other. | Three bosses for one place, later whole acts. |
| The Bazaar | Monsters pay better the harder they are, and one chooses. | Not now: a choice between armies is for later. |

On bosses in general: two that revive each other turn into a [tiresome chase](https://tvtropes.org/pmwiki/pmwiki.php/Main/Dualboss) when nobody can tell how long one has, so the time left must be seen; and a boss needs [something that changes within the fight](https://www.gamedeveloper.com/design/die-die-die-boss-battle-design-in-i-death-s-gambit-i-).

## What is different here

- **Nobody commands.** A question has to be answered in the shop: by what one buys, where one puts it and whom one merges. "Kill that one first" is only fair where units do so by themselves, by reach, by place or because it stands in front.
- **Nobody may waste the fight.** What cannot be hurt is never aimed at (`_pick` in `sim/clash_side.gd`), and what is worth killing first is a danger to them.
- **It is seen before.** So an enemy may be harsh, if one line of his box says what he does.
- **It has to be seen in the fight,** on the bodies themselves: no sign over anybody that one has to be told about. Bosses have a bar.
- **Bodies are few.** An army has 120 at most, and a player's town grows about as much from round 10 to 15 as in all rounds before: act 3 is for heavy bodies, not for crowds.

## Six lands, six factions

Every land has its own few enemies and its own boss, and none of them is met elsewhere. An act has two lands, which are about equally hard. A fight shows about three kinds, in crowds small enough to tell them apart. A land changes over as a whole once its faction is drawn; until then it has the armies it had.

How to read it: `r` is half the width of the body in tiles (Guard and Zombie 0.45, Rhino 0.95, Hulk 1.35, Crawler 1.8). Heavy ones are drawn medium or big, light ones small or medium. Reach is in tiles; **near** means up to one. Everybody is seen from the side and faces right.

**A rule lives in the units and their hits, never in the land.** No waves, no ground that burns, nothing that comes from the map: the owner took out a Tide and a Scorched Ground for that.

**A player understands a faction by watching one fight.** The owner, on 2 January 2027: a gimmick is a swarm, much health, units one does not see, or dead who get up again: "things that dont require a special indicator on the top". So no faction has a rule that needs a sentence, a sign or a mark over somebody. Six such rules (War Cry, Infection, Ignite, Curse, Water Shield, Frost) were taken out again that day, with the signs and the tags beside the land's name.

| Faction | What one sees | How | What answers it |
|---|---|---|---|
| Orcs | **many:** clearly more than the player has from the second round on, each of them weak. A War Drum calls more. | the armies; `spawn` | splash, walls |
| Zombies | **they get up again:** who falls lies on his back for 2.5 s and stands up with half his health, once | `returns`, a trait of each kind | strength left for the second half; splash where they lie close |
| Dragons | **huge:** the fewest and the healthiest | health | damage on one, bonus vs armored |
| Ice Hunters (parked) | **one does not see them:** Pickers and Lancers | `hidden` | units that detect |
| Tomb Guard, The Deep (parked) | nothing yet | | |

[The swarm](images/plain-forest.png), [the dead, two of them lying](images/plain-autumn.png), [the dragons](images/plain-inferno.png), [the shop](images/plain-shop.png), and [the two dragons on nine plots](images/plain-bosses.png).

**Who does not get up:** a Bloater, of whom nothing is left; the Crawler, as a boss; whoever was eaten; and Zombies that are there only for a while, whom the Crawler spawns and the Hulk throws. All the others do it by themselves and not for a Gravecaller, so that the first one who falls shows it, whatever stands behind him and whomever one kills first. He is not among the armies of autumn any more; a dead zombie bursts at his second fall, and does not at his first. Nobody has a clip for lying down: the one who stands is turned on his back (`view/extras/zombies.gd`), over everybody while he falls and gets up and under them while he lies.

**Each land leans on tags the player knows,** most of its kinds but never all, and no hero is without an answer: every faction detects at tier 1, and most units of each can hit flyers.

| Land | Tag | Scale |
|---|---|---|
| Forest | light, melee; Boar Rider and Warlord are armored | a swarm, and a warlord |
| Desert | light | mass, nobody big |
| Autumn | light, a few armored | a horde and its Crawler |
| Ocean | armored | middling, a king |
| Snow | stealth: Pickers and Lancers | few and dangerous, 7 to 16 bodies, and the Lamp Hunter |
| Inferno | armored, and half of them fly | the fewest and the biggest, 3 to 9 bodies, and two dragons, each giant on a plot of its own |

**The strength of act 3 is in the units' own numbers, not in ranks or crowds:** its armies are all at level 1. A Picker or a Drake is worth what a player has by then, tier 4 and 5 at level 2 and 3.

### Forest, act 1: Orcs

Where one learns. A swarm: 8 bodies in the first round against about 8 of ours, 20 to 24 against 11, and 27 to 62 from the third on against 17 to 23.

| Id | Name | What it does | `r` | Attack, reach | Ability | What answers it |
|---|---|---|---|---|---|---|
| `orc_grunt` | Grunt | weak, comes in crowds | 0.5, light | cleaver, near | | splash |
| `orc_spear` | Spear Thrower | hits from behind the Grunts, frail | 0.45, light | thrown spear, 6 | | longer reach, flyers, quick units |
| `orc_boar` | Boar Rider | runs into the first it sees and stuns | 0.8, heavy | tusks and a mace, near | `charge` | a wall in front |
| `orc_shaman` | Shaman | heals those round it | 0.45, light | small bolt, 5 | `mend`, 3 tiles round it | many hits on one; reaching it |
| `orc_drum` | War Drum | an orc who beats a drum he carries before him: more Grunts come running, for 15 s | 0.75, heavy | none | `spawn`, 3 every 6 s | reaching it; splash |
| `orc_warlord` | Warlord, **boss** | leads, hits groups, sends a line of rock spikes through them | 1.5, heavy | great axe, 2.5, in a sweep | `leads`, `cleave`, `fissure` | bonus vs heavy, units spread out |

### Desert, act 1: the tomb's guard

Floods of small light bodies, up to 100 of them, and nobody big. Its last round has the skull like any other, but no boss and no bar: the same army, larger, with the Royal Guard.

| Id | Name | What it does | `r` | Attack, reach | Ability | What answers it |
|---|---|---|---|---|---|---|
| `tomb_guard` | Jackal Guard | its shield stops shots from the front | 0.5, light | short spear, near | `door` | splash, spells, melee |
| `tomb_royal` | Royal Guard | a Jackal Guard of a higher rank, in gold: comes four or five at a time in the last round, in place of a boss | 0.8, heavy | long spear, 0.8, in a sweep | `like` the Jackal Guard, `door` | splash, spells, melee; bonus vs armored |
| `tomb_archer` | Tomb Archer | hits from behind the shields | 0.42, light | bow, 6.5 | | longer reach, flyers |
| `tomb_scarab` | Scarab | a swarm, quick and frail | 0.28, light | bite, near | | splash |
| `tomb_cobra` | Sand Cobra | poison that goes through armor | 0.5, light | spits, 5 | `venom` | healers; killing fast |

Kept in the code, and coming nowhere (`later`): the Sand Worm (`tomb_worm`, `wakes`) and the Scorpion with its claws and tail (`tomb_scorpion`, `parts`).

### Autumn, act 2: Zombies

Zombie, Slinger, Ghoul, Bloater, Brute, and the Hulk, who there throws Zombies behind your front line (`zombie_hurler`, `like` the Hulk and with his sheets; `sprout` with `behind`). Boss: the Crawler, who keeps spawning Zombies.

### Ocean, act 2: the deep

| Id | Name | What it does | `r` | Attack, reach | Ability | What answers it |
|---|---|---|---|---|---|---|
| `sea_crab` | Crab | much armor | 0.8, heavy | claws, near | `armor` | few big hits, spells |
| `sea_trident` | Tideman | his trident goes through all in a line | 0.65, heavy | thrown trident, 6 | `line` | not standing one behind another |
| `sea_jelly` | Jellyfish | flyer that stuns those under it | 0.65, light | sting from above, near | `nova`, 2 tiles round it | anti-air |
| `sea_puffer` | Pufferfish | rolls in and explodes | 0.55, light | explodes on contact and on death | `burst`, `death` | reach |
| `sea_siren` | Siren | sings a group to sleep until somebody hits it | 0.5, light | none | `lull`, 8 tiles, 2.5 round | several groups; reaching her |
| `sea_king` | Sea King, **boss** | his trident goes through all in a line | 1.8, heavy | trident, 5, in a line | `leads`, `line` | not standing one behind another |

The Hermit (`sea_hermit`, then `sea_hermit_bare` once its shell breaks, by `next`) is kept in the code and comes nowhere.

### Snow, act 3: hunters from under the ice

| Id | Name | What it does | `r` | Attack, reach | Ability | What answers it |
|---|---|---|---|---|---|---|
| `ice_picker` | Picker | stealth; blade of ice, deals much more damage to heavy units | 0.5, light | near | `hidden`, `bonus` | a unit that detects; light units, reach |
| `ice_lampling` | Lampling | takes control of your strongest unit for a while | 0.45, light | none | `leash`, 8 tiles | several strong units; stuns end it |
| `ice_lancer` | Lancer | stealth; on four legs, runs at the first it sees and stuns all round there | 0.75, heavy | horn, near | `hidden`, `charge` with a radius | a unit that detects; a wall in front |
| `ice_ray` | Ice Ray | flyer that glides over your units and drops ice on groups | 0.7, light | falling ice, 2, splash, only on the ground | | anti-air; spread out |
| `ice_lantern` | Lantern | stands: its light halves the damage all near it take | 0.9, heavy, stands still | none | `aura` with `cut`, 6 tiles | reach, flyers, quick units |
| `ice_hunter` | Lamp Hunter, **boss** | its lamp drags units toward it, then it rears up for half a second (`lands` of the ability) and smashes them | 2.0, heavy | both arms, 2.8, in a sweep | `drags`, 6 tiles; `quake`, 3.5 | few in its reach at a time, long reach |

### Inferno, act 3: Dragons

| Id | Name | What it does | `r` | Attack, reach | Ability | What answers it |
|---|---|---|---|---|---|---|
| `dragon_whelp` | Whelp | flies out of a Nest, and comes with nobody else | 0.4, light | bite, near | | splash that hits flyers |
| `dragon_drake` | Drake | walks and breathes fire on groups | 1.0, heavy | cone of fire, 3 | role `cone` | reach, not standing close together |
| `dragon_wyvern` | Wyvern | flyer whose scream makes units flee | 0.85, heavy | claws, near | `fear`, 3.5 tiles round it | anti-air; not all in one place |
| `dragon_nest` | Egg Nest | sends Whelps until it is broken | 1.0, heavy, stands still | none | `building`, `spawn` | reach, flyers |
| `dragon_horn` | Horned Drake | much health and much armor, hits groups | 1.0, heavy | horns, near | `armor`, `cleave` | big hits, bonus vs armored |
| `dragon_near` | Slag, **boss** | walks in front, lobs molten rock; gets up again while Cinder stands | 1.7, heavy | jaws, 2.5, in a sweep | `twin`, `leads`, `lobs` | damage in two places |
| `dragon_far` | Cinder, **boss** | throws fire at groups from behind and sweeps a beam over them; gets up again while Slag stands | 1.5, heavy | ball of fire, 6.5, splash | `twin`, `swathe` | |

Both dragons stay on the ground: a boss who flew would beat a town without anti-air for sure.

**What each needs drawn,** by rule: a walk, a stand, an attack and a death for all; `charge` a run; `mend`, `lull`, `leash`, `nova`, `fear` and `quake` a cast; `wakes` a coming up; what stands still only a stand and a death.

## How bosses work

All in `sim/kit_bosses.gd`, and a rule of the unit's data, so any land can use any of them:

- **`twin`:** when one falls, it gets up again after 8 seconds with half its health, as long as the other stands. A clock over the fallen one and beside its bar shows the time left. *Asks for damage in two places at once.*
- **`parts`:** the body cannot be hurt, and nobody aims at it, while a part lives; then it is hurt like anybody. There may be any number of parts, alike or not; each has its own attack and its own piece of the bar. *Asks for damage that lasts.*
- **`next`:** where it falls, another form of it comes out. There may be several in a row. *Asks for strength that is left at the end.*
- **`returns`** is no boss's: whoever has it gets up once by himself, after `time` seconds with the share `hp` of his health, and is then as dead as anybody.
- **`unbowed`:** nobody takes control of a boss, eats it whole or raises it again, or the fight would be over before it is one, and a form eaten would have no next.
  **Nothing keeps a boss from attacking either, or moves it** (the owner, 2 January 2027: "immune to freeze effects or like effects that stop it from attacking"). It says so in its box. `check_steady` in `tests/zombies_check.gd` tries everybody who can do such a thing on every boss, and names a new unit that can and is not tried.

  | A boss ignores | Of |
  |---|---|
  | stuns | Rhino, Mammoth, Pack Alpha, Thornblade, Titan, Sky Eagle, Harpooner, War Engine, Elder Bloom, Ironthorn and all others with a stun |
  | freezing, sleep, fear, webs | Snapvine, Drowsebell, Gobbler, Hush Moss |
  | being shut down, blinded, rooted | Hacker; Bloodsucker's haze; Sporecap's fungus |
  | being lifted, pulled, dragged, thrown, led astray, eaten | Kite Bloom, Bloodsucker, Antlion, Raider, Sporecap, Mind Leech, Devourer |

  **What still works:** all their damage; slows (Sapper, oil, Canopy Ark); poison; less armor; marks that add damage; Tangle Lily's shared damage; taunts, as it goes on attacking; lost energy and shields. Whoever casts for himself does not count a boss for what only stops: no trap, web, scream or sleep for it alone, and no lift or hook on it; what deals damage too is still used on it.

## What bosses do from far off

The owner, on 2 January 2027: "make bosses also attack further ... not just always melee. each one needs to be a bit distinct." Each keeps his blow and has one attack of a shape of its own (`sim/kit_wrath.gd`, `rust/sim/src/wrath.rs`, drawn by `view/extras/wrath.gd`). The stomp they shared is gone; only the parked Lamp Hunter has it.

| Boss | `name` | What one sees | Reach | Hits |
|---|---|---|---|---|
| Warlord | `fissure` | the axe goes up, cracks run out over the ground, the axe comes down and rock spikes follow the cracks | a line of 9 tiles from the axe | each once, and stuns |
| Crawler | `spiral` | it stands up, drives both blades into the ground, and bone spikes turn outwards from there in two arms | 7 tiles round the blades | each once, and stuns briefly |
| Slag | `lobs` | he gathers fire in his throat and heaves up to five lumps, each at a ring of its own | 14 tiles from him | everybody in the ring as it lands |
| Cinder | `swathe` | he draws his breath in, the edge of the land he will burn is drawn, and a beam of fire sweeps over 80 degrees | 10 tiles from his mouth | each once, as the beam gets to him |

- **Seen before it hurts:** `lands` seconds of wind-up in his pose (`cast`), in which he stands still. If he falls by then, nothing comes (nor if he is stopped, where a unit that is no boss has the attack). A beam stops with him at any time.
- **What hurts is what is drawn,** in place and time: each spike as it comes up, each lump as it lands. `tip` is where axe, blades or mouth are in the picture, in tiles ahead of him and down: change it with the pose.
- **Seen in a crowd:** the warning and the blow are both drawn over the bodies, each bright line in a dark one: split ground with the points of the spikes, a ring and a shadow round whoever a lump will hit, a flash on each whom the beam gets to. Judge it by stills of a crowded fight, on a phone too ([at 844x390](images/wrath-phone.png)).
- **All of them hit flyers too,** so that no army is safe from a boss; the spikes are taller than flyers hover and are drawn over them.
- **At the crowd:** the direction or the spots that catch the most, and not at all under three enemies, or a quarter of all that are left if that is fewer. `first` is how many seconds into the fight the first one may come, so that both dragons do not begin at once.
- **Nothing stays behind:** no burning ground.
- Their damage was taken out of the blow and the stomp, so that a boss is as hard as before. To see one: `tools/wrath_shot.gd`.

Clips of the four lie beside these pictures (`wrath-*.mp4`).

![The Warlord](images/wrath-fissure.png)
![The Crawler](images/wrath-spiral.png)
![Slag](images/wrath-lobs.png)
![Cinder](images/wrath-swathe.png)

Their health is a bar for each of them under the army's (`_draw_bosses` in `view/rounds_hud.gd`), in pieces for parts and forms.

## How hard it is

How hard the three lands that are played are now is in [zombie-run.md](zombie-run.md). What follows is from before the plain factions; the parked lands have not been measured since.

The lab's player who merges, two sets of 192 runs each, in whole runs won: forest, autumn, inferno 49 and 50%; forest, autumn, snow 46 and 47%; desert, ocean, inferno 49 and 47%; desert, ocean, snow 40 and 42%. Every round is won 70 to 98% of the time, the last one 71 to 81%. Snow is hardest on humans (much of theirs is armored, which Pickers are made for), the inferno on plants: with so few lives to spare Duplicator wins fewest whole runs, 33% with snow and 15% with the inferno (4% after desert and ocean); Stoker wins 29 and 33%.

What made the inferno so hard on plants was damage on groups, not armor: with three points of armor less nothing changed, with a third less in a Drake's breath and more health they won 20 to 40 points more.

**Strong bodies in small numbers are steep:** four more in an army of ten took 40 points off its round. Change the kinds and their numbers by little.

## Waiting for art

A land with `until` in `data/rounds/zombies.json` is still played with those armies, and against "Zombies". Once its faction is drawn, delete its `until`: from then on it has its `rounds`, and the enemy's name and face at the top are its `foes`. Until then its kinds wear borrowed sheets (`SAME` in `view/rich.gd`; take a kind out there when its own are in). `Zombies.early` plays all lands as they will be: the tests do, and `tools/rounds_shot.gd` with `lands=desert,ocean,snow`, and `tools/lab/zombies.py --lands desert,ocean,snow`.

**`like`:** `"like": "zombie_bloater"` gives a unit of the pack all of another's numbers, abilities and traits, and it says itself only what differs. Until it has its own, it also has the other's text, sheets and effects (`Texts._its`, `Rich.enable`, `Flair._looks`). It needs its own line under `houses` in `data/rounds/zombies.json`.

```json
"sea_puffer": {"like": "zombie_bloater", "name": "Pufferfish", "hp": 300, "passive": {"charge": {"range": 6.0, "speed": 2.0, "cd": 1.0}}}
```

## A life back for a boss?

Not built, only thought about. For it: three lives over fifteen rounds make a lost fight in round 2 weigh as much as one in round 14, and most runs end at bosses; a life back (never more than three) gives a reason to be glad and lets the bosses be harder. Against it: whoever has lost nothing gets nothing. Proposal: give one back, three at most, and let the bosses of acts 1 and 2 win a little more often for it.
