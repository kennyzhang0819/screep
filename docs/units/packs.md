# Unit packs

Units come in three packs, matched to the StarCraft factions: **humans** (Terran: people and the machines they drive), **beasts** (Zerg: animals, monsters and bugs) and **plants** (Protoss: briars, bulbs, mushrooms and walking trees). A player learns one pack's rule at a time (like Super Auto Pets packs). Each pack is one file in `data/squad/packs/` (`humans.json`, `beasts.json`, `plants.json`) holding its units, paths, heroes and bundles. Each pack also has its own way across rooms (docs/units/crossing.md): humans airlift, beasts tunnel through creep, plants regrow along a root network. Catalog rows that fit none are parked as `later`. The tracker is `catalog.csv` (see README.md); the tables below are generated from it.

## Ability budget

There is no fixed limit. The prep phase can be deep: placing several turrets, each with its own key, setting modes and choosing paths is fine, even 20 steps in one room. What stays light is the battle: a wave should not ask for many button presses in one room. So:

- Most units have no button. They use **passive** traits (auras, armor, regen, thorns, taunts, on-death) or nothing.
- Where a unit needs a choice, it is a **mode** set once in the build phase: siege the howitzer, burrow the burrower. Then it is never touched in the wave.
- **auto** abilities fire by themselves (medic mend, titan quake, mammoth stomp) and cost no attention.
- **prep** actions are unlimited: a builder places its turret before the wave and rebuilds it by itself.
- **active** abilities pressed during a wave are kept few per room. A pack has a handful at most; a hero has one.

## The packs

| Pack | Rule it teaches | Base units | Heroes (500 / 1000) | In-wave actives (Q) |
|---|---|---|---|---|
| humans | positioning (melee in front, ranged behind) and structures set before the wave | guard, archer, flamer, medic, sapper; chemist, welder, mechanic, astronaut, bombardier | warden, sage / - | archer volley, sapper charge, warden rampart, sage nova (builder Q is a prep action) |
| beasts | beasts look after themselves: pull a hurt one back, don't heal it; creep lets them tunnel between rooms | wolf, bear, rhino, mammoth, toad, quillback, snapper, croc, bat, nest, nurse | pack_alpha, eagle / dragon, titan | dragon meteor only |
| humans: vehicles | set a mode in prep and leave it; vehicles are armored | howitzer, walker, buggy, rover, hauler | iron_sergeant / war_engine | thunderer barrage (a path), war_engine barrage, hauler unload (E) |
| plants | bark shields regrow between hits; a Heartwood roots a room, and plants regrow from one rooted room to another | thornblade, bramble, bulb, ironbark, sporecaller, heartwood | nightshade, pollen_mother / elder_bloom | bramble and nightshade seed hop, elder bloom nova |

There are no fixed maps: each run drafts its rooms, and units unlock across runs. A run starts with the starter roster (`STARTER` in `sim/squad_defs.gd`: guard, archer, flamer, medic, warden), and every run's end screen offers new units to unlock from any pack (`UNLOCK_ALL` in `view/app.gd` unlocks everything for testing). A pack bundle only rolls once all its units are unlocked; until then a fresh unlock drops as a bundle of its own.

Where the earlier ten themes went: militia, builders, outlaws, machines and skyfleet are **humans** (the skyfleet birds went to beasts); beasts and swarm are **beasts**; constructs, mystics and void (the Protoss rows) are **plants**, renamed as plants; each champion went to the pack of its theme. Only the hybrids are still `later`.

## Paths

Every base unit has 2 (sometimes 3) specialization paths, bought with chips, permanent once chosen. In the pack JSON a path is a `variants` entry with `from` and its own kind, name, emoji and one-line `desc`. Many near-duplicate Zealot Defense units fold into one base and its paths; the rest are marked `merged` in the catalog.

Status key: **I** implemented, **P** in progress, **D** designed, **i** idea.

## Humans

People with a trade: soldiers with blades, bows, fire, medicine and bombs; builders who set down turrets; later, hired guns.

- **Rule:** placement is the skill. Melee stands in front, ranged and healers behind; builders choose where their turret goes before the wave, then it works alone.
- **Built:** 10 base units with 20 paths, and 2 heroes. **Designed next:** raider, conscript, herald, mason, cook, foreman (hero), the outlaw units (gunslinger, brawler, quack, hitman) and the marshal (hero).

| Kind | | Name | Role | Ability | Idea | Paths | St | P |
|---|---|---|---|---|---|---|---|---|
| `guard` | 💂 | Guard | melee | passive | armored front-line blocker | 🧌 `berserker` (I): no armor; fast cleaving hits<br>👮 `bulwark` (I): more armor; taunts bugs around it every 7 s<br>💂‍♀️ `reborn` (i): once per round stands back up at half hp | I | 1 |
| `archer` | 🧝 | Archer | ranged | active | steady ranged fire; Q: volley on an area | 🕵️ `marksman` (I): long range, slow heavy shots, no volley<br>🧝‍♀️ `shieldbearer` (i): carries a buckler: armor, slower shots<br>🥷 `skirmisher` (I): fast, rapid fire, shorter range | I | 1 |
| `flamer` | 🧑‍🚒 | Flamer | cone | passive | short flame cone; leaves napalm when it dies | 🧞 `frostcaller` (I): cone chills bugs<br>🦹 `incinerator` (I): longer, hotter cone; bigger napalm<br>👩‍🚒 `venomist` (i): cone poisons; ticks after the bug leaves | I | 1 |
| `medic` | 🧑‍⚕️ | Medic | heal | auto | heals allies around it by itself | 🧚 `angel` (I): stronger heals<br>🦸 `combat_medic` (I): tough medic that also shoots | I | 1 |
| `sapper` | 👷 | Sapper | lob | active | lobbed charges with splash; Q: big charge | 🤹 `demolisher` (I): bigger charge; blows up when it dies<br>🤾 `grenadier` (I): faster, shorter lobs | I | 1 |
| `raider` | 🏃 | Raider | ranged | passive | fast skirmisher; tosses a small charge every 6 s by itself | 🤸 `acrobat` (D): charges knock bugs back<br>🏃‍♂️ `minelayer` (D): drops a mine where it stands every 10 s | D | 1 |
| `conscript` | 🙋‍♂️ | Conscript | ranged | none | very cheap rifle; comes in big numbers | 👨‍🦰 `flametrooper` (D): swaps the rifle for a small flamer<br>🧍‍♂️ `regular` (D): better rifle, more hp | D | 1 |
| `herald` | 🧑‍🎤 | Herald | support | passive | aura: allies around it attack 15% faster | 👩‍🎤 `ironsinger` (D): aura gives armor instead<br>👨‍🎤 `warcrier` (D): aura gives damage instead | D | 1 |
| `chemist` | 🧑‍🔬 | Chemist | builder | active | Q in prep: glue turret that slows bugs; rebuilds it on that spot by itself during waves | 🧑‍🍳 `brewer` (I): Q in prep: one glue turret that lasts the whole round<br>🧓 `herbalist` (I): no turret; shots chill | I | 1 |
| `welder` | 🧑‍🏭 | Welder | builder | active | Q in prep: flame turret; rebuilds it on that spot by itself during waves | 🧔 `forgemaster` (I): Q in prep: one flame turret that lasts the whole round<br>🏋️ `strongarm` (I): no turret; armored flame fighter | I | 1 |
| `mechanic` | 🧑‍🔧 | Mechanic | builder | active | Q in prep: lightning turret; rebuilds it on that spot by itself during waves | 🧗 `lineman` (I): no turret; heavy long-range zaps<br>🧑‍💻 `technician` (I): Q in prep: one lightning turret that lasts the whole round | I | 1 |
| `astronaut` | 🧑‍🚀 | Astronaut | builder | active | Q in prep: laser turret; rebuilds it on that spot by itself during waves | 🧑‍🎨 `lightsmith` (I): Q in prep: one laser turret that lasts the whole round<br>🛸 `saucer` (I): no turret; a steady gun at range 7 | I | 1 |
| `bombardier` | 🧑‍✈️ | Bombardier | builder | active | Q in prep: mortar turret; rebuilds it on that spot by itself during waves | 🧑‍🎓 `cadet` (I): Q in prep: one mortar that lasts the whole round<br>🕴️ `spotter` (I): no turret; aura that helps allies hit | I | 1 |
| `mason` | 👷‍♀️ | Mason | builder | mode | in prep builds a wall that bugs must chew through | 👷‍♂️ `fortifier` (D): wall has two firing slots for ranged allies<br>🦺 `gatewright` (D): gate wall: open for allies, shut for bugs | D | 1 |
| `farmer` | 🧑‍🌾 | Farmer | builder | mode | in prep plants a thorn bush that stabs bugs walking past | 👩‍🌾 `sporeherd` (i): plants a spore pod: ranged, good vs crowds<br>👨‍🌾 `vinetender` (i): plants creeping vines that slow bugs | D | 2 |
| `cook` | 👨‍🍳 | Cook | builder | mode | in prep sets a soup pot that slowly heals units around it | 👩‍🍳 `feastmaster` (D): bigger pot, wider heal<br>🫕 `wardcook` (D): pot also gives a damage shield | D | 1 |
| `hacker` | 👩‍💻 | Hacker | builder | mode | in prep drops an auto-gun drone | 🧐 `analyst` (i): no drone; bugs in reach take 15% more damage<br>👨‍💻 `railhacker` (i): drone is a rail gun | i | 3 |
| `painter` | 👩‍🎨 | Painter | builder | mode | in prep paints a decoy that bugs attack first | 🎭 `crowdmaker` (i): three small decoys<br>👨‍🎨 `mirrorist` (i): decoy reflects some damage | i | 3 |
| `gunslinger` | 🤠 | Gunslinger | ranged | passive | heavy single shots; first shot each wave crits; bounty | 🕵️‍♂️ `bounty_hunter` (i): double bounty on big bugs<br>🦹‍♀️ `desperado` (i): two quick shots instead of one heavy | D | 2 |
| `brawler` | 🧔‍♀️ | Brawler | melee | passive | splash punches; hooks one bug in every 10 s; bounty | 💪 `hulk` (i): much more hp, slower<br>🥊 `prizefighter` (i): faster punches, combo stun | D | 2 |
| `convict` | 👨‍🦲 | Convict | melee | none | very cheap fists; comes in crowds | 🧑‍🦲 `ex_agent` (i): fast, hard-hitting fists<br>👩‍🦲 `glowfist` (i): glowing fists: small splash | D | 2 |
| `rioter` | 👱 | Rioter | lob | none | throws fire bottles; small burning splash | 🏄 `beach_bum` (i): just punches, but very cheap and very many<br>👱‍♂️ `firebomber` (i): bigger firebombs | D | 2 |
| `quack` | 👨‍⚕️ | Back-Alley Doc | heal | passive | heals in bursts; overheal becomes a shield | 🩺 `matrix_doc` (i): shields one ally from its next big hit<br>👩‍⚕️ `stim_doc` (i): healed allies attack faster for 3 s | D | 2 |
| `hitman` | 🤵 | Hitman | ranged | passive | hidden until it fires; every 12 s a pulse stuns bugs around it | 🤵‍♂️ `cleaner` (i): stays hidden longer, more damage<br>🤵‍♀️ `screamer` (i): bigger stun pulse | D | 2 |
| `fence` | 🧑‍💼 | Fence | support | passive | does not fight; pays chips at the end of each round it survives | 👨‍💼 `banker` (i): pays interest on chips held<br>👩‍💼 `smuggler` (i): once per run, a free shop buy | i | 3 |
| `duelist` | 🤺 | Duelist | melee | passive | fast single-target lunges; bounty | 👩‍🦱 `flurry` (i): every 5th lunge hits 3 bugs<br>👨‍🦱 `riposte` (i): strikes back at the bug that hit it | i | 3 |

### Human heroes

| Kind | | Name | Tier | Ability | Idea | Paths | St | P |
|---|---|---|---|---|---|---|---|---|
| `warden` | 🗿 | Warden | hero 500 | active | Q: rampart wall; cleaving tank | 🏯 `shieldwarden` (D): shield aura on allies around it<br>⛰️ `stoneborn` (D): statue: huge armor, eye beams, cannot move | I | 1 |
| `sage` | 🧙 | Sage | hero 500 | active | Q: stunning nova | 🌈 `elementalist` (D): cycles rock, fire, frost and lightning spells<br>😇 `soul_drinker` (D): grows stronger from fallen allies | I | 1 |
| `marshal` | 🧔‍♂️ | Marshal | hero 500 | active | Q: grenade; tough rifleman | 🔭 `long_marshal` (D): piercing rifle round<br>📣 `rebel_marshal` (D): calls in an air strike | D | 1 |
| `general` | 👨‍🦳 | General | hero 500 | active | Q: artillery call on an area | 🫅 `emperor` (i): calls in a drop of conscripts<br>🎖️ `siege_general` (i): machines near it hit harder | i | 3 |
| `night_agent` | 🕵️‍♀️ | Night Agent | hero 500 | active | Q: snipe the biggest bug; always hidden | 🗡️ `blade_agent` (i): dashes through bugs with a blade<br>💼 `case_agent` (i): sets mines in prep | D | 2 |
| `ringleader` | 🦹‍♂️ | Ringleader | great 1000 | active | Q: shredder grenade; minigun | 🔫 `lead_gunner` (i): hail of lead in a cone<br>🕹️ `mech_boss` (i): rides a giant walker | D | 2 |
| `tinkerer` | 👨‍🔬 | Tinkerer | hero 500 | active | Q: emergency heal; heals fast, no attack | 🔌 `overload` (i): overcharges a turret<br>🫠 `pal` (i): brings a big friendly blob that fights | i | 3 |
| `foreman` | 👨‍🏭 | Foreman | hero 500 | mode | in prep places a strong permanent flame turret | 🏭 `decimator` (D): turret is a heavy laser<br>⚒️ `wardsmith` (D): builds a shield pylon | D | 1 |

## Beasts

Creatures: wolf packs, bears, horned brutes, bile toads, spitting turtles, a burrowing croc, bats; a lion, an eagle, a dragon and a titan as heroes.

- **Rule:** beasts look after themselves. Almost every beast regenerates, so a hurt one is pulled back a step instead of healed. They hit hard up close; some cleave (rhino, mammoth, polar bear), wolves come many at a time, a few hurt what bites them (quillback, razorback), pull bugs onto themselves (buffalo, war elephant), make allies hit harder (hound, pack alpha) or burst when they fall (toad, rot panda).
- **Battle:** the dragon's meteor is the pack's only Q. The mammoth stomps by itself when bugs crowd it; the burrower burrows in prep (E) and is never touched again.
- **Creep:** the brood nest and nurse bee spread creep (`passive.creep`: radius, a ring every `rate` s); a beast on creep can tunnel to a creeped tile in another room.
- **Built:** 11 base units with 22 paths (nest and nurse added with creep), 2 heroes and 2 great heroes (dragon and titan moved here from the old champions file). Numbers are first-pass, set against human units of similar cost; the user tunes feel by playing.

| Kind | | Name | Role | Ability | Idea | Paths | St | P |
|---|---|---|---|---|---|---|---|---|
| `wolf` | 🐺 | Dire Wolf | melee | passive | fast cheap biter; comes in packs; slow regen | 🦊 `fox` (I): fastest feet and bites; fast regen<br>🐕 `hound` (I): aura: allies around it bite 15% faster | I | 1 |
| `snapper` | 🐢 | Snapper | ranged | passive | armored spitter (armor 4); quick regen | 🦎 `igniter` (I): fire breath cone instead of spit<br>🦨 `stinkback` (I): spit slows (chill) | I | 1 |
| `toad` | 🐸 | Bile Toad | lob | passive | lobs bile with splash; bursts in a blast when it dies | 🦛 `hippo` (I): huge splash globs; thick body<br>🦞 `lobster` (I): armored, faster smaller lobs | I | 1 |
| `longneck` | 🦕 | Longneck | lob | none | very long range acid spit | 🦙 `llama` (i): faster splash spit<br>🦖 `rex` (i): spit leaves a spike that hits again | D | 2 |
| `quillback` | 🦔 | Quillback | ranged | passive | spine shooter; thorns hurt biters; slow regen | 🦡 `spinehunter` (I): heavier spines that splash a little (wanted: pierce a cone)<br>🦝 `wildquill` (I): faster spines, quick feet, less hp | I | 1 |
| `croc` | 🐊 | Burrower | melee | mode | bites; burrow in prep (E): rooted spine shooter with splash | 🐍 `sand_serpent` (I): burrowed: wider splash; shots slow<br>🦈 `spearjaw` (I): burrowed: one long heavy spike (range 9.5) | I | 1 |
| `rhino` | 🦏 | Rhino | melee | passive | armored cleaving horn; slow regen | 🐗 `razorback` (I): faster; thorns hurt every bug that bites it (wanted: poison cloud)<br>🐃 `buffalo` (I): armor 5; taunts bugs around it (wanted: revive once a round) | I | 1 |
| `mammoth` | 🦣 | Mammoth | melee | auto | huge cleaving melee; stomps (quake) by itself when bugs crowd it | 🫎 `charger` (i): charges the first bug each wave<br>🦬 `tyrant_bison` (I): harder, wider swings; stomps more often<br>🐘 `war_elephant` (I): armor 4, taunts; longer stomp stun | I | 1 |
| `bear` | 🐻 | Brute Bear | melee | passive | durable bruiser; fast regen | 🐻‍❄️ `polar_bear` (I): bigger, armored, cleaving swipes<br>🐼 `rot_panda` (I): faster regen; poison cloud (napalm) when it dies | I | 1 |
| `bat` | 🦇 | Glaive Bat | ranged | passive | flyer: crosses walls and rooms; slow regen (wanted: bouncing shot) | 🐦‍⬛ `crow` (I): quicker wings and strikes<br>🦉 `night_owl` (I): longer range, heavier shots that daze (stun 0.3 s) | I | 1 |
| `pouncer` | 🐆 | Pouncer | melee | passive | leaps at a bug from 4 tiles and stuns it | 🦘 `kangaroo` (i): leaps again on every kill<br>🐅 `tiger` (i): landing stuns all bugs nearby | D | 2 |
| `nurse` | 🐝 | Nurse Bee | heal | auto | flying healer: heal beam, mends by itself, spreads creep (radius 3) | 🐝 `bloom_nurse` (I): bigger, more frequent mends over a wider ring<br>🐝 `swift_nurse` (I): quick wings, stronger beam, creeps faster | I | 1 |
| `nest` | 🪺 | Brood Nest | ranged | passive | slow brood mound; spreads creep (radius 5) that beasts tunnel through | 🪺 `creeper_nest` (I): creep radius 7, spreads faster<br>🪺 `stone_nest` (I): hard shell: more hp, armor 3, fast regen<br>🪹 `winged_nest` (i): flies; drops creep where it lands | I | 1 |
| `firebird` | 🐦‍🔥 | Firebird | ranged | passive | every 10 s lifts a bug off the ground | 🐦 `twinbird` (i): lifts two bugs<br>🕸️ `webwing` (i): drops a web that stops bugs biting | D | 2 |

### Beast heroes

| Kind | | Name | Tier | Ability | Idea | Paths | St | P |
|---|---|---|---|---|---|---|---|---|
| `eagle` | 🦅 | Sky Eagle | hero 500 | passive | hero: flyer; dives splash and daze bugs | 🦢 `acid_swan` (i): acid splashes<br>🪿 `war_goose` (i): faster; also hits flyers | I | 1 |
| `dragon` | 🐉 | Dragon | great 1000 | active | Q: meteor; flying breath | 🐲 `ember_wyrm` (D): breath leaves burning ground<br>🐋 `sky_whale` (D): huge sky beast that drops bats | I | 1 |
| `titan` | 🦍 | Titan | great 1000 | auto | quake by itself; huge cleave | 🦧 `rampager` (D): charges through a line of bugs<br>🐒 `sky_leaper` (D): leaps and stuns where it lands | I | 1 |
| `pack_alpha` | 🦁 | Pack Alpha | hero 500 | passive | hero: cleaving lion; aura: allies hit 20% harder; fast regen (wanted: leap) | 🐯 `glutton` (D): grows a level every 50 kills<br>🐂 `smasher` (D): ground smash stun | I | 1 |
| `gobbler` | 🦃 | Gobbler | hero 500 | active | Q: terrifying gobble scatters bugs | 🐔 `flock` (i): spawns mini gobblers<br>🐓 `gobbler_king` (i): great tier; spits spines | i | 3 |

### Beast numbers

Cost is the shop price in chips for a base, `+n` for a path. Rate is attacks a second (`cone` burns continuously at its damage a second). Regen is hit points a second, all the time (see mechanics wanted).

| Kind | | Cost | HP | Dmg | Rate | Range | Speed | Role | Traits |
|---|---|---|---|---|---|---|---|---|---|
| `wolf` | 🐺 | 100 | 200 | 14 | 1.4 | 0.3 | 4.4 | melee | regen 3 |
| `hound` | 🐕 | +120 | 220 | 14 | 1.4 | 0.3 | 4.4 | melee | regen 3; aura radius 3, rate 0.15 |
| `fox` | 🦊 | +100 | 160 | 12 | 2 | 0.3 | 5.5 | melee | regen 8 |
| `bear` | 🐻 | 200 | 480 | 28 | 0.9 | 0.4 | 3 | melee | regen 8 |
| `polar_bear` | 🐻‍❄️ | +150 | 620 | 40 | 0.8 | 0.4 | 3 | melee | armor 2; regen 8; cleave 0.7 |
| `rot_panda` | 🐼 | +150 | 520 | 28 | 0.9 | 0.4 | 3 | melee | regen 12; on death napalm 35 dps |
| `rhino` | 🦏 | 250 | 520 | 34 | 0.8 | 0.5 | 3.4 | melee | armor 3; regen 4; cleave 0.9 |
| `razorback` | 🐗 | +150 | 440 | 34 | 0.8 | 0.5 | 4 | melee | armor 2; regen 6; thorns 10; cleave 0.9 |
| `buffalo` | 🐃 | +180 | 650 | 26 | 0.8 | 0.5 | 3.4 | melee | armor 5; regen 4; cleave 0.9; taunt 2.5 tiles every 8 s |
| `mammoth` | 🦣 | 400 | 1100 | 45 | 0.7 | 0.6 | 2.2 | melee | armor 2; regen 6; cleave 1.1; auto quake (cd 16, stun 1.5) |
| `war_elephant` | 🐘 | +300 | 1300 | 45 | 0.7 | 0.6 | 2.2 | melee | armor 4; regen 6; cleave 1.1; taunt 3 tiles every 9 s; auto quake (cd 16, stun 2.5) |
| `tyrant_bison` | 🦬 | +250 | 1100 | 60 | 0.7 | 0.6 | 2.2 | melee | armor 2; regen 6; cleave 1.4; auto quake (cd 11, stun 1.5) |
| `toad` | 🐸 | 180 | 180 | 30 | 0.5 | 6 | 3 | lob | regen 2; splash 1.2; on death charge 80 dmg |
| `hippo` | 🦛 | +180 | 420 | 50 | 0.4 | 6 | 2.6 | lob | armor 1; regen 2; splash 1.7; on death charge 80 dmg |
| `lobster` | 🦞 | +150 | 260 | 24 | 0.75 | 6 | 3 | lob | armor 3; regen 2; splash 1; on death charge 80 dmg |
| `quillback` | 🦔 | 150 | 160 | 14 | 1.1 | 5 | 3.15 | ranged | regen 2; thorns 6 |
| `spinehunter` | 🦡 | +130 | 160 | 22 | 0.9 | 5.5 | 3.15 | ranged | regen 2; thorns 6; splash 0.7 |
| `wildquill` | 🦝 | +110 | 130 | 11 | 2 | 5 | 4.2 | ranged | regen 2; thorns 6 |
| `snapper` | 🐢 | 170 | 300 | 16 | 0.9 | 4.5 | 2.2 | ranged | armor 4; regen 6 |
| `stinkback` | 🦨 | +130 | 300 | 12 | 0.9 | 4.5 | 2.2 | ranged | armor 4; regen 6; chill 0.4 for 2.5 s |
| `igniter` | 🦎 | +150 | 300 | 22 | cone | 2.2 | 2.2 | cone | armor 4; regen 6 |
| `croc` | 🐊 | 280 | 380 | 30 | 0.8 | 0.4 | 2.8 | melee | armor 2; regen 3; E burrow: ranged range 7, 34 dmg, rate 0.7, splash 0.8 |
| `spearjaw` | 🦈 | +220 | 420 | 30 | 0.8 | 0.4 | 2.8 | melee | armor 2; regen 3; E burrow: ranged range 9.5, 80 dmg, rate 0.4 |
| `sand_serpent` | 🐍 | +220 | 380 | 30 | 0.8 | 0.4 | 2.8 | melee | armor 2; regen 3; chill 0.35 for 2 s; E burrow: ranged range 6.5, 28 dmg, rate 0.8, splash 1.4 |
| `bat` | 🦇 | 160 | 140 | 14 | 1.2 | 4.5 | 4 | ranged | regen 2; flyer |
| `night_owl` | 🦉 | +150 | 160 | 22 | 0.8 | 6.5 | 4 | ranged | regen 2; stun 0.3; flyer |
| `crow` | 🐦‍⬛ | +120 | 140 | 12 | 2 | 4.5 | 5 | ranged | regen 2; flyer |
| `pack_alpha` | 🦁 | hero 500 | 700 | 38 | 1.2 | 0.5 | 3.6 | melee | regen 10; cleave 0.7; aura radius 4, dmg 0.2 |
| `eagle` | 🦅 | hero 500 | 400 | 30 | 1 | 6.5 | 4 | ranged | regen 4; splash 0.8; stun 0.4; flyer |
| `dragon` | 🐉 | hero 1000 | 1500 | 60 | cone | 6 | 1.75 | cone | flyer; Q meteor (cd 16) |
| `titan` | 🦍 | hero 1000 | 1500 | 60 | 1 | 0.6 | 2.6 | melee | cleave 1.2; auto quake (cd 14, stun 2.5) |

## Humans: vehicles (were the Machines pack)

Vehicles: artillery, walkers, cars and rovers; later mines, an ambulance, a battle bus and the aircraft of the old skyfleet.

- **Rule:** set a mode in prep and leave it (siege the howitzer once). Machines are armored and repair themselves rather than being healed.
- **Airlift:** the hauler (`carry`: slots) flies ground troops between rooms and unloads them with E; skiff (fast, 4) and freighter (8, armoured) are its paths.
- **Built:** 5 base units with 10 paths, the Iron Sergeant (a hero tank that sieges) and the War Engine (great hero: repairs, speeds allies' attacks, Q barrage). **Designed next:** snapmine, ambulance.

| Kind | | Name | Role | Ability | Idea | Paths | St | P |
|---|---|---|---|---|---|---|---|---|
| `howitzer` | 🚜 | Howitzer | ranged | mode | siege in prep: long-range splash, cannot move | 🚛 `bastion` (I): more hp; longer, heavier siege<br>🚚 `breaker` (I): faster shells that stun briefly | I | 1 |
| `walker` | 🤖 | Walker | melee | passive | slow armored stomping walker; cleaves; repairs itself to half | 🛡️ `aegis` (I): heavy armor, thorns, taunts<br>🚀 `thunderer` (I): Q: barrage that stuns | I | 1 |
| `buggy` | 🏎️ | Buggy | cone | passive | fast flame buggy | 🏍️ `outrider` (I): fast bike that regenerates<br>🚒 `torcher` (I): armored, slower, bigger flame | I | 1 |
| `rover` | 🛻 | Rover | ranged | passive | gun rover | 🚓 `command_car` (I): aura that buffs allies<br>🚙 `lancer` (I): long-range rail gun | I | 1 |
| `hauler` | 🚁 | Hauler | support | active | unarmed flying transport: carries 6 ground troops between rooms; E unloads | 🚁 `freighter` (I): carries 8; armored hull that repairs itself<br>🚁 `skiff` (I): much faster; carries 4 | I | 1 |
| `snapmine` | 🪤 | Snapmine | trap | mode | placed in prep, hidden; fires a splash missile every 20 s | ⚙️ `buzzbot` (D): laser that burns everything around it<br>🧨 `clustermine` (D): missile splits into 3 | D | 1 |
| `ambulance` | 🚑 | Ambulance | heal | passive | heals every living ally around it a little | 🏥 `field_hospital` (D): in prep parks and becomes a big heal station<br>🚐 `paramedic_van` (D): faster heals, smaller area | D | 1 |
| `battle_bus` | 🚌 | Battle Bus | support | mode | in prep load up to 4 infantry; they shoot from inside, safe | 🚍 `armored_bus` (i): bus has its own gun<br>🚎 `hive_bus` (i): spawns small biters when destroyed | i | 3 |
| `prowler` | 🐈‍⬛ | Prowler | melee | passive | robot cat; splash claws, shocks bugs around it | 🛞 `dozer` (i): damage grows while it keeps fighting<br>🐈 `stormcat` (i): bigger shock field | i | 3 |
| `chopper` | 🚁 | Gunship | ranged | none | rocket strafes on ground bugs | 🎇 `rocket_gunship` (i): rocket barrage with splash<br>🌙 `silent_gunship` (i): hidden from spitters | D | 2 |
| `skyhawk` | 🛩️ | Skyhawk | ranged | mode | prep mode: fly (fast, long range) or land (walker, gatling) | 🗜️ `ironhawk` (i): land mode is armored<br>🪁 `kitehawk` (i): air mode hits harder | D | 2 |
| `jet` | ✈️ | Jet | ranged | none | fast flyer with laser bursts | 🌃 `night_jet` (i): hidden until it fires<br>💨 `streak_jet` (i): more hp, faster lasers | i | 3 |
| `cruiser` | ⛴️ | Cruiser | ranged | passive | big slow flyer; every 15 s a huge shot at the biggest bug | ☄️ `broadside` (i): missile pods with splash<br>🌠 `long_gun` (i): huge shot every 8 s | i | 3 |
| `bomber` | 🛫 | Bomber | lob | mode | in prep pick a circle; it bombs bugs inside all wave | 🛬 `raid_bomber` (i): bigger circle<br>🍂 `spore_bomber` (i): bombs leave lingering spores | D | 2 |
| `balloon` | 🎈 | Science Balloon | support | passive | shields the most hurt ally every 10 s | ☢️ `irradiator` (i): instead burns the biggest bug<br>🧰 `repair_drop` (i): repairs machines | i | 3 |
| `drone_mother` | 🛰️ | Drone Mother | summon | passive | launches small drones that attack | 📶 `drone_queen` (i): tougher drones and a beam<br>📡 `drone_swarm` (i): twice as many drones | i | 3 |

### Machine heroes

| Kind | | Name | Tier | Ability | Idea | Paths | St | P |
|---|---|---|---|---|---|---|---|---|
| `seraph` | 🪽 | Seraph | hero 500 | active | Q: bombing run; flyer | 🔱 `heavy_seraph` (i): great tier, more guns<br>🌬️ `stormhawk` (i): giant EMP | i | 3 |
| `dreadnought` | 🛳️ | Dreadnought | great 1000 | active | Q: huge cannon shot; flagship | 🚢 `ironclad` (i): nearly immune to small hits<br>⛵ `privateer` (i): tractor beam pulls bugs | i | 3 |
| `iron_colossus` | 🏗️ | Iron Colossus | great 1000 | active | Q: barrage; giant walker | 🪚 `saw_colossus` (i): saw blade sweep | i | 3 |
| `war_engine` | 🚂 | War Engine | great 1000 | active | great hero: armored engine; repairs to half; aura: allies attack 20% faster; Q: stunning barrage |  | I | 1 |
| `iron_sergeant` | 🪖 | Iron Sergeant | hero 500 | mode | hero: heavy tank; siege in prep for range 12 splash shells | 🧲 `gravity_sergeant` (i): shells pull bugs together<br>🔩 `mine_sergeant` (i): mines around the tank | I | 1 |
| `sky_ace` | 👨‍✈️ | Sky Ace | great 1000 | active | Q: lifts bugs off the ground; flyer | 🪃 `boomerang_ace` (i): faster cannons<br>👩‍✈️ `phase_ace` (i): phasing: dodges hits | i | 3 |

## Plants

Briars, bulbs, mushrooms and walking trees (the Protoss of the three). Every plant grows **bark**, a shield on top of its hit points that regrows after a few seconds without being hit, so plants trade hits in bursts and step back to let bark regrow.

- **Rule:** bark shields and the root network. A **Heartwood** (speed 0, `passive.root`) roots its room; any plant in a rooted room can **regrow** in another rooted room (it withers here and sprouts there, like a warp-in). Plan the network in prep, regrow reinforcements mid-wave. The bramble strider and the nightshade hero have **seed hop** (Q, `hop`: a short aimed blink).
- **Battle:** seed hop (bramble paths and nightshade) and the elder bloom's nova are the pack's Qs; everything else is passive (taunts, auras, armor, thorns, chill).
- **Built:** 6 base units with 12 paths, 2 heroes (nightshade, pollen mother) and 1 great hero (elder bloom), with 8 bundles. Numbers are untuned first guesses set beside humans and beasts of similar cost; `bark` is on every plant and on nothing else.

| Kind | | Name | Role | Ability | Idea | Paths | St | P |
|---|---|---|---|---|---|---|---|---|
| `sporecaller` | 🍄 | Sporecaller | lob | none | lobs spore pods that burst on a crowd | 🍄 `blightcap` (I): spores slow the bugs they hit<br>🍄 `puffcap` (I): big slow spore clouds, wide burst | I | 1 |
| `bulb` | 🌷 | Bulb Ward | support | passive | taunts bugs; aura: allies attack 10% faster | 🌷 `stone_bulb` (I): armor 3, thick bark, taunts every 6 s<br>🌷 `sun_bulb` (I): no taunt; wider aura: faster and harder attacks | I | 1 |
| `bramble` | 🌿 | Bramble Strider | ranged | active | thorn shooter; Q: seed hop (short blink) | 🌿 `longthorn` (I): heavy slow spines at range 8<br>🌿 `swift_bramble` (I): quick thorns and feet; hops every 5 s | I | 1 |
| `ironbark` | 🌲 | Ironbark | ranged | passive | walking oak: huge bark, armor 3, hardwood cannon | 🌲 `burlbark` (I): bursting burls: shots splash<br>🌲 `splinterbark` (I): one huge splinter: heavy slow long shots | I | 1 |
| `thornblade` | 🌵 | Thornblade | melee | passive | walking briar with blade leaves; bark shield | 🌵 `bloodthorn` (I): red blossoms: fast cleaving slashes, thin bark<br>🌵 `ironthorn` (I): bark-plated: armor, thick bark, taunts | I | 1 |
| `heartwood` | 🌳 | Heartwood | support | passive | rooted tree (speed 0); roots its room so plants regrow between rooted rooms | 🌳 `bloomwood` (I): aura: plants around it attack 15% faster<br>🌳 `deeproot` (I): armor 4 and thorns | I | 1 |
| `lure_lily` | 🌸 | Lure Lily | support | passive | every 20 s charms the biggest bug nearby to fight for you for 8 s | 😵‍💫 `haze_lily` (i): bugs in an area attack each other<br>🌪️ `whirl_lily` (i): stuns a clump instead | D | 2 |
| `snapvine` | 🪴 | Snapvine | trap | mode | in prep sets a snapping pod that freezes the first pack to touch it | 🏮 `glow_snapvine` (i): no pods; a strong glow beam vs small bugs<br>🪬 `twin_snapvine` (i): two snapping pods | D | 2 |
| `glaive_fern` | 🍃 | Glaive Fern | ranged | passive | leaf glaive bounces to a second bug | 🪄 `drain_fern` (i): shots slow<br>🙇 `sap_fern` (i): gives its bark to a hurt ally | D | 2 |
| `sundial` | 🌼 | Sundial Flower | support | active | Q: time field slows all bugs in an area for 6 s | ⏱️ `quick_sundial` (i): field speeds allies instead<br>⌛ `still_sundial` (i): smaller field that stops bugs fully | i | 3 |
| `sap_mender` | 🌱 | Sap Mender | heal | passive | regrows the bark of allies around it | 🧶 `bond_mender` (i): shares damage with one ally<br>💖 `pulse_mender` (i): heals in a pulse every 6 s | i | 3 |
| `sun_reed` | 🎋 | Sun Reed | beam | none | tall walking reed; beam sweeps a line of bugs | 🎯 `long_reed` (i): one huge charged shot instead of a sweep<br>🕯️ `pyre_reed` (i): beam leaves fire | D | 2 |
| `gourd` | 🎃 | Gourd Roller | lob | none | slow crawler; rolls a seed gourd that blows up a clump | 💥 `great_gourd` (i): super bomb every 3rd shot<br>🐚 `twin_gourd` (i): two smaller bombs | D | 2 |
| `burstpod` | 🫛 | Burstpod | support | passive | every 15 s a seed pod bursts on the densest clump | 🎱 `quick_pod` (i): smaller nova every 8 s<br>🌕 `sun_pod` (i): bigger nova | D | 2 |
| `copyvine` | 🍇 | Copy Vine | support | passive | copies the attack of the strongest ally beside it | 😼 `copycat_vine` (i): copies at full strength<br>🪆 `split_vine` (i): splits into two mimics when it dies | i | 3 |
| `drift_seed` | 🫐 | Drift Seed | ranged | passive | floating seed; zaps bugs; regrows the bark of nearby plants | 🔋 `charge_seed` (i): only regrows bark, much faster<br>🌩️ `zap_seed` (i): only fights, faster zaps | i | 3 |
| `glass_bud` | 🍒 | Glass Bud | beam | passive | crystal bud; beam sometimes sparks a tiny storm | 🔹 `chime_bud` (i): stronger next to other buds<br>🔶 `ember_bud` (i): beam burns | i | 3 |
| `nightthorn` | 🍆 | Nightthorn | melee | passive | always hidden; huge slow blade | 🩸 `blood_nightthorn` (i): heals on kill<br>👥 `vengethorn` (i): blinks to the next bug after a kill | D | 2 |
| `dew_lens` | 💠 | Dew Lens | beam | none | flyer; beam grows stronger the longer it holds one bug | ❇️ `bounce_dew` (i): beam bounces to 3 bugs<br>✴️ `bright_dew` (i): beam splashes | D | 2 |
| `watchpod` | 👁️ | Watchpod | support | passive | floating eye-pod; bugs it sees take 15% more damage | 🕶️ `cruel_watchpod` (i): 25% more damage, smaller sight<br>👀 `far_watchpod` (i): sees twice as far | i | 3 |
| `pitcher` | 🕳️ | Pitcher Pit | trap | mode | a pitcher plant opened in prep on the lane; bugs that fall in reappear further back | 🌑 `great_pitcher` (i): wider pit<br>🚪 `seed_gate` (i): spits out a small ally every 20 s | i | 3 |
| `mist_fern` | 😶‍🌫️ | Mist Fern | support | passive | allies around it are hidden in mist | 🧊 `frost_fern` (i): every 20 s freezes a pack<br>🎐 `recall_fern` (i): pulls dying allies back to it once | i | 3 |
| `pollen_wisp` | 🌀 | Pollen Wisp | beam | passive | drains bugs: they slow and it heals | ✨ `spark_pollen` (i): leaves a seed that sprouts another wisp<br>☀️ `sun_wisp` (i): beam burns instead | i | 3 |
| `grave_bloom` | 💀 | Grave Bloom | support | passive | once per wave raises a fallen ally as a ghost for 10 s | ☠️ `grave_lily` (i): raises two<br>🪦 `tomb_bloom` (i): ghost lasts 20 s | i | 3 |

### Plant heroes

| Kind | | Name | Tier | Ability | Idea | Paths | St | P |
|---|---|---|---|---|---|---|---|---|
| `elder_bloom` | 💐 | Elder Bloom | great 1000 | active | giant merged flower; splash bolts; Q: stunning nova | 🌝 `moon_bloom` (i): bolts stun briefly<br>🌟 `sun_bloom` (i): aura burns bugs nearby | I | 1 |
| `nightshade` | 🥀 | Nightshade | hero 500 | active | hero: dark blade-flower that cleaves; Q: seed hop | 🌒 `moon_nightshade` (i): shadow clones<br>🏺 `relic_nightshade` (i): great tier, shadow cleave | I | 1 |
| `pollen_mother` | 🌻 | Pollen Mother | hero 500 | none | hero: flying sunflower; rapid seed-drone fire with a little splash |  | I | 1 |
| `husk_knight` | 🌰 | Husk Knight | hero 500 | active | Q: sun cannon; grows a combat husk | 👩‍🚀 `frost_husk` (i): freezes an area in frost sap<br>🔧 `siege_husk` (i): a bursting seed blast | i | 3 |
| `amber_giant` | 💎 | Amber Giant | great 1000 | active | Q: summon amber shards | ❄️ `frost_amber` (i): weakening frost wave<br>🪩 `gale_amber` (i): a gust of pollen that scatters bugs | i | 3 |
| `canopy_ark` | 🌴 | Canopy Ark | great 1000 | active | Q: time field; hides allies under its canopy | 🌘 `moon_canopy` (i): drops a beam flyer<br>🌌 `night_canopy` (i): a pit that swallows bugs | i | 3 |
| `root_spire` | 🎍 | Root Spire | great 1000 | active | Q: purifying beam; spawns drift seeds | ✂️ `cutting_spire` (i): cutting beam along a line<br>🎛️ `seed_spire` (i): more drift seeds | i | 3 |
| `blight_lord` | 😈 | Blight Lord | great 1000 | active | Q: wave of blight; drains bugs | ⚔️ `blight_blade` (i): hop strikes<br>❤️‍🔥 `soul_blight` (i): grows with each ally lost | i | 3 |
| `sun_lord` | 🤴 | Sunpetal Lord | great 1000 | active | Q: lightning dash; twin leaf blades | 🌅 `dawn_petal` (i): giant blazing bloom form, forked lightning<br>👼 `spirit_petal` (i): sun beam and a pollen vortex | i | 3 |

### Plant numbers

Cost is the shop price in chips for a base, `+n` for a path. Bark is the regrowing shield on top of HP.

| Kind | | Cost | HP | Bark | Dmg | Rate | Range | Speed | Role | Traits |
|---|---|---|---|---|---|---|---|---|---|---|
| `thornblade` | 🌵 | 130 | 200 | 100 | 22 | 1.1 | 0.3 | 3.4 | melee |  |
| `ironthorn` | 🌵 | +120 | 260 | 200 | 16 | 1.1 | 0.3 | 3.4 | melee | armor 2; taunt 2.5 tiles every 8 s |
| `bloodthorn` | 🌵 | +130 | 200 | 60 | 28 | 1.4 | 0.3 | 3.4 | melee | cleave 0.6 |
| `bramble` | 🌿 | 150 | 110 | 90 | 13 | 1 | 5.5 | 3.4 | ranged | Q hop (cd 8, range 6) |
| `swift_bramble` | 🌿 | +110 | 110 | 90 | 11 | 1.6 | 5.5 | 4.2 | ranged | Q hop (cd 5, range 6) |
| `longthorn` | 🌿 | +130 | 110 | 90 | 28 | 0.55 | 8 | 3.4 | ranged | Q hop (cd 8, range 6) |
| `bulb` | 🌷 | 170 | 240 | 180 | 8 | 0.8 | 4 | 2.8 | ranged | taunt 2.5 tiles every 8 s; aura radius 3, rate 0.1 |
| `sun_bulb` | 🌷 | +150 | 240 | 180 | 8 | 0.8 | 4 | 2.8 | ranged | aura radius 4, rate 0.2, dmg 0.1 |
| `stone_bulb` | 🌷 | +150 | 320 | 280 | 8 | 0.8 | 4 | 2.8 | ranged | taunt 3 tiles every 6 s; aura radius 3, rate 0.1; armor 3 |
| `ironbark` | 🌲 | 300 | 420 | 300 | 40 | 0.6 | 6 | 2.4 | ranged | armor 3 |
| `splinterbark` | 🌲 | +200 | 420 | 300 | 75 | 0.38 | 7 | 2.4 | ranged | armor 3 |
| `burlbark` | 🌲 | +200 | 420 | 300 | 34 | 0.6 | 6 | 2.4 | ranged | armor 3; splash 1.1 |
| `sporecaller` | 🍄 | 200 | 120 | 100 | 34 | 0.5 | 6.5 | 2.8 | lob | splash 1.4 |
| `puffcap` | 🍄 | +170 | 120 | 100 | 46 | 0.38 | 6.5 | 2.8 | lob | splash 2 |
| `blightcap` | 🍄 | +150 | 120 | 100 | 34 | 0.5 | 6.5 | 2.8 | lob | chill 0.4 for 2.5 s; splash 1.4 |
| `heartwood` | 🌳 | 300 | 800 | 400 | 8 | 0.8 | 4 | 0 | ranged | armor 2; root |
| `deeproot` | 🌳 | +200 | 1200 | 400 | 8 | 0.8 | 4 | 0 | ranged | armor 4; root; thorns 10 |
| `bloomwood` | 🌳 | +200 | 800 | 400 | 8 | 0.8 | 4 | 0 | ranged | armor 2; root; aura radius 4, rate 0.15 |
| `nightshade` | 🥀 | hero 500 | 520 | 300 | 42 | 1 | 0.5 | 4 | melee | cleave 0.6; Q hop (cd 8, range 6) |
| `pollen_mother` | 🌻 | hero 500 | 420 | 260 | 12 | 2.2 | 7 | 3.2 | ranged | splash 0.6; flyer |
| `elder_bloom` | 💐 | hero 1000 | 1300 | 800 | 55 | 0.8 | 5 | 2.4 | ranged | splash 1.4; Q nova (cd 15) |

## Beast swarm (designed, not built)

Bodies that make bodies, from the old swarm theme; they belong to beasts.

| Kind | | Name | Role | Ability | Idea | Paths | St | P |
|---|---|---|---|---|---|---|---|---|
| `puffer` | 🐡 | Puffer | melee | passive | rolls into bugs and bursts (splash, dies) | 🐟 `launcher` (i): launches itself from 6 tiles<br>🐠 `splitter` (i): splits into 2 small puffers | D | 2 |
| `ant` | 🐜 | Brood Ant | melee | none | fast biter that lives for one wave | 👑 `ant_queen` (i): grows stronger with each kill<br>🌶️ `fire_ant` (i): bites burn | D | 2 |
| `sporecap` | 🍄‍🟫 | Sporecap | support | passive | every 10 s roots the densest clump of bugs in place | 🧫 `petri` (i): roots more often, smaller area<br>🫚 `rootcap` (i): rooted bugs also take damage | D | 2 |
| `grub` | 🐛 | Plague Grub | support | passive | a dark cloud where allies inside take half damage | 🌫️ `cloudgrub` (i): bigger cloud<br>🪱 `rotgrub` (i): cloud poisons bugs instead | i | 3 |
| `mosquito` | 🦟 | Bloodsucker | ranged | passive | flyer; drains a bug and heals itself | 🪰 `blinder` (i): a cloud that stops spitters<br>🦠 `bomb_tick` (i): parasite bursts on its host | i | 3 |
| `egg` | 🥚 | Brood Egg | summon | mode | placed in prep; hatches into a random beast at wave start | 🐣 `hatchling_egg` (i): hatches three small biters<br>🥫 `tin_egg` (i): hatches an armored beast | i | 3 |
| `moth` | 🦋 | Brood Moth | summon | none | flyer; drops hatchlings on bugs from range | 🌺 `endless_moth` (i): drops twice as often<br>🪶 `iron_moth` (i): tougher hatchlings | i | 3 |
| `lasher` | 🐙 | Lasher | support | passive | every 8 s pulls a bug to the front line and holds it | 🦀 `grip_lasher` (i): holds two bugs<br>🦑 `long_lasher` (i): pulls from twice as far | i | 3 |

| Kind | | Name | Tier | Ability | Idea | Paths | St | P |
|---|---|---|---|---|---|---|---|---|
| `psi_empress` | 👸 | Psi Empress | hero 500 | active | Q: psi blast cone | 💜 `grip_empress` (i): crushing grip on one bug<br>💫 `starborn` (i): great tier: wing beam and a nova | i | 3 |
| `hive_queen` | 🧚‍♀️ | Hive Queen | hero 500 | active | Q: spawn a brood; regen aura | 🪷 `eternal_mother` (i): acid vomit slows; spawns creepers<br>🪻 `frenzy_queen` (i): mass frenzy on the brood | D | 2 |
| `plague_admiral` | 🧛‍♂️ | Plague Admiral | hero 500 | active | Q: spawn four short-lived husks | 👹 `beast_form` (i): huge beast with rockets<br>⚓ `plague_ship` (i): flying ship that drops husks | i | 3 |

## Later

Rows parked until a pack fits them: the hybrids.

| Kind | | Name | Tier | Ability | Idea | Paths | St | P |
|---|---|---|---|---|---|---|---|---|
| `chimera` | 👺 | Chimera | hero 500 | active | Q: bio-barrage; claws | 👿 `giant_chimera` (i): great tier, much bigger<br>🧠 `mind_chimera` (i): storm caster | i | 3 |

## Mechanics wanted

Beasts were designed with mechanics `sim/squad.gd` already has. These would let them play as intended; each is a sim rule (and a view label) to build once:

- **Out-of-combat regen:** `regen` that only ticks after a unit has not been hit for a few seconds (the beast rule). Today regen ticks all the time, so beasts just heal slowly in the fight.
- **Leap / charge:** jump onto a bug from a few tiles and stun where it lands (pouncer, fox, pack alpha, charger, rampager, sky leaper). Today these are plain speed.
- **Melee on-hit effects:** `chill` and shell `stun` only apply to cone and shot attacks; a melee bite ignores them. Wanted for a stunning hound bite or frost claws.
- **Revive once a round:** the undying buffalo idea; the buffalo is a taunting wall instead.
- **Poison cloud aura:** steady damage to bugs around a unit (the toxic boar idea; the razorback uses thorns instead).
- **Bouncing shots:** a shot that jumps to 2 or 3 more bugs (glaive bat, crow). The bat is a plain flyer for now.
- **Line / piercing shots:** spines that hit every bug in a line (burrower, spinehunter). They use a small splash for now.
- **Hidden while burrowed:** bugs ignore a burrowed croc until it fires.
- **Grow on kills:** the glutton (pack alpha path).
- **Ability display names:** `_use` matches the ability `name`, so the mammoth's stomp is a `quake` and shows as "Quake". A separate display name would let beasts call it stomp or roar.
- **Burrow label in the view:** `view/squad_view.gd` has a label, glyph and tooltip for `siege` but not for the croc's `burrow` mode, which shows as "Burrow" with the default glyph and no tooltip text.

## Open questions

- Swarm allies (🐝 🐜 🐛 🦟) may read as enemy bugs. The enemy is only the zombie now and units draw as pixel art, so the nurse bee is built; the rest of the swarm is designed under beasts.
- Plant, hauler, nest and nurse numbers are untuned first guesses; the scripted bot has not been rerun with them.
- Beast numbers are a first pass and the scripted bot has not been rerun on maps with beasts (the 20-minute full run).
- Builder turrets: placed in prep, rebuilt by themselves; the fort paths last the round. The user judges the feel.
