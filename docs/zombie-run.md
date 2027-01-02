# The zombie run

Start on the title page: a run against fifteen armies of zombies in three acts, each of which one sees before one fights it. It has the shop, the grid, merging, heroes and fights of [rounds](rounds.md); Versus, the other mode, has them against towns of other players. This is a first version, made to find out whether seeing the enemy makes the shop more fun.

## A run

- **Three acts of five rounds,** one army each, the last one a boss. Whoever has beaten all fifteen has won. The land changes with the act and only then, and the land's name comes in over it for two seconds as the act begins (`_draw_act` in `view/rounds_hud.gd`); nothing waits for that.
- **One land for each act is played: forest, autumn, inferno.** There are two for each, forest or desert, ocean or autumn, snow or an inferno, of which a run draws one from its seed; desert, ocean and snow are `parked` in the data, so that there is one good way through first. Take the word out and a land is drawn again. Each land has its own few enemies and its own boss ([enemy-design.md](enemy-design.md)), and changes over to them once they are drawn: forest (orcs), autumn (zombies), snow (Ice Hunters) and the inferno (dragons) have. Desert and ocean are still played with the zombies of before (`until`).
- **A land is an entry of the data** with an `id`, a `name`, its act as `place` (1 to 3), an `arena` and five `rounds`. A round that is the id of another land has the armies of that one, so a land can have as many rounds of its own as it likes.
- **The next army stands on its side of the land while one shops,** alive, every unit where it will stand as the fight begins. Whatever one does in the shop, nobody over there stirs: his plots have the same numbers as ours, so what moves a house (`_moved_with` in `view/rounds_view.gd`) asks whose a body is. A press on somebody over there opens the box with his numbers and a plain line on what he does.
- **Three lives.** A lost fight costs one, and so does a draw. Then there is another turn in the shop, with the copper of a round, growth and step towards the next tier, and the same army waits.
- **Which army comes** is drawn from the run's seed as the run starts, out of two or three for every round (as are the lands), apart from the luck of the shop. The same seed is the same run.
- **At the top** are the name of the land and five pips for its rounds with a skull on the boss; the word act is never on screen, nor how many rounds there are in all. Nothing there tells of the enemies: one sees them over the land. The lives of the whole run are hearts at the top right. Versus shows its wins five at a time and its lives as hearts too.
- **Every hero has his rule here too.** Night Agent's asks who the enemy was: he [steals from the army he has just beaten](#what-night-agent-steals).
- **Nothing is shared with Versus:** no town of a zombie run is kept for others to meet, `Rounds.fair` turns down an army of zombies, and the best run of a hero is written down under a name of its own (`best_key` in `view/rounds_view.gd`).

## The zombies

They are the horde of the old modes ([enemies.md](enemies.md)) as units: a pack of their own, `data/squad/packs/zombies.json`, which no shop has. What they do is made of traits that other units have too. One is their own: all but the Bloater, the Gravecaller and the bosses get up again once, 2.5 s after they fell and with half their health (`returns`, [enemy-design.md](enemy-design.md)).

| Unit | What it does | Made of | What answers it |
|---|---|---|---|
| Zombie | melee, comes in numbers | | splash |
| Runner | fast, leaps at the first it sees | `charge` | walls, splash |
| Slinger | long reach, frail | | whoever is quick or reaches farther, armor |
| Bloater | explodes on contact and on death | `burst`, `death` | reach |
| Seer | detects your units near it, which take 35% more damage | `sight` | kill it first |
| Ghoul | fast flyer | `air` | whoever can hit flyers |
| Lurker | stealth, few heavy hits | `hidden` | units that detect it, spells |
| Gravecaller | revives its allies, once each; only in the old armies of the ocean | `revive` | kill it first |
| Brute | tough, armored, hits groups | `armor`, `cleave`, 1.9 tiles of reach | big hits, bonus vs armored |
| Hulk | a giant with more of all that | `armor`, `cleave`, `stride`, 2.5 tiles of reach | bonus vs armored, attackers from afar |
| Crawler | the boss, `zombie_gravemaw` in code: a bigger giant that sends out a spiral of bone spikes and keeps spawning Zombies | `spawn`, `spiral`, `stride`, `leads`, 2.8 tiles of reach | |

One has pictures of its own (`tools/pixel/rich/zombies_run.py`): the Lurker. The others wear the sheets of the old horde (`SAME` in `view/rich.gd`).

**The giants are never held up by their own small fry.** They strike over a row of plain zombies, Hulk and Crawler step over everybody (`stride`), and whoever strides goes round another strider who stands and fights (`sim/clash_paths.gd`, as walkers do round walkers). Against 8 towns of players who merge, one of each hero, on average for each giant, from its first wound or from 5 tiles off, while there is somebody on the ground to hit:

| | Seconds without a blow | Share of its fight | Blows | Never struck |
|---|---|---|---|---|
| Hulk, round 5 | 3.9 → 2.5 | 22 → 13% | 7.3 → 8.8 | 0 → 0% |
| Hulk, round 8 | 12.0 → 9.9 | 54 → 45% | 5.4 → 6.9 | 7 → 2% |
| Brute, round 8 | 8.8 → 8.5 | 77 → 65% | 1.9 → 3.2 | 26 → 13% |
| Crawler, round 10 | 14.5 → 5.8 | 39 → 17% | 10.9 → 14.2 | 0 → 0% |
| Hulk, round 10 | 11.7 → 9.1 | 51 → 37% | 6.6 → 8.4 | 6 → 0% |
| Brute, round 10 | 7.5 → 5.7 | 82 → 61% | 1.3 → 2.7 | 33 → 15% |

What is left is mostly the walk to the next one. No melee unit can hit a flyer, so an army of flyers alone still shoots them down unharmed. A blow from more than a tile off is drawn as a crack in the ground from the fists to whom it hits (`_rift` in `view/flair.gd`).

**The boss leads** (`leads`): he does not keep in step with his army, presses on while he strikes until he is 2 tiles from whom he hits (`LEADS` in `sim/squad.gd`), and is drawn above everybody on the ground. Without that his long reach had him stop short at the first quick enemy, and his army ran past and hid him. In round 10 he has the front column to himself; the others come behind him and at his sides, without Hulks and with few flyers.

## What Night Agent steals

After each win three units of one kind that stood in the army he has beaten, for nothing: orcs, zombies and dragons fight for him. `"stolen_grunt"` in `data/rounds/houses.json` is the Grunt as one of ours: `"stolen": {"of": "orc_grunt", "tier": 1}` says whom he was and among whom of the shop he belongs, `units` how many one sends. His numbers are in `data/squad/packs/zombies.stolen.json`, `like` the enemy and with health and damage of his own, so changing the enemies changes no army of a player, and the other way round. Art, text, name and all he does are the enemy's.

| Land | Unit | Tier | Units at level 1, 2, 3 | Health | Damage | As an enemy: health, damage |
|---|---|---|---|---|---|---|
| Forest | Grunt | 1 | 6, 18, 36 | 160 | 13 | 230, 17 |
| Forest | Spear Thrower | 1 | 3, 9, 18 | 75 | 27 | 130, 32 |
| Forest | Boar Rider | 2 | 2, 6, 12 | 570 | 32 | 720, 42 |
| Forest | Shaman | 2 | 2, 6, 12 | 230 | 18 | 260, 12 |
| Forest | War Drum | 3 | 1, 3, 6 | 660 | none | 900, none |
| Autumn | Zombie | 2 | 4, 12, 24 | 170 | 13 | 240, 16 |
| Autumn | Slinger | 2 | 3, 9, 18 | 75 | 30 | 110, 32 |
| Autumn | Bloater | 3 | 3, 9, 18 | 220 | explodes for 115 | 275, explodes for 95 |
| Autumn | Ghoul | 3 | 3, 9, 18 | 115 | 17 | 180, 22 |
| Autumn | Brute | 4 | 2, 6, 12 | 590 | 38 | 1170, 65 |
| Autumn | Hurler | 5 | 1, 3, 6 | 1700 | 115 | 6500, 162 |
| Inferno | Drake | 4 | 1, 3, 6 | 1950 | 28 | 21500, 109 |
| Inferno | Wyvern | 4 | 2, 6, 12 | 440 | 28 | 9500, 190 |
| Inferno | Horned Drake | 5 | 1, 3, 6 | 3200 | 140 | 21500, 276 |

A Shaman of ours heals for 90, the enemy's for 50. The level of a unit adds 10 and 20% to health and damage, as it does for everybody.

- **Nobody steals** a boss, the Egg Nest (it stands still, and would never leave its plot), nor whom others bring along: the Whelps.
- **Whom they call is ours too:** the War Drum's Grunts and the Hurler's Zombies are `stolen_` ones.
- **A new enemy in a land that is played** needs such an entry, or `tests/zombies_check.gd` names it.
- **How they are weighed:** `python3 tools/lab/loot.py` puts two houses of each kind into towns of the lab's players, in place of two others, and has all of them fight the same armies. They are to do about as well as the units of their tier in the shop of the Humans. Run it again after a change to them.
- **Who is whose** shows by the side he stands on, the way he looks and the colour of his health bar, as in Versus when both play one faction.

[After a theft](images/night-agent-shop.png), [orcs](images/night-agent-orcs.png), [zombies](images/night-agent-zombies.png) and [dragons](images/night-agent-dragons.png) fighting for him.

## The armies

`data/rounds/zombies.json` has all of it; a change needs no code.

```json
"acts": [{"id": "forest", "name": "Forest", "place": 1, "arena": "grove", "rounds": [
	[
		{"name": "Shamblers", "front": ["zombie 2", "zombie 3", "zombie 2"]},
		{"name": "Shamblers and a Slinger", "front": ["zombie 1", "zombie 2", "zombie 1"], "middle": ["", "zombie_slinger 2", ""]}
	],
```

- **A round** is a list of armies, one of which comes. Five rounds in an act, in order.
- **An army** has up to three columns, `front`, `middle` and `back`, each with three places from top to bottom, as the player's grid has. `"zombie 3"` is three Zombies on that place, `"zombie 3 2"` three of level 2 (+10% health and damage; level 3: +20%), `""` nobody. `name` is for us: the game never shows it, `tools/lab/zombies.py` does.
- **Any unit of the game may stand among them:** `"rhino 2"` is two Rhinos, as strong as in the shop.
- At most 120 units or the crowds shrink and get stronger (`LIMIT`). `tests/zombies_check.gd` holds all of this.
- **`houses`** says what a zombie is worth to casters who pick a target: `tier`, how many one house has (`units`), what is left of their strength for a player who had them, which nobody has now (`might`). What a player reads about them is in `data/rounds/texts.json`, with everybody else.

Every round asks another question, not only a bigger one, and its armies ask different ones. A giant on a place of its own can be told at a glance, four of them on one cannot.

## How hard it is

```
python3 tools/lab/zombies.py            # whole runs by three of the lab's players, half a minute with --ideas
```

It says which share of runs is won, where they end, how every army does the first time it is met, and all of it by hero. What was aimed at with it: a player who merges wins 40 to 55% of runs, one who spreads or buys at random clearly less, every hero can win, nearly everybody wins the first two rounds, and no round ends most runs, though the boss may be the hardest. **None of these players looks at the army that waits,** so a person who does should do better.

**Those players never look at the army that waits, so what is even for them is too easy for a person** (the owner found so on 2027-01-01). The level is now set with `python3 tools/lab/answers.py`: a player who has three towns to choose from in each round and takes one that wins. The aim is that he wins about half of his runs, and that the bosses (rounds 5, 10 and 15) are the hardest. Before the enemies were made stronger he won 88% of them, and half of his runs without losing a life; now 47 to 55%, and hardly any without. The blind player who merges wins about 6%.

**On nine plots, with bosses whom nothing stops and who attack from far off** (2 January 2027, armies written anew): he wins 58, 52, 47 and 51% of runs over four seeds (5 to 8, 128 runs each), 52% on average. Giants have a plot each, or they cover one another.

| Round | 1 | 2 | 3 | 4 | **5** | 6 | 7 | 8 | 9 | **10** | 11 | 12 | 13 | 14 | **15** |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Fights won, percent | 100 | 100 | 98 | 87 | 66 | 84 | 97 | 78 | 86 | 72 | 85 | 85 | 92 | 87 | 72 |

Runs won by hero: The Architect 80%, Brood Matron 75, The Stoker 72, Duplicator 61, The Marshal 48, Copy Vine 44, Grease Monk 30, Night Agent 6.

Before that, on twelve plots: with the plain factions ([enemy-design.md](enemy-design.md)), on 2 January 2027, 256 runs for each of two seeds (5 and 6), the same players before and after: he won 53 and 41% of runs before and wins 59 and 44% now. Another crowd of players moves it by 15 points, so hold a change against the same seeds.

| Fights won, percent | 1 | 2 | 3 | 4 | **5** | 6 | 7 | 8 | 9 | **10** | 11 | 12 | 13 | 14 | **15** |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| With the rules of before | 100 | 99 | 93 | 88 | 68 | 82 | 93 | 81 | 85 | 66 | 92 | 83 | 88 | 86 | 73 |
| Now | 100 | 100 | 96 | 87 | 69 | 87 | 91 | 86 | 92 | 61 | 93 | 85 | 86 | 85 | 73 |

It is set with who comes and how many, in the armies; the player's units stay as they are. After a change to the balance of units or to the shop, run it again.

On 30 December 2026, over fifteen rounds: two crowds of players who merge and learned apart from each other (`--seed 6` and `7`), 24 runs of every hero in each: 41 and 39% of runs won.

| Round | 1 | 2 | 3 | 4 | **5** | 6 | 7 | 8 | 9 | **10** | 11 | 12 | 13 | 14 | **15** |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Won at first | 98 | 94 | 91 | 87 | 82 | 79 | 84 | 81 | 74 | 71 | 95 | 75 | 82 | 82 | 84 |

By hero: The Architect and The Stoker 54%, Brood Matron and Grease Monk 44%, Copy Vine and The Marshal 38%, Night Agent 27%, Duplicator 21% (give or take 14).

**What a player has over fifteen rounds** (mean of those who merge, 32 runs; 10 copper a round and tiers as in Versus):

| Round | 1 | 3 | 5 | 7 | 9 | 11 | 13 | 15 | 17 |
|---|---|---|---|---|---|---|---|---|---|
| Tier of the shop | 1 | 2 | 2 | 3 | 4 | 4 | 5 | 5 | 5 |
| Houses | 2 | 5 | 8 | 10 | 12 | 12 | 12 | 12 | 12 |
| Of these level 2 / 3 | 0 / 0 | 1 / 0 | 3 / 0 | 4 / 1 | 4 / 1 | 5 / 1 | 5 / 2 | 6 / 2 | 6 / 3 |
| Growth, percent | 0 | 5 | 8 | 9 | 14 | 18 | 21 | 22 | 24 |

The shop is all open from round 12 and the board is full from round 9; from there on only merging adds strength, and it adds a lot: towns of round 10 beat the wall of Brutes of round 8 in 4 of 5 fights and those of round 12 in all, while hardly one of round 8 does. An army has at most 120 bodies, so from round 11 on it takes heavy ones, not more of them.

**Night Agent since he steals from the enemy** (2 January 2027, `answers.py --of 3`): 25% of 72 runs won before (seeds 5, 6 and 7: 17, 29, 29), 47% of 96 now (47, 47, 47). The lab's thief goes through his run fight by fight, as what he is offered hangs on whom he has beaten; the others still shop for a whole run at once. Two units for a win instead of three left him at 20 to 25%, and with units 5% stronger than now he won 61%.

With the bosses that attack from far off, which came in later that day, every hero of the Humans wins less: against Slag and Cinder in round 15 their towns win 18 to 35% of fights, all heroes together 48 to 60%. So he wins 26% of 96 runs there (25, 38, 16), and 12% of 72 by the rule of before (8, 8, 21), beside The Marshal at 21 and Grease Monk at 25%. He is left at the worth of the units in the shop, as it is that round that has to be set anew and not he.

On nine plots, which came after that, the level of the armies has still to be set: all heroes together win 18 to 26% there (seeds 5, 6 and 7, lessons learned anew), he 4 to 8%, The Marshal 4 to 12% and Grease Monk 0 to 8%. Measure him again once it is, and turn `steals` or the numbers in `zombies.stolen.json` only if he is then apart from the other Humans.

## Not in it yet

What is meant to come, and what is there for it:

- **Paths:** a choice between two armies, both seen. `picks` in `sim/zombies.gd` is where the choice would go; `ahead()` is all the view asks.
- **Relics:** a gift for a strong enemy, for the whole run. `settle` knows whom one has beaten.
- **Levels of difficulty:** other armies, or more of each, by a number the run starts with.
- A run is lost when the game is closed, as in Versus.

## Code

| | |
|---|---|
| `sim/zombies.gd` | the run: `sim/rounds.gd` with armies in place of towns, three lives, and a stage that only a win moves on |
| `sim/rounds.gd` | what the two differ in: `ahead`, `stage`, `lives`, `verdict` |
| `R.ZOMBIES` in `sim/rounds_defs.gd` | the file, read: who leads them, their houses, the armies |
| `sim/clash_side.gd` | `n` of a house: how many stand there, whatever its level |
| `view/rounds_view.gd` | `_show_ahead` stands them there while one shops, `_look` has both sides in the picture |
| `tools/rounds_shot.gd` | `build mole 7 mode=zombies army=1`: a picture of round 7 with its second army |
| `tools/lab/zombies.py` | how hard it is |
| `tests/zombies_check.gd` | `-- part=data`, `rules`, `view` |
