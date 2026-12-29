# StarCraft II co-op, as a model

What the co-op mode does, commander by commander and mission by mission, and what we take from it. What we built is in [design.md](design.md).

Facts are from the fan site starcraft2coop.com (Brutal difficulty, level 15 commanders), one page per commander and mission, read on 2026-12-25; its text is CC BY-NC-SA 4.0, and nothing here is copied from it. That site does not list buildings; their numbers are counted from the lists in a [hotkey editor](https://github.com/jcfieldsdev/starcraft2-hotkey-editor) that covers co-op. Marked **(m)**: from memory, not checked. Liquipedia, the Fandom wiki and NamuWiki refuse automated reading.

## The mode

- Two players, each with one of 18 commanders, against scripted waves on a hand-made map. No ladder, no race choice.
- A mission is about 15 to 25 minutes ([guide](https://www.starcraft2.ai/en/guides/co-op)). Difficulty runs from Casual to Brutal, then mutators.
- Each map has one main objective, done several times over, and one kind of bonus objective, done once to three times.

## Commanders

Six from each race. **Units** counts what they can build to fight, heroes and summons apart. **Buildings** counts kinds, one that grows into another (Hatchery, Lair, Hive) once.

| Commander | Race | Units | Buildings | Hero | Defences and special buildings | Top bar | The gimmick |
|---|---|---|---|---|---|---|---|
| Raynor | Terran | 9 | 11 | none | Bunker | 2: Banshee strike, Hyperion | Cheap infantry in bulk; new units drop from orbit at the rally point |
| Swann | Terran | 9 | 11 | the Drakken drill | 3 turrets, the drill | 3: war bots, beam, pulse cannon | A laser drill in the base that shoots across the map, and mech |
| Nova | Terran | 10 | 10 | Nova, in two suits | Raven's gun | 3: drones, airstrike, airlift | Few elite units, bought whole, and a hero who changes role; 100 supply |
| Han and Horner | Terran | 9 | 9 | none | Fighter platforms | 4: mines, strike, fleet, station | Cheap units that pay when they die, and a few great ships |
| Tychus | Terran | 9 outlaws, 5 at once (m) | 9 | every one of them | Turrets two of them set | 2: Medivac, Odin | No army: a gang of heroes and the gear to buy for them |
| Mengsk | Terran | 12 | 12 | none | Bunkers, Earthsplitter guns | 4: conscripts, strike, dogs, nuke | Troops man map-wide guns; loyalty fuels the top bar |
| Kerrigan | Zerg | 7 | 10 | Kerrigan | Omega Worms | in the hero | One hero who wins fights alone, and worms that move the army |
| Zagara | Zerg | 6 | 9 | Zagara | Bile Launcher | in the hero | Endless cheap bodies thrown away; 100 supply |
| Abathur | Zerg | 10, two of them ultimate | 10 | none | Toxic Nests | 2: nests, mend | Kills drop biomass; units grow until they become monsters |
| Stukov | Zerg | 9 | 10 | none | Colonist Compound | 4: beacon, infest, two giants | Free infested walk out for ever to wherever the beacon is |
| Dehaka | Zerg | 12 | 9 | Dehaka | Primal Wurms | 4: wurm, three pack leaders | A hero who eats enemies and levels up; units merge by fighting |
| Stetmann | Zerg | 8 | 12 | Gary | Stetellites | 1, with 3 modes | Zones of ground that speed, heal or charge; wrecks rebuild units free |
| Artanis | Protoss | 8 | 13 | none | none | 4: field, strike, shields, beam | Warps an army in anywhere; a shield saves whoever would die |
| Vorazun | Protoss | 7 | 12 | none | Dark Pylon | 4: pylon, black hole, guard, stop time | Cloaked killers, and 20 seconds of stopped time |
| Karax | Protoss | 6 | 15 | none | 3: cannon, monolith, battery | 4: strikes, lance, haste, beam | Static defences and an orbital gun; dear, tough units |
| Alarak | Protoss | 7 | 11 | Alarak | overcharged buildings | 3: empower, overcharge, death fleet | Sacrifices his own to live and hit harder |
| Fenix | Protoss | 8, and 6 champions | 13 | Fenix, in three suits | none | the suits | Named champions step into ordinary units |
| Zeratul | Protoss | 6 | 10 | Zeratul | Tesseract cannon and monolith | legions, then what he finds | Hunts three artifacts on the map, each a new power |

- **Units:** 6 to 12, 8.4 on average.
- **Heroes:** about half the commanders put one on the field, and it is where their attention goes.
- **Static defence:** most have none or one kind of their own. For Karax and Swann it is the whole plan.
- **Buildings:** 9 to 15, 11 on average: a town hall, gas, supply, one to three that make troops, and the rest to unlock them, improve them or defend. Dehaka, Han and Horner, Tychus and Zagara have the fewest, Karax the most.
- **Supply:** Nova, Tychus, Dehaka and Zeratul have nothing to build for it, so a mode without it is in keeping.
- **Recoveries on the top bar:** 30 to 60 s for the small ones, 180 to 360 s for the great one, which also has a long wait before its first use.

What makes a commander is not the unit list. It is **one rule of the game they break**: where units arrive (Raynor, Artanis), what a kill is worth (Abathur, Stukov, Dehaka), what an army is (Tychus, Nova), what stands still (Karax, Swann).

## Missions

| Mission | The main objective | Bonus | Archetype |
|---|---|---|---|
| Chain of Ascension | Push a champion down a lane into a pit, against the enemy's own | Two flying elementals | Escort, tug of war |
| Malwarfare | Walk a carrier through 5 terminals, 2:45 of holding at each | Download 6 AIs at two beacons | Escort, then reach and defend |
| Cradle of Death | Drive trucks through 4 objectives before a station wakes | Trucks to two outposts | Escort, deliver |
| Mist Opportunities | Guard 5 waves of harvester bots, 60 s each at work | Two extractors | Escort and hold, over and over |
| Temple of the Past | Keep a temple standing until 26:00 | Three stones | Hold the line |
| Miner Evacuation | Guard ships while each one takes off | Two big infested | Reach and defend |
| Lock and Load | Take 5 locks, 30 s each, before the enemy's count fills | One construct | Capture and hold |
| Dead of Night | Burn 151 infested buildings by day (3:30), live through the night (4:00) | A great infested | Destroy, on a day and night clock |
| Rifts to Korhal | Break 10 shards, set by set | Two pirate ships | Destroy in order |
| Scythe of Amon | Break 5 slivers, each kill arming the rest | Escort a prism | Destroy, on a clock |
| Void Thrashing | Kill 10 thrashers in 4 sets before they break a fortress | An archangel | Destroy, to protect |
| Void Launch | Stop 7 waves of shuttles | Escort 3 vessels | Stop what moves |
| Oblivion Express | Stop 9 trains | Two fast trains | Stop what moves |
| The Vermillion Problem | Bring home 20 crystals between floods of lava | A salamander each flood | Collect |
| Part and Parcel | Collect parts to hold off a hybrid, then kill it | Two trains | Collect, destroy |

What they share, and what makes the good ones good:

1. **One verb, three to five times,** each time farther out and against more. The first is a lesson, the last a siege.
2. **A clock everybody can see:** a train, a sun, a lock filling. It says when to be where.
3. **Two places at once.** The objective pulls the army out, attack waves on the base pull it back. First wave at 2:00 to 4:00, then every 2:30 to 4:00.
4. **Bonuses off the road, at about 8 to 12 and 15 to 20 minutes,** short-lived, worth a detour but never needed.
5. **Three or four quiet minutes first,** to open the economy. A second mine is cheap to take and close by.
6. **What is left alone gets worse.** Camps not cleared become part of the next problem.

## What we take

| From co-op | In Pixel Bonk |
|---|---|
| Commanders break one rule each | Three, each breaking a different one: where troops land, what the dead are worth, what an army is |
| Rosters of 6 to 12 cross race lines rarely | Rosters pick from every pack freely |
| Escort (Malwarfare) and the day and night clock (Dead of Night) | One mission built on both: a lantern that rolls by day and must be held by night |
| Attack waves on the base | Raids by day, so walls and guns at home are worth having |
| Workers, two resources, a few buildings | Kept, with no supply, one kind of production building and a panel that trains without looking home |

## Sources

- Commanders: starcraft2coop.com, [Raynor](https://starcraft2coop.com/commanders/raynor), [Swann](https://starcraft2coop.com/commanders/swann), [Nova](https://starcraft2coop.com/commanders/nova), [Han and Horner](https://starcraft2coop.com/commanders/horner), [Tychus](https://starcraft2coop.com/commanders/tychus), [Mengsk](https://starcraft2coop.com/commanders/mengsk), [Kerrigan](https://starcraft2coop.com/commanders/kerrigan), [Zagara](https://starcraft2coop.com/commanders/zagara), [Abathur](https://starcraft2coop.com/commanders/abathur), [Stukov](https://starcraft2coop.com/commanders/stukov), [Dehaka](https://starcraft2coop.com/commanders/dehaka), [Stetmann](https://starcraft2coop.com/commanders/stetmann), [Artanis](https://starcraft2coop.com/commanders/artanis), [Vorazun](https://starcraft2coop.com/commanders/vorazun), [Karax](https://starcraft2coop.com/commanders/karax), [Alarak](https://starcraft2coop.com/commanders/alarak), [Fenix](https://starcraft2coop.com/commanders/fenix), [Zeratul](https://starcraft2coop.com/commanders/zeratul)
- Buildings: [starcraft2-hotkey-editor](https://github.com/jcfieldsdev/starcraft2-hotkey-editor), its page of units and structures for each commander
- Missions: starcraft2coop.com, [the list](https://starcraft2coop.com/missions) and a page for each
- The mode: [ReplayDojo's co-op guide](https://www.starcraft2.ai/en/guides/co-op), [a player's one-line summaries](https://us.forums.blizzard.com/en/sc2/t/co-op-commanders-in-a-nutshell/27305)
