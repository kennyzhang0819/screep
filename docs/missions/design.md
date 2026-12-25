# Missions: commanders and the Lantern Road

Play on the title page. Pick a commander, open an economy, and take one long mission from start to end, modelled on StarCraft II's co-op ([research.md](research.md)). An experiment beside the squad run, played alone for now. All numbers are in `data/missions/`, `data/commanders/` and `sim/mission_defs.gd`; those here are to explain the design, not to be kept in step.

## The shape of a mission

- **Commander:** a roster of its own, drawn from any pack; one rule of the game it breaks; three powers on the top bar; its own worker, buildings, defences and upgrades.
- **Economy:** workers mine **chips** from seams and pump **oil** from wells and carry them to the nearest depot. No supply and no tech tree. One kind of building trains troops, another studies upgrades, the base trains workers and shoots a little, workers set all of them up: four or five kinds of building in all, where a co-op commander has 9 to 15.
- **More micro than macro.** Every building has a queue of its own and is ordered from its own card, as in StarCraft II, but a control group or F3 reaches all of them without looking home. New workers find a seam, and move on when it is dug out. Troops gather at the Lantern unless a rally point is set.
- **Light:** the base, every burning beacon and the Lantern light the ground round them. Only lit ground can be built on, and troops nobody has hurt for 5 s mend in it.

## Lantern Road

*The dead climb out of a wound in the earth. Take the Lantern to it and burn it shut. It rolls by day; by night they come for its light.*

The land is one open landscape ([maps.md](maps.md)): the base on high ground in the south-west, a vale with a graveyard below it, a ruined chapel on a hill, a river gorge with a bridge and a ford, an old foundry in the lowland, and the Wound in a black basin under a waterfall. Shooters on high ground reach a tile farther at whoever stands lower.

Two verbs in turn, three times over, each time farther out and against more: **escort** by day, **hold** by night. Then the last stand.

| | Until | What happens |
|---|---|---|
| Day 1 | 4:00 | Open the economy, clear the rails, take the Lantern down to the vale. A small raid on the base |
| Night 1 | 6:00 | Hold the first beacon, from two sides |
| Day 2 | 9:15 | Up the stairs to the chapel. **Bonus: the oil cellar** in the north-west. Take it, and the Lantern burns whatever comes near |
| Night 2 | 11:30 | Hold the hill, from four sides |
| Day 3 | 14:45 | The long haul over the bridge and down to the foundry. **Bonus: the Bell** in the south-east. Break it, and a third of the horde stays down to the end |
| Night 3 | 17:30 | The worst night, in the lowland, with ghouls, callers and hulks |
| Day 4 | about 18:50 | Up the pass to the Wound |
| Last stand | about 20:50 | Two minutes of fire while everything left comes for the Lantern, the Gravemaw first |

- **The Lantern** rolls along its rails by day, once sent (G), while a troop of yours is within 7 tiles and no zombie is awake within 4.5. It docks at a beacon, lights it, and rests there till morning: one stretch a day, so the nights always come where they were made for. Caught between beacons at dusk it stops, has to be held in the open, and the day after goes on catching up.
- **A burning beacon** is a second base: seams and a well beside it, ground to build on, a place to carry chips to. With a full crew the field at home is dug out after 12 to 13 minutes.
- **Sleepers** stand along the rails, in the graveyard and round the bonuses, on ground gone black. Somebody within 6.5 tiles wakes the whole camp; with nobody left to fight it goes back to its place and to sleep. At dusk those on the stretches already travelled get up and join the horde, so a spare minute by day is worth a camp by night.
- **Raids** come for the base once a day, called out 12 s ahead, and a few zombies go there every night. That is what guns at home are for.
- **Dawn** burns away what is left of the horde.
- **Lost** when the base or the Lantern falls. **Won** when the Wound is shut.
- **Out of days:** a player who falls behind gets the third night again, a quarter bigger each time.

Which archetypes it uses: escort a moving objective, reach and defend, hold the line (the road and the nights); capture and hold, destroy a target (the bonuses); a timed last stand.

## The commanders

What each army is made of and looks like, and three more commanders drawn but not playable yet: [commanders.md](commanders.md).

| | The Marshal | The Shepherd | The Fence |
|---|---|---|---|
| Fantasy | A line that does not break | The dead get up for him | Five outlaws, no army |
| **The rule he breaks** | **Where troops land.** Everything he trains comes down in a pod at the rally point, on any lit ground | **What the dead are worth.** Each one that falls is a soul, and souls, not time, pay for his powers | **What an army is.** Five outlaws at most, each a hero |
| Learned from | Raynor, Swann | Stukov, Dehaka, Zagara | Tychus |
| Attention goes to | where the line stands | one hero in the thick of it | five abilities |
| Troops | Guard, Archer, Medic, Flamer, Howitzer, Walker | himself; Dire Wolves, Puffers, Quillback, Rhino, Nurse Bee, Mammoth | Harpooner, Grease Monk, Fuse Sister, Sage, Night Agent, Warden, Iron Sergeant |
| Z | **Shelling:** nine shells on a spot | **Get Up:** the fallen round a spot rise on his side | **Getaway:** the gang steps out of smoke anywhere |
| X | **Steel Rain:** pods with guards and conscripts, for a minute | **Grave Fog:** hurts and slows | **Bribe:** zombies turn on each other |
| C | **War Engine**, for a minute | **The Matron**, for a minute | **Stolen Cruiser**, for a minute |
| Worker | **Rigger:** stands by what it builds | **Grub:** comes in pairs, and turns into what it builds | **Porter:** never builds, what he buys falls from the sky |
| Defences | Autogun, Mortar | Whip Worm and Brood Nest: alive, so they can get up and follow | Laser, Coil |
| Upgrades | weapons, armor; troops on Hold dig in; pods land with a blast; howitzers reach farther | weapons, armor; more husks for longer; half again the souls; bigger litters | two promotions for every outlaw, then one piece of gear that changes what they do; a doctor; better guns |

- **The Shepherd himself** is sturdier than the hero of a squad run, raises the zombies that fall near him, and grows twice as he gathers souls. When he falls he is back at the pit after 40 s.
- **Outlaws** are hired at the tavern: two places at once, the others at 2:30, 5:30 and 9:00. They answer to 1 to 5 in the order they were hired. Whoever falls is back after 40 s with rank and gear.

## Controls

Those of the squad run ([../sc2-controls.md](../sc2-controls.md)), and:

| Key | |
|---|---|
| The keys on the command card | what its button does: troops, workers and buildings each have a card of their own. M move, Y stop, H hold, F attack, Q E R T F V B N what a building trains or studies, in order |
| Shift with a troop on order | five of them, shared out among the buildings selected |
| Y, or a right-click, with buildings selected | their rally point: a spot, the Lantern to follow it, or for the base a seam |
| Escape, Delete | take back the last order; take the building down, for 60% of its price |
| Z, X, C, then a click | the powers, anywhere on the map or on the small map |
| G | send the Lantern on, or hold it |
| Space | look at the Lantern; twice, at the base |
| Tab | the next kind in the selection, for its abilities |
| F1, F2, F3 | an idle worker; every troop; every works |
| Right-click with workers | a seam to mine, something broken to mend, something unfinished to build, the Lantern to go along and mend it |
| Right-click on a troop or an upgrade on the card, click on a place in the queue | take one order back |

Buildings and the Lantern are selected like units: a click, Shift, a double click for all of a kind, control groups, Tab. A box takes troops, else workers, else buildings. A worker parked beside something broken mends it.

## Code

- **Sim:** `sim/mission.gd` extends `sim/squad.gd`, so orders, abilities, zombies and every unit work as in a run. The land comes as cells with a height each (`height`, [maps.md](maps.md)). Bodies find their way with the engine's A* (`trail`, `lead`) instead of the run's flow field, 0.05 ms a path on this map. `mission_works.gd` is the economy, buildings, training and upgrades; `mission_plot.gd` the clock, the Lantern, sleepers, hordes and bonuses; `mission_powers.gd` the powers.
- **Buildings, guns and the Lantern** are bodies in `sim.turrets` with `of` (core, works, lab, gun, lantern), so zombies go for them by themselves. `sim.freeze()` and `thaw()` keep a whole mission as bytes.
- **View:** `view/mission_view.gd` extends `view/squad_view.gd`; `mission_hud.gd` (the console and the text over the game), `mission_orders.gd` (the command card: its buttons, their keys and what they do), `minimap.gd`, `land.gd` (the ground and what stands on it), `shimmer.gd` (water, and the veins that glow), `night.gd` (the dark, a shader in whole art pixels), `briefing.gd` (the page where a commander is picked).
- **Art:** `tools/pixel/rich/missions.py` and `decor_works.py` for the buildings, `decor_*.py` for what stands on the land, `tools/maps/` for the land itself.
- **A new commander** is a file in `data/commanders/` and its id in `COMMANDER_IDS`; a new kind of power needs a branch in `mission_powers.gd`. **A new mission** on the same verbs is a script in `tools/maps/` for its land and a file in `data/missions/` for its beacons, seams, gates, camps, and the days and nights.
- **Tests:** `tests/mission_check.gd` (`-- part=data`, `works`, `plot`, `powers`, `view` side by side; `-- full marshal` plays the whole mission with the scripted player, `sim/mission_bot.gd`, and fails when it does not win in 18 to 25 minutes). A script error anywhere counts as a failure.
- **To see it:** `tools/mission_shot.gd` (its header lists the options) and `tools/mission_trace.gd`, which prints a mission minute by minute and saves states to take pictures of.

## Not done

- **A second player.** Nothing stands in for the ally of co-op, so there is one front at a time by day.
- **Balance.** Only checked with the scripted player, which uses abilities and powers but no other micro. On Normal it wins with all three, base and Lantern close to whole. On Hard the Shepherd and the Fence win, the Marshal one time in two. The Fence has little left to spend chips on from about minute 15. Hard and Casual only change how many zombies come.
- **Patrol** is not on the command card: the sim has no such order.
- **Sound**, as in the rest of the game.
- **Ideas for more commanders:** the Stoker, the Architect and the Gardener are drawn and planned in [commanders.md](commanders.md). **More missions:** collect against a flood, stop what moves.
