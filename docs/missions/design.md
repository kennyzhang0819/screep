# Missions: commanders and the Lantern Road

Play on the title page. Pick a commander, open an economy, and take one long mission from start to end, modelled on StarCraft II's co-op ([research.md](research.md)). Ideas from its arcade games are in [arcade.md](arcade.md). An experiment beside the squad run, played alone for now. All numbers are in `data/missions/`, `data/commanders/` and `sim/mission_defs.gd`; those here are to explain the design, not to be kept in step.

## The shape of a mission

- **Commander:** a roster of its own, drawn from any pack; one rule of the game it breaks; three powers on the top bar; its own row of slots, town and defences.
- **The formation comes by itself.** Nothing is trained or rolled one by one: the base has a row of slots, the player says who stands in each, and every so many seconds the whole row comes in, for nothing. What is built opens slots, lets troops into them and makes slots stronger ([below](#the-formation)).
- **No workers.** Copper and oil come from miners and pumps that are put down like any building and work by themselves. Nobody builds: a building comes up where it was put.
- **Small is many, big is one.** Miners and guns take one cell, houses and pumps two by two, halls three by three. A player ends a mission with about thirty miners, ten houses and four halls. No supply and no tech tree.
- **More micro than macro.** The slots stand over the command card whatever is selected, so changing one takes two clicks wherever the camera is. Troops gather at the Lantern unless a rally point is set.
- **Fog:** what nobody of ours looks at is dim and hides its zombies, on the small map too; what was never seen is dimmer still. Troops see 8.5 tiles, flyers 10.5, buildings 7, the base 13, lights a tile past their light. Night is only a shade darker than day.
- **Light:** the base, every burning beacon and the Lantern light the ground round them. That is where things can be built, and where troops and buildings nobody has hurt for 5 s mend.

## Lantern Road

*The dead climb out of a wound in the earth. Take the Lantern to it and burn it shut. It rolls by day; by night they come for its light.*

The land is stone decks at two heights over a dark void ([maps.md](maps.md)): four high ones in a row along the north (home, the chapel, its far half across a bridge, the Wound), and before them two low ones with a gorge between and a road round the south. The rails go down, up, over the bridge, down and up again.

- **High ground.** Shooters there reach a tile farther at whoever stands lower. The first and the third beacon each have a lookout beside them, a small high deck for shooters and guns.
- **Ways in.** Home has two stairs to guard; the chapel hill has one, and the bridge. Three ways lead across the gorge: the bridge the rails use, a footbridge a few troops can hold, and the road round its south end.
- **Gaps.** Pits and the gorge stop feet, not shots or flyers.

Two verbs in turn, three times over, each time farther out and against more: **guard it on the road** by day, **hold** by night. Then the last stand.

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

- **The Lantern** keeps to a timetable (`leaves` in the mission) and waits for nobody: it leaves at its time every day, with or without troops, through whoever is in the way. It docks at a beacon before dusk, lights it, and rests there till morning. The objective counts down to its leaving. The player's job is to have the road clear and to keep up.
- **A burning beacon** is more ground to build on: guns for its night, or houses whose beasts then come out close to the front.
- **Sleepers** stand along the rails and round the bonuses. Somebody within 6.5 tiles wakes the whole camp; with nobody left to fight it goes back to its place and to sleep. At dusk those on the stretches already travelled get up and join the horde, so a spare minute by day is worth a camp by night.
- **Raids** come for the base once a day, called out 12 s ahead, and a few zombies go there every night. That is what guns at home are for.
- **Dawn** burns away what is left of the horde.
- **Lost** when the base or the Lantern falls. **Won** when the Wound is shut.

Which archetypes it uses: escort a moving objective, reach and defend, hold the line (the road and the nights); capture and hold, destroy a target (the bonuses); a timed last stand.

## The formation

Closest to StarCraft II's Direct Strike, with a town that changes the row. A wave costs nothing: copper and oil go into the town.

Every commander has a gimmick in `slots` of his file, and two of his halls play on it:

| | Slots | A wave every | His row | Halls that change it |
|---|---|---|---|---|
| Marshal | 3 to 8 | 50 s | **Slot 1 leads:** 50% stronger | Drill Yard: slot 2 a rank higher. War Room: slot 3 twice as many |
| Shepherd | 4 to 10 | 40 s | **They breed:** 50% more for every neighbour with the same beast | Brood Pit: 75%. Scent Post: a wave every 32 s |
| Stoker | 4 to 10 | 50 s | **Fuel:** an empty slot makes the one before it 75% stronger | Stamp Mill: 125%. Casting Pit: slot 1 twice as many |
| Architect | 3 to 8 | 50 s | **Light runs down the row:** 10% stronger for every slot in a line that keeps changing, up to 60% | Orrery: 15%, up to 90%. Loom: the last slot twice as many |
| Gardener | 3 to 8 | 50 s | **Slots grow:** 10% more for every wave with the same plant, up to twice as many | Seedbed: 20%, up to 150%. Graft Tree: slot 1 a rank higher |
| Fence | 2 to 8 | 40 s | **A slot is a teacher:** one outlaw each, who learns with every wave, slot 1 twice as fast | Tavern: houses in its range open two slots |

- **How many a slot sends** is the `rate` of its kind in the roster: one a wave, less for the heavy, more for the small. What is left over is saved for the next wave. "Stronger" is health and damage alike.
- **A change counts from the next wave on.** A kind whose last house is gone stays in its slot, but nobody comes.
- **180 troops** is the most an army grows to; a wave past that waits.
- **The Fence:** whoever is taken out of the row goes home with the next wave and keeps rank and gear. After 5, 7 and 9 waves an outlaw goes up a rank, another, and gets his gear. A Dice Den lets him put an Odd Job in a slot: copper, oil, all powers ready, or nothing, every wave.

## The town

**Miners and pumps** (one cell, and two by two) bring in half a copper or half an oil a second each. Every one there is makes the next a little dearer (2 copper a miner, 20 a pump), so there is no cap, only a point where the next one pays back too late. A building stays in the hand after a click, and a stroke with the button held lays a row.

**Houses** (two by two) open a slot each and let their troops into the row. Every one of a kind past the first has 15% more of its troops come, so they are worth building when all slots are open. A copy makes the next of its own kind dearer, not the others.

**Halls** (three by three) are the only ones of their kind. Two or three have a range, shown as a ring, and lift what stands in it, so they compete with one another for the ground round them. The others change the row (above) or teach everybody something:

| Lifts | The Marshal | The Shepherd | The Fence |
|---|---|---|---|
| Miners and pumps: half as fast again | Smelter | Milk Den | Counting House |
| Houses | | | Tavern: each opens twice as many slots |
| Guns: 40% more damage. And all troops deal 15% more and take 1 less from every hit | Armory | Bone Altar: no guns, but what falls in its (wide) range is worth twice the souls | Chop Shop |
| The row | Drill Yard, War Room | Scent Post, Brood Pit | Clinic: the fallen are back in 15 s, and all heal |

| | The Marshal | The Shepherd | The Fence |
|---|---|---|---|
| From the start | Guard, Archer | Dire Wolf, Quillback | Harpooner, Grease Monk, Sage |
| Houses | Range (Archers), Infirmary (Medics), Fire Hall (Flamers), Motor Pool (Walkers, Howitzers) | Kennel (Dire Wolves), Puffer Pit, Nurse Comb (Nurse Bees), Great Den (Rhinos, Mammoths) | Safehouse (a slot, nobody new), Gun Locker (Warden, Iron Sergeant) and Still (Fuse Sister, Night Agent), which open no slot but make one half of the gang better, Dice Den (a slot, and the Odd Job) |

| | The Stoker | The Architect | The Gardener |
|---|---|---|---|
| Lifts miners and pumps | Flue | Sundial | Rain Bowl |
| The row | Stamp Mill, and machines that fall burst; Casting Pit, and shells lie longer | Orrery; Loom, and a web gives its light back | Graft Tree, and roots take 30% off every hit; Seedbed |
| Stronger troops | Bellows, and guns in its range | Lattice, the same, and longer threads | Bower, and rooted shooters reach farther |
| From the start | Pillbug, Borer, Ant Lion | Prism Strider, Crescents | Twinbud, Thornblade |
| Houses | Roll Yard (Pillbugs), Drill Nest (Borers), Gun Brood (Mantis, Scorpion), Great Mould (Hammerclaw, Firefly) | Mirror Court (Crescents), Prism Bed (Prism Striders), Halo Shrine (Halo, Bulwark), Ring Dock (Dial, Heron, Moon Barque) | Twin Bed, Thorn Ring, Spore House (Sporecaller, Bulb Ward), Old Grove (Ironbark, Sun Reed, Dew Lens) |

- **Where a house stands** decides where the Shepherd's beasts come out: at a house that lets their kind in. The Marshal's pods land at the rally point whatever the house.
- **Zombies break buildings** like anything of ours, and what a building did is gone with it. Raids come for the base, so miners on the outside are the first to go.
- **Nobody is born walled in:** troops come out at the nearest floor from which there is a way to the Lantern.

## The commanders

The first three. The Stoker, the Architect and the Gardener, and what each army is made of and looks like, are in [commanders.md](commanders.md).

The first three. The Stoker, the Architect and the Gardener, and what each army is made of and looks like, are in [commanders.md](commanders.md).

| | The Marshal | The Shepherd | The Fence |
|---|---|---|---|
| Fantasy | A line that does not break | The dead get up for him | A gang, not an army |
| **The rule he breaks** | **Where troops land.** Every wave comes down in a pod at the rally point, on any lit ground | **What the dead are worth.** Each one that falls is a soul, and souls, not time, pay for his powers | **What an army is.** Only outlaws, one to a slot, each a hero with ranks and gear |
| Learned from | Raynor, Swann | Stukov, Dehaka, Zagara | Tychus |
| Attention goes to | where the line stands | one hero in the thick of it | five abilities |
| Troops | Guard, Archer, Medic, Flamer, Howitzer, Walker | himself; Dire Wolves, Puffers, Quillback, Rhino, Nurse Bee, Mammoth | Harpooner, Grease Monk, Fuse Sister, Sage, Night Agent, Warden, Iron Sergeant |
| Z | **Shelling:** nine shells on a spot | **Get Up:** the fallen round a spot rise on his side | **Getaway:** the gang steps out of smoke anywhere |
| X | **Steel Rain:** pods with guards and conscripts, for a minute | **Grave Fog:** hurts and slows | **Bribe:** zombies turn on each other |
| C | **War Engine**, for a minute | **The Matron**, for a minute | **Stolen Cruiser**, for a minute |
| Defences | Autogun, Mortar | Whip Worm and Brood Nest: alive, so they can get up and follow | Laser, Coil |
| From the start | troops on Hold dig in, pods land with a blast | | |

- **The Shepherd himself** is sturdier than the hero of a squad run, raises the zombies that fall near him, and grows twice as he gathers souls. When he falls he is back at the warren after 40 s.
- **Outlaws** answer to 1 to 7 in the order they came. Whoever falls is back after 40 s with rank and gear.

## Controls

Those of the squad run ([../sc2-controls.md](../sc2-controls.md)), and:

| Key | |
|---|---|
| The keys on the command card | what its button does. The card is four by four. With nothing selected it is the base's, and each of its rows is a row of the keyboard: Q changes a slot; Y U I O the houses; H J K L the halls; V a miner, B a pump, N M the guns. Troops have a card of their own: M move, Y stop, H hold, P patrol, A attack (F when WASD moves the camera), Q E R L their abilities |
| A click on a slot, or Q | who is to come from it: a key or a click for everybody there is, Delete to leave it empty, B for the next slot, Escape to go back |
| With a building in the hand | the ground it could stand on is lit up, with the rings that would lift it; a click puts it down, a stroke lays a row, a right-click or Escape puts it away |
| Right-click with the base selected | the rally point: a spot, or a unit, a building or the Lantern. New troops follow a unit wherever it goes; when it falls the point stays there |
| Delete | take a building down, for 60% of its price |
| Z, X, C, then a click | the powers, anywhere on the map or on the small map |
| Space | look at the Lantern; twice, at the base |
| Tab | the next kind in the selection, for its abilities |
| F2, F3 | every troop; the base, twice to go there |
| Right-click on a slot | empties it |

Buildings and the Lantern are selected like units: a click, Shift, a double click for all of a kind, control groups, Tab. A box takes troops, else buildings. An attack order on the Lantern or the base only sends troops there, since losing either loses the mission.

## Code

- **Sim:** `sim/mission.gd` extends `sim/squad.gd`, so orders, abilities, zombies and every unit work as in a run. The land comes as cells with a height each (`height`, [maps.md](maps.md)). Bodies find their way with the engine's A* (`trail`, `lead`) instead of the run's flow field, 0.05 ms a path on this map. `mission_works.gd` is the town (where things can stand, `plot`; what rings give, `relift`; what nodes bring), how troops come in, and outlaws coming back; `mission_slots.gd` the formation (`row` says what every slot sends and why, `fill` changes one); `mission_plot.gd` the clock, the Lantern, sleepers, hordes and bonuses; `mission_powers.gd` the powers, `mission_knacks.gd` what only one commander does.
- **Buildings, guns and the Lantern** are bodies in `sim.turrets` with `of` (core, node, house, hall, gun, lantern), so zombies go for them by themselves. `sim.freeze()` and `thaw()` keep a whole mission as bytes.
- **View:** `view/mission_view.gd` extends `view/squad_view.gd`; `mission_hud.gd` (the console and the text over the game), `mission_orders.gd` (the command card: its buttons, their keys and what they do), `minimap.gd`, `land.gd` (the ground and its lamps), `night.gd` (the dark) and `fog.gd` (what is seen; only the view knows of it), both shaders in whole art pixels, `briefing.gd` (the page where a commander is picked).
- **Art:** `missions.py`, `missions_more.py`, `annexes.py` and `town_*.py` in `tools/pixel/rich/`, `commands.py` for the icons of orders, and `tools/maps/` for the land.
- **A new house or hall** is an entry in a commander's `houses` or `halls`: `faces` (the troops it lets in), `beds` (slots it opens, 1 unless said), `gives` (ids of his `upgrades`), `slots` (what a hall lays over the rules of the row, listed at the top of `mission_slots.gd`), `ring` ({reach, on, more}). It needs a sprite as wide as it stands (32 or 48 pixels) that keeps to its ground, since they stand wall to wall. The numbers all commanders share (miners, pumps, sizes) are in `sim/mission_defs.gd`.
- **A new commander** is a file in `data/commanders/` and its id in `COMMANDER_IDS`; a new kind of power needs a branch in `mission_powers.gd`. **A new mission** on the same verbs is a script in `tools/maps/` for its land and a file in `data/missions/` for its beacons, gates, camps, and the days and nights.
- **Tests:** `tests/mission_check.gd` (`-- part=data`, `works`, `plot`, `powers`, `view` side by side; `-- full marshal` plays the whole mission with the scripted player, `sim/mission_bot.gd`, and fails when it does not win in 18 to 25 minutes). A script error anywhere counts as a failure.
- **To see it:** `tools/mission_shot.gd` (its header lists the options) and `tools/mission_trace.gd`, which prints a mission minute by minute and saves states to take pictures of.

## Not done

- **A second player.** Nothing stands in for the ally of co-op, so there is one front at a time by day.
- **Balance.** Only checked with the scripted player, which uses abilities and powers but no other micro, and builds by a fixed plan.
- **Sound**, as in the rest of the game.
- **More missions:** collect against a flood, stop what moves.
