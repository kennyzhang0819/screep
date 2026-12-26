# Matches: one commander against another

Play on the title page. Pick a commander and whom to fight, build behind your line, and bring down the other base. The houses send troops by themselves, and the troops march, fight and cast by themselves: a player builds, chooses, and watches it work. Meant for two players; for now a scripted commander sits on the other side. All numbers are in `data/commanders/`, `data/missions/lane.json` and `sim/mission_defs.gd`; those here explain the design and are not kept in step. None of them has been balanced.

It began as StarCraft II co-op against zombies (escort a Lantern, a formation of slots that came in as waves, three powers a commander). All of that is gone; [research.md](research.md) is what it was modelled on, and git has the rest.

## The match

The rules follow StarCraft II's arcade games, Nexus Wars most of all, where buildings send the troops, with the middle and the tiers of Direct Strike ([arcade.md](arcade.md)).

- **The land** is one long straight strip, 168 cells from end to end ([maps.md](maps.md)), the same from both sides. A gold line on each side marks how far its commander builds: anywhere behind it. Whoever a full town shuts in steps over the houses.
- **A house** makes one kind at a time, chosen from its one to three: a Barracks sends Line Rifles or Shieldmen. Its clock goes round and somebody comes out of its door, for nothing. A better kind takes longer. Another choice starts the clock again; the next house like it begins with the last choice.
- **An army** is 80 troops at most. Past that, whoever is ready waits in the house.
- **Waves:** troops gather before their line and set out together on every second payday (30 s). One by one they would only feed the bunkers.
- **Troops** go for the other base and fight whatever is on the way. Healers, the unarmed and heroes keep behind the first of the army, guns set up where the fight is, and whoever has an ability uses it. The same hand leads both sides (`sim/mission_auto.gd`).
- **Bunkers:** two before each line. They cannot be built again, and breaking one pays 120.
- **The base** has a gun that covers most of its own ground, so whoever is pushed back can build again.
- **Won** when the other base falls. From 15 minutes on the base of whoever does not hold the middle loses health, faster and faster, so two even armies cannot stall a match past 25 minutes.

## Money

One money, copper, and it comes as one lump on a beat: **a payday every 15 s**, with a bar that fills towards it.

| What pays | A payday | Pays for itself in |
|---|---|---|
| Nothing at all | 45 | |
| A miner (50, each 3 dearer) | 3 | about 4 minutes, later as they get dearer |
| A pump (150, each 75 dearer, 4 at most) | 11 | 3 to 9 minutes: Direct Strike's gas |
| A house | 1 for every 25 it cost | about 6 minutes, and it sends troops all the while |
| Holding the middle | 20 | |
| A tier (300, then 700) | nothing | |

- **The middle** belongs to whoever has more fighters past it, and stays theirs until the other side has more. The plate there takes their colour.
- **Kills** pay at once, by how long the fallen one's house took to make him: 3 for a Shieldman, 10 for an Old Mammoth. So feeding weak troops into a strong army makes the enemy rich.
- **Tiers** are bought once, from the base, and open the stronger kinds of every house: tier 2 the middling, tier 3 the heavy.
- So every copper goes against every other: miners and pumps pay later and leave you weak now, houses do a little of both, a tier is strength without income, and the army itself earns by where it stands.

## The commanders

Each has four houses (the Fence three), his own troops ([commanders.md](commanders.md)) and one rule of his own:

| | His rule |
|---|---|
| Marshal | whoever stands and fights for 1.5 s digs in, and takes 35% less |
| Shepherd | leads his herd himself; enemies that fall near him get up on his side, and he goes up a rank after 25 and 80 of them |
| Fence | a house keeps one outlaw: every round of its clock teaches him, up two ranks and then to gear of his own, or brings him back |
| Stoker | a machine that falls gets up again after 9 s, once, at half health |
| Architect | machines close to one another hang in a web and hit harder |
| Gardener | plants that stand still take root, shoot farther and heal; the Root Smith fights with them |

## Controls

| | |
|---|---|
| Q E R T | with nothing selected, the houses; with a house selected, whom it sends |
| V, B, G | a miner, a pump, the next tier |
| With a building in the hand | the free ground is lit; a click puts it down, a stroke lays a row, a right-click or Escape puts it away |
| A click or a box | selects houses (a box prefers them to miners), Shift, double click, control groups and Tab as in the squad run |
| A click on a kind over the card | every house that sends it |
| Delete | takes a building down for 60% of its price, all of it while it is going up |
| Space | where the armies meet; twice, the base |
| F3 | the base |

**Orders to troops** are switched off by `MICRO` in `sim/mission_defs.gd`. Set it to true and everything of the squad run is back: select, move, attack, Hold, patrol, abilities, F2. A unit given an order is `led` and no longer acts by itself.

## Code

- **`sim/duel.gd`** is the match. It holds two sides and steps them through the parts of a tick in turn, the other one first every other tick. Whatever a player does goes through `give(seat, command, args)`.
- **`sim/mission.gd`** is one side, and extends `sim/squad.gd`. The trick that lets every unit and kit of the squad fight a commander: each side has the other's bodies as its `bugs`. They are stand-ins with the same ids that follow the real bodies (`watch`), so `near`, targeting, splash and abilities work as they do on zombies. What a kit does to a stand-in reaches the body: damage through `_hurt_bug` (its own side takes off armor, shields and bark), throws through `pass_on`, and stuns, slows, roots, fear and taunts stay on the stand-in, where the body's side looks them up (`_grip`). `M.enlist` puts every unit and building into `D.BUGS`, where the squad's rules look up whom they fight.
- **`sim/mission_works.gd`** is the town, `mission_auto.gd` what troops do by themselves, `mission_knacks.gd` each commander's rule, `mission_rival.gd` the scripted commander.
- **`view/mission_view.gd`** extends `view/squad_view.gd`. It draws the other army with the very code that draws ours: `_as_rival` exchanges the sim, the effects and the dress (`PART`) and puts them back. Bodies of both are sorted together. Art and looks are kept for each army (`Rich._worns`, `Flair._closet`), so changing sides costs next to nothing.
- **HUD:** `mission_hud.gd`, `mission_orders.gd` (the card and its keys), `minimap.gd`, `briefing.gd` (the page where a commander and his enemy are picked).

**A new house** is an entry in a commander's `houses` with `makes`; every kind in it needs a `roster` entry with `every`, the seconds it takes. It needs a sprite 32 pixels wide that keeps to its ground. A kind whose mode lets it fly or land would need more: the other side knows a body only by its kind.

## Towards two players

A match is deterministic: the same commanders, seed and commands on the same ticks are the same match, which `check_same` plays through. So two machines need to exchange only commands and the tick they are for (lockstep), and can compare `Duel.print_of()` to see that they agree. The view already takes a `seat`. Still to do: the connection itself, a delay of a few ticks before a command counts, a lobby, and what happens when somebody leaves. Different processors may round differently, which has to be tried.

## The scripted commander

It has the same money and commands as a player, picks one of three plans (`rush`, `steady`, `greedy`: so many miners, pumps, tiers and houses in this order, then more of the same), and gives the houses of a kind each of its troops in turn. It looks at nothing the player does.

## Tests and tools

- `tests/mission_check.gd` (`-- part=data`, `rules`, `kinds`, `view` side by side: ten seconds; `-- full part=0` to `part=5` play a whole match each, up to five minutes). A script error anywhere counts as a failure.
- `tools/mission_trace.gd` prints a match between two scripted commanders, `tools/mission_shot.gd` takes a picture of one (their headers list the options).

## Not done

- **Balance.** Only the length was looked at: matches between scripted commanders take 5 to 20 minutes. Some pairs are lopsided: the Fence loses most.
- **Fog.** Both sides see everything but what hides.
- **Sound**, as in the rest of the game.
