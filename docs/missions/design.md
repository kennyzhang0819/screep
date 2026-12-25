# Missions: commanders and the Lantern Road

Play on the title page. Pick a commander, open an economy, and take one long mission from start to end, modelled on StarCraft II's co-op ([research.md](research.md)). An experiment beside the squad run, played alone for now. All numbers are in `data/missions/`, `data/commanders/` and `sim/mission_defs.gd`; those here are to explain the design, not to be kept in step.

## The shape of a mission

- **Commander:** a roster of its own, drawn from any pack; one rule of the game it breaks; three powers on the top bar; its own rolls, town and defences.
- **The base rolls, the town decides.** Nothing is trained one by one: the base has reels, and what stops on them is who comes. Nothing is picked from what comes up either. All the choices are in what is built and where ([below](#the-town)).
- **No workers.** Copper and oil come from miners and pumps that are put down like any building and work by themselves. Nobody builds: a building comes up where it was put.
- **Small is many, big is one.** Miners and guns take one cell, houses and pumps two by two, halls three by three. A player ends a mission with about thirty miners, ten houses and four halls. No supply and no tech tree.
- **More micro than macro.** With nothing selected the command card is the base's, so rolling takes one key wherever the camera is, and the reels show over the card whatever is selected. Troops gather at the Lantern unless a rally point is set.
- **Light:** the base, every burning beacon and the Lantern light the ground round them. That is where things can be built, and where troops and buildings nobody has hurt for 5 s mend.

## Lantern Road

*The dead climb out of a wound in the earth. Take the Lantern to it and burn it shut. It rolls by day; by night they come for its light.*

The land is stone decks at two heights over a dark void ([maps.md](maps.md)): four high ones in a row along the north (home, the chapel, its far half across a bridge, the Wound), and before them two low ones with a gorge between and a road round the south. The rails go down, up, over the bridge, down and up again.

- **High ground.** Shooters there reach a tile farther at whoever stands lower. The first and the third beacon each have a lookout beside them, a small high deck for shooters and guns.
- **Ways in.** Home has two stairs to guard; the chapel hill has one, and the bridge. Three ways lead across the gorge: the bridge the rails use, a footbridge a few troops can hold, and the road round its south end.
- **Gaps.** Pits and the gorge stop feet, not shots or flyers.

Two verbs in turn, three times over, each time farther out and against more: **escort** by day, **hold** by night. Then the last stand.

| | Until | What happens |
|---|---|---|
| Day 1 | 4:00 | Lay the first miners, clear the rails, take the Lantern down to the vale. A small raid on the base |
| Night 1 | 6:00 | Hold the first beacon, from two sides |
| Day 2 | 9:15 | Up the stairs to the chapel. **Bonus: the oil cellar** in the south-west. Take it, and the Lantern burns whatever comes near |
| Night 2 | 11:30 | Hold the hill: its stairs on one side, the bridge on the other |
| Day 3 | 14:45 | The long haul over the bridge and down into the basin. **Bonus: the Bell** in the south-east. Break it, and a third of the horde stays down to the end |
| Night 3 | 17:30 | The worst night, in the lowland, with ghouls, callers and hulks |
| Day 4 | about 18:50 | Up the pass to the Wound |
| Last stand | about 20:50 | Two minutes of fire while everything left comes for the Lantern, the Gravemaw first |

- **The Lantern** rolls along its rails by day, once sent (G), while a troop of yours is within 7 tiles and no zombie is awake within 4.5. It docks at a beacon, lights it, and rests there till morning: one stretch a day, so the nights always come where they were made for. Caught between beacons at dusk it stops, has to be held in the open, and the day after goes on catching up.
- **A burning beacon** is more ground to build on: guns for its night, or houses whose beasts then come out close to the front.
- **Sleepers** stand along the rails and round the bonuses. Somebody within 6.5 tiles wakes the whole camp; with nobody left to fight it goes back to its place and to sleep. At dusk those on the stretches already travelled get up and join the horde, so a spare minute by day is worth a camp by night.
- **Raids** come for the base once a day, called out 12 s ahead, and a few zombies go there every night. That is what guns at home are for.
- **Dawn** burns away what is left of the horde.
- **Lost** when the base or the Lantern falls. **Won** when the Wound is shut.
- **Out of days:** a player who falls behind gets the third night again, a quarter bigger each time.

Which archetypes it uses: escort a moving objective, reach and defend, hold the line (the road and the nights); capture and hold, destroy a target (the bonuses); a timed last stand.

## The town

Modelled on nothing in StarCraft II. It is the squad run's rolling, with the odds laid out on the ground.

**Miners and pumps** (one cell, and two by two) bring in half a copper or half an oil a second each. Every one there is makes the next a little dearer (2 copper a miner, 20 a pump), so there is no cap, only a point where the next one pays back too late. A building stays in the hand after a click, and a stroke with the button held lays a row.

**Houses** (two by two) decide who comes. A reel has faces: two each of the commander's two basic troops, and one more for every house of a troop. The tooltip of a house says what the odds are and what they would be. A copy makes the next of its own kind dearer, not the others.

**Halls** (three by three) are the only ones of their kind. Most have a range, shown as a ring, and lift what stands in it, so they compete with one another for the ground round them:

| Lifts | The Marshal | The Shepherd | The Fence |
|---|---|---|---|
| Miners and pumps: half as fast again | Smelter | Milk Den | Counting House |
| Houses | Drill Yard: one in three of their troops comes a rank higher | Scent Post: the same | Tavern: each counts twice |
| Guns: 40% more damage. And all troops deal 15% more and take 1 less from every hit | Armory | Bone Altar: no guns, but what falls in its (wide) range is worth twice the souls | Chop Shop |
| No range | War Room: one more reel on every Muster | Brood Pit: the same on every Litter | Clinic: the fallen are back in 15 s, and all heal |

| | The Marshal | The Shepherd | The Fence |
|---|---|---|---|
| Main roll | **Muster:** three reels | **Litter:** three reels, wolves in twos and puffers in threes | **Hire:** one reel, whoever stops on it joins |
| Second | **Heavy Lift:** one Walker or Howitzer | **Great Beast:** one Rhino or Mammoth | **Score:** one reel, a promotion or gear for whoever it is |
| Small | **Straggler:** one reel of the Muster | **Runts:** one reel of the Litter | **Bet:** copper, oil, all powers ready, or nothing |
| The base's own faces | Guard, Archer | Dire Wolf, Quillback | every outlaw he has not |
| Houses | Range (Archers), Infirmary (Medics), Fire Hall (Flamers), Motor Pool (Walkers, Howitzers, seldom) | Kennel (Dire Wolves), Puffer Pit, Nurse Comb (Nurse Bees), Great Den (Rhinos, Mammoths, seldom) | Safehouse (a bed for one more), Gun Locker and Still (one half of the gang likelier, and better at what it does), Dice Den (more to win on a Bet) |

| | The Stoker | The Architect | The Gardener |
|---|---|---|---|
| Lifts miners and pumps | Flue | Sundial | Rain Bowl |
| Lifts houses | Stamp Mill, and machines that fall burst | Orrery | Graft Tree, and roots take 30% off every hit |
| One more reel | Casting Pit, and shells lie longer | Loom, and a web gives its light back | Seedbed |
| Stronger troops | Bellows, and guns in its range | Lattice, the same, and longer threads | Bower, and rooted shooters reach farther |
| The base's own faces | Pillbug, Borer, Ant Lion | Prism Strider, Crescents, Bulwark | Twinbud, Thornblade, Bulb Ward |
| Houses | Roll Yard (Pillbugs), Drill Nest (Borers), Gun Brood (Mantis, Scorpion), Great Mould (Hammerclaw, Firefly) | Mirror Court (Crescents), Prism Bed (Prism Striders), Halo Shrine (Halo, Bulwark), Ring Dock (Dial, Heron, Moon Barque) | Twin Bed, Thorn Ring, Spore House (Sporecaller, Bulb Ward), Old Grove (Ironbark, Sun Reed, Dew Lens) |

- **Three of a kind** (or more) on one roll come a rank higher: 1.8 times the health and damage. A town of one house makes that likely, a mixed one gives an army that can do everything.
- **The base takes five rolls,** and one spins at a time. What spins cannot be taken back.
- **Where a house stands matters twice over:** in the ring of a Drill Yard, and because the Shepherd's beasts come out of the very house whose face it was. The Marshal's pods land at the rally point whatever the house.
- **Zombies break buildings** like anything of ours, and what a building did is gone with it. Raids come for the base, so miners on the outside are the first to go.
- **Nobody is born walled in:** troops come out at the nearest floor from which there is a way to the Lantern.

## The commanders

The first three. The Stoker, the Architect and the Gardener, and what each army is made of and looks like, are in [commanders.md](commanders.md).

The first three. The Stoker, the Architect and the Gardener, and what each army is made of and looks like, are in [commanders.md](commanders.md).

| | The Marshal | The Shepherd | The Fence |
|---|---|---|---|
| Fantasy | A line that does not break | The dead get up for him | A gang, not an army |
| **The rule he breaks** | **Where troops land.** Everyone he rolls comes down in a pod at the rally point, on any lit ground | **What the dead are worth.** Each one that falls is a soul, and souls, not time, pay for his powers | **What an army is.** Only outlaws, as many as he has beds for, each a hero with ranks and gear |
| Learned from | Raynor, Swann | Stukov, Dehaka, Zagara | Tychus |
| Attention goes to | where the line stands | one hero in the thick of it | five abilities |
| Troops | Guard, Archer, Medic, Flamer, Howitzer, Walker | himself; Dire Wolves, Puffers, Quillback, Rhino, Nurse Bee, Mammoth | Harpooner, Grease Monk, Fuse Sister, Sage, Night Agent, Warden, Iron Sergeant |
| Z | **Shelling:** nine shells on a spot | **Get Up:** the fallen round a spot rise on his side | **Getaway:** the gang steps out of smoke anywhere |
| X | **Steel Rain:** pods with guards and conscripts, for a minute | **Grave Fog:** hurts and slows | **Bribe:** zombies turn on each other |
| C | **War Engine**, for a minute | **The Matron**, for a minute | **Stolen Cruiser**, for a minute |
| Defences | Autogun, Mortar | Whip Worm and Brood Nest: alive, so they can get up and follow | Laser, Coil |
| From the start | troops on Hold dig in, pods land with a blast | | |

- **The Shepherd himself** is sturdier than the hero of a squad run, raises the zombies that fall near him, and grows twice as he gathers souls. When he falls he is back at the warren after 40 s.
- **Outlaws:** there is a bed for two at first, and one more with every Safehouse, up to all seven. They answer to 1 to 7 in the order they were hired. A score is a promotion for one of them, or after two promotions the gear that is only his. Whoever falls is back after 40 s with rank and gear.

## Controls

Those of the squad run ([../sc2-controls.md](../sc2-controls.md)), and:

| Key | |
|---|---|
| The keys on the command card | what its button does. The card is four by four. With nothing selected it is the base's, and each of its rows is a row of the keyboard: Q E R the rolls, T the rally point; Y U I O the houses; H J K L the halls; V a miner, B a pump, N M the guns. Troops have a card of their own: M move, Y stop, H hold, P patrol, A attack (F when WASD moves the camera), Q E R L their abilities |
| Shift with a roll | as many as fit |
| With a building in the hand | the ground it could stand on is lit up, with the rings that would lift it; a click puts it down, a stroke lays a row, a right-click or Escape puts it away |
| T, or a right-click, with the base selected | the rally point: a spot, or the Lantern to follow it |
| Delete | take a building down, for 60% of its price |
| Z, X, C, then a click | the powers, anywhere on the map or on the small map |
| G | send the Lantern on, or hold it |
| Space | look at the Lantern; twice, at the base |
| Tab | the next kind in the selection, for its abilities |
| F2, F3 | every troop; the base, twice to go there |
| Right-click on a roll on the card, click on a place in the queue | take one order back, unless it spins already |

Buildings and the Lantern are selected like units: a click, Shift, a double click for all of a kind, control groups, Tab. A box takes troops, else buildings. An attack order on the Lantern or the base only sends troops there, since losing either loses the mission.

## Code

- **Sim:** `sim/mission.gd` extends `sim/squad.gd`, so orders, abilities, zombies and every unit work as in a run. The land comes as cells with a height each (`height`, [maps.md](maps.md)). Bodies find their way with the engine's A* (`trail`, `lead`) instead of the run's flow field, 0.05 ms a path on this map. `mission_works.gd` is the town (where things can stand, `plot`; what rings give, `relift`; what nodes bring), how troops come in, and outlaws coming back; `mission_rolls.gd` what is on the reels (`faces`), rolling and paying out; `mission_plot.gd` the clock, the Lantern, sleepers, hordes and bonuses; `mission_powers.gd` the powers, `mission_knacks.gd` what only one commander does.
- **Buildings, guns and the Lantern** are bodies in `sim.turrets` with `of` (core, node, house, hall, gun, lantern), so zombies go for them by themselves. `sim.freeze()` and `thaw()` keep a whole mission as bytes.
- **View:** `view/mission_view.gd` extends `view/squad_view.gd`; `mission_hud.gd` (the console and the text over the game), `mission_orders.gd` (the command card: its buttons, their keys and what they do), `minimap.gd`, `land.gd` (the ground and its lamps), `night.gd` (the dark, a shader in whole art pixels), `briefing.gd` (the page where a commander is picked).
- **Art:** `missions.py`, `missions_more.py`, `annexes.py` and `town_*.py` in `tools/pixel/rich/`, `commands.py` for the icons of orders, and `tools/maps/` for the land.
- **A new house or hall** is an entry in a commander's `houses` or `halls`: `faces` (troop: how many; `on` names rolls other than those of his own troops), `beds`, `reels`, `gives` (ids of his `upgrades`), `ring` ({reach, on, more or rank}). It needs a sprite as wide as it stands (32 or 48 pixels) that keeps to its ground, since they stand wall to wall. The numbers all commanders share (miners, pumps, sizes) are in `sim/mission_defs.gd`.
- **A new commander** is a file in `data/commanders/` and its id in `COMMANDER_IDS`; a new kind of power needs a branch in `mission_powers.gd`. **A new mission** on the same verbs is a script in `tools/maps/` for its land and a file in `data/missions/` for its beacons, gates, camps, and the days and nights.
- **Tests:** `tests/mission_check.gd` (`-- part=data`, `works`, `plot`, `powers`, `view` side by side; `-- full marshal` plays the whole mission with the scripted player, `sim/mission_bot.gd`, and fails when it does not win in 18 to 25 minutes). A script error anywhere counts as a failure.
- **To see it:** `tools/mission_shot.gd` (its header lists the options) and `tools/mission_trace.gd`, which prints a mission minute by minute and saves states to take pictures of.

## Not done

- **A second player.** Nothing stands in for the ally of co-op, so there is one front at a time by day.
- **Balance.** Only checked with the scripted player, which uses abilities and powers but no other micro, and builds by a fixed plan.
- **Sound**, as in the rest of the game.
- **More missions:** collect against a flood, stop what moves.
