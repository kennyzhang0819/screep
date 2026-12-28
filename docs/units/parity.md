# StarCraft II parity

Every army unit of StarCraft II's ladder game and the unit here that does its job. Names, looks and numbers are our own; the gimmick is what must match. The jobs of all our units are in [roles.md](roles.md), the newest ones' rules in [kits.md](kits.md).

All 49 can be bought in rounds (`data/rounds/houses.json`); `check_data` in `tests/rounds_check.gd` keeps it so.

## Terran (16)

| Source | Ours | The gimmick |
|---|---|---|
| Marine | Archer (`archer`) | Stims itself |
| Marauder | Sapper (`sapper`) | Slowing shells, made for heavy targets |
| Reaper | Raider (`raider`) | Jumps walls, throws charges that knock back, heals at rest |
| Ghost | Marksman (`marksman`) | Unseen sniper; one great aimed shot, a blast that takes shields and energy, and a nuke (a path of the Archer) |
| Hellion | Buggy (`buggy`) | Fast, burns a line |
| Hellbat | Flamer (`flamer`) | Short fire cone |
| Widow Mine | Snap Mine (`snapmine`) | Burrowed underfoot, one guided missile; seen while it reloads |
| Siege Tank | Howitzer (`howitzer`) | Sieges for range and splash |
| Cyclone | Rover (`rover`) | Locks on, and fires while moving |
| Thor | Thunderer (`thunderer`) | Heavy barrage (a path of the Walker) |
| Viking | Skyhawk (`skyhawk`) | Flies with long-range missiles, lands as a gun walker |
| Medivac | Ambulance (`ambulance`) | Heals and carries light Humans |
| Liberator | Bomber (`bomber`) | Hits only inside a circle it is set on |
| Raven | Hacker (`hacker`) | Drops auto-guns, shuts one armored unit off, strips armor in an area |
| Banshee | Gunship (`chopper`) | Rockets, and a cloak that drains energy |
| Battlecruiser | Cruiser (`cruiser`) | Small lasers, also while moving, and one colossal shot |

## Zerg (15)

| Source | Ours | The gimmick |
|---|---|---|
| Zergling | Dire Wolf (`wolf`) | Small, fast, cheap, two for one |
| Baneling | Puffer (`puffer`) | Rolls in and bursts |
| Roach | Snapper (`snapper`) | Tough and cheap; burrows to heal fast |
| Ravager | Bile Toad (`toad`) | Lobs bile over the line |
| Hydralisk | Quillback (`quillback`) | High damage, thin body |
| Lurker | Burrower (`croc`) | Burrowed, its spines tear a line |
| Queen | Nurse Bee (`nurse`) | Heals, hurries beasts near it, stings (flies, unlike hers) |
| Infestor | Sporecap (`sporecap`) | Fungus roots and hurts a crowd; takes a strong enemy over; coughs up short-lived shooters |
| Swarm Host | Brood Nest (`nest`) | Hatches short-lived young |
| Ultralisk | Rhino (`rhino`) | Big, armoured, cleaves |
| Mutalisk | Glaive Bat (`bat`) | Bouncing glaive |
| Corruptor | Blightwing (`blightwing`) | Breaks heavy targets, corrupts what it hits |
| Brood Lord | Brood Moth (`moth`) | Very long range; every shot leaves a larva that fights |
| Viper | Bloodsucker (`mosquito`) | Yanks one body out of the crowd, blinds ground guns, poisons flyers; drinks from its own |
| Overseer | Gazer (`gazer`) | Sees, sends an impostor, and carries light Beasts (the Overlord's job) |

## Protoss (18)

| Source | Ours | The gimmick |
|---|---|---|
| Zealot | Thornblade (`thornblade`) | Charges in |
| Stalker | Bramble Strider (`bramble`) | Blinks |
| Sentry | Bulb Ward (`bulb`) | Armours allies, raises a wall, makes mirages of an ally |
| Adept | Glaive Fern (`glaive_fern`) | Sends a shade and swaps to it |
| High Templar | Sporecaller (`sporecaller`) | Frail; a storm that melts a crowd, and a spell that burns a caster by his own energy |
| Dark Templar | Nightthorn (`nightthorn`) | Always unseen, enormous slow cuts |
| Immortal | Ironbark (`ironbark`) | Anti-heavy cannon and a barrier |
| Colossus | Sun Reed (`sun_reed`) | Strides over anything, sweeps a wide row |
| Disruptor | Burstpod (`burstpod`) | A rolling ball that goes off |
| Archon | Elder Bloom (`elder_bloom`) | Nearly all shield, area damage (hero) |
| Observer | Watchpod (`watchpod`) | Unseen eye; stands still to see farther |
| Warp Prism | Seed Gate (`seed_gate`) | Brings new units in: spawns Thornblades for a while |
| Phoenix | Kite Bloom (`kite_bloom`) | Fast double shots, also while moving; lifts one body |
| Void Ray | Dew Lens (`dew_lens`) | Beam that heats up; aligns against heavy |
| Oracle | Snapvine (`snapvine`) | Close beam against light, stasis trap, a light that exposes and shows who hides |
| Tempest | Storm Lotus (`storm_lotus`) | The longest reach, for heavy targets |
| Carrier | Pollen Mother (`pollen_mother`) | Drones do the fighting (hero) |
| Mothership | Canopy Ark (`canopy_ark`) | Hides the allies under it, slows time (hero) |

## What still differs

- Bugs do not cloak, so detectors make the bugs they see take more damage. Ghouls fly, but units made against flyers have no bonus against them yet: they are strong against heavy bugs.
- Who fires on the move: the Cruiser, the Kite Bloom and the Rover (with its paths), as their sources do; Pollen Mother's drones fight wherever she flies. Everyone else stops to shoot.
- What hits only the ground there hits only the ground here (`"hits": "ground"`), splash, cones, bursts and mines included: Sapper, Raider, Buggy, Flamer, Howitzer, Gunship, Lancer, Snapper, Bile Toad, Burrower, Brood Moth, Sky Eagle, Glaive Fern, Ironbark, Sun Reed, Snapvine, Burstpod, their paths, the landed Skyhawk, the Bomber on its circle, and every blade on the ground. What hits only the air there (Viking, Corruptor, Phoenix, Liberator in flight) hits both here, since only Ghouls fly, and not before round 5.
- The casters (Infestor, Ghost, High Templar, Viper, Raven, Sentry, Oracle) have all their spells. Other second abilities were left out, among them the Battlecruiser's jump and the Mothership's recall. Abilities can be moved between units by their JSON alone, so that nobody stays an obvious copy: [kits.md](kits.md#abilities-and-moving-them-between-units).
- The upgrades bought at buildings do not exist; paths take their place. The units added last have no paths yet.
