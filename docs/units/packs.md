# Unit packs

Units come in three packs: **humans**, **beasts** and **machines**. Everything in the roster is designed around these three, so a player learns one pack's rule at a time (like Super Auto Pets packs). Each pack is one file in `data/squad/packs/` (`humans.json`, `beasts.json`, `machines.json`) holding its units, paths, heroes and bundles. Catalog rows that fit none of the three are parked as `later`. The tracker is `catalog.csv` (see README.md); the tables below are generated from it.

## Ability budget

There is no fixed limit. The prep phase can be deep: placing several turrets, each with its own key, setting modes and choosing paths is fine, even 20 steps in one room. What stays light is the battle: a wave should not ask for many button presses in one room. So:

- Most units have no button. They use **passive** traits (auras, armor, regen, thorns, taunts, on-death) or nothing.
- Where a unit needs a choice, it is a **mode** set once in the build phase: siege the howitzer, burrow the burrower. Then it is never touched in the wave.
- **auto** abilities fire by themselves (medic mend, titan quake, mammoth stomp) and cost no attention.
- **prep** actions are unlimited: a builder places its turret before the wave and rebuilds it by itself.
- **active** abilities pressed during a wave are kept few per room. A pack has a handful at most; a hero has one.

## The three packs

| Pack | Rule it teaches | Base units | Heroes (500 / 1000) | In-wave actives (Q) |
|---|---|---|---|---|
| humans | positioning (melee in front, ranged behind) and structures set before the wave | guard, archer, flamer, medic, sapper; chemist, welder, mechanic, astronaut, bombardier | warden, sage / - | archer volley, sapper charge, warden rampart, sage nova (builder Q is a prep action) |
| beasts | beasts look after themselves: pull a hurt one back, don't heal it | wolf, bear, rhino, mammoth, toad, quillback, snapper, croc, bat | pack_alpha, eagle / dragon, titan | dragon meteor only |
| machines | set a mode in prep and leave it; machines are armored | howitzer, walker, buggy, rover | iron_sergeant / war_engine | thunderer barrage (a path), war_engine barrage |

There are no fixed maps: each run drafts its rooms, and units unlock across runs. A run starts with the starter roster (`STARTER` in `sim/squad_defs.gd`: guard, archer, flamer, medic, warden), and every run's end screen offers new units to unlock from any of the three packs (`UNLOCK_ALL` in `view/app.gd` unlocks everything for testing). A pack bundle only rolls once all its units are unlocked; until then a fresh unlock drops as a bundle of its own.

Where the earlier ten themes went: militia, builders and outlaws are **humans**; machines and skyfleet are **machines** (the skyfleet birds went to beasts); beasts stay **beasts**; each champion went to the pack of its theme; constructs, mystics, swarm and void are **later**.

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
- **Built:** 9 base units with 18 paths, 2 heroes and 2 great heroes (dragon and titan moved here from the old champions file). Numbers are first-pass, set against human units of similar cost; the user tunes feel by playing.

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

## Machines

Vehicles: artillery, walkers, cars and rovers; later mines, an ambulance, a battle bus and the aircraft of the old skyfleet.

- **Rule:** set a mode in prep and leave it (siege the howitzer once). Machines are armored and repair themselves rather than being healed.
- **Built:** 4 base units with 8 paths, the Iron Sergeant (a hero tank that sieges) and the War Engine (great hero: repairs, speeds allies' attacks, Q barrage). **Designed next:** snapmine, ambulance.

| Kind | | Name | Role | Ability | Idea | Paths | St | P |
|---|---|---|---|---|---|---|---|---|
| `howitzer` | 🚜 | Howitzer | ranged | mode | siege in prep: long-range splash, cannot move | 🚛 `bastion` (I): more hp; longer, heavier siege<br>🚚 `breaker` (I): faster shells that stun briefly | I | 1 |
| `walker` | 🤖 | Walker | melee | passive | slow armored stomping walker; cleaves; repairs itself to half | 🛡️ `aegis` (I): heavy armor, thorns, taunts<br>🚀 `thunderer` (I): Q: barrage that stuns | I | 1 |
| `buggy` | 🏎️ | Buggy | cone | passive | fast flame buggy | 🏍️ `outrider` (I): fast bike that regenerates<br>🚒 `torcher` (I): armored, slower, bigger flame | I | 1 |
| `rover` | 🛻 | Rover | ranged | passive | gun rover | 🚓 `command_car` (I): aura that buffs allies<br>🚙 `lancer` (I): long-range rail gun | I | 1 |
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

## Later

Rows parked until one of the three packs fits them, or a fourth pack is opened: constructs (shields), mystics (casters), swarm (bodies that make bodies; their insect emoji read as enemies), void (hidden units), and their heroes. Keep them; they are ideas, not cuts.

| Kind | | Name | Role | Ability | Idea | Paths | St | P |
|---|---|---|---|---|---|---|---|---|
| `stormcaller` | 🧙‍♂️ | Stormcaller | support | active | Q: storm on an area (the pack's one big spell) | 🧑‍⚖️ `judge` (i): storm marks bugs to take more damage<br>⛈️ `thundercaller` (i): bigger storm | D | 2 |
| `sunborn` | 🌞 | Sunborn | ranged | none | energy being; splash bolts; all shield, no hp | 🌝 `eclipse` (i): bolts stun briefly<br>🌟 `radiant` (i): aura burns bugs nearby | D | 2 |
| `mesmer` | 🌚 | Mesmer | support | passive | every 20 s turns the biggest bug nearby to fight for you for 8 s | 😵‍💫 `confuser` (i): bugs in an area attack each other<br>🌪️ `whirlmind` (i): stuns a clump instead | D | 2 |
| `ward_monk` | 🧘 | Ward Monk | support | mode | in prep raises a force wall; aura cuts damage allies take | 🙏 `haste_monk` (i): aura speeds allied attacks<br>🧘‍♂️ `hush_monk` (i): no wall; bigger damage-cut aura<br>🧘‍♀️ `twin_ward` (i): two walls | D | 2 |
| `seeress` | 🧙‍♀️ | Seeress | trap | mode | in prep sets a stasis ward that freezes the first pack to touch it | 🪬 `farseer` (i): two wards<br>🏮 `lantern_seeress` (i): no wards; strong beam vs small bugs | D | 2 |
| `glaivist` | 🧝‍♂️ | Glaivist | ranged | passive | glaive bounces to a second bug | 🙇 `devotee` (i): gives its shield to a hurt ally<br>🪄 `drainer` (i): shots slow | D | 2 |
| `timekeeper` | 👵 | Timekeeper | support | active | Q: time field slows all bugs in an area for 6 s | ⏱️ `hastekeeper` (i): field speeds allies instead<br>⌛ `stillkeeper` (i): smaller field that stops bugs fully | i | 3 |
| `lightweaver` | 🧚‍♂️ | Lightweaver | heal | passive | restores shields to allies around it | 🧶 `bondweaver` (i): shares damage with one ally<br>💖 `mender` (i): heals in a pulse every 6 s | i | 3 |
| `strider` | 👾 | Strider | ranged | passive | shielded walker; blinks back when its shield breaks | 👽 `blinker` (i): more blinks, faster shots<br>🦾 `phase_strider` (i): blink restores shield | D | 2 |
| `temple_walker` | 🏛️ | Temple Walker | ranged | passive | barrier absorbs the first 200 damage each wave; bonus vs big bugs | 🪡 `piercer` (i): shots pierce<br>🎆 `scatterer` (i): shots splash | D | 2 |
| `stilt` | 🦿 | Stiltwalker | beam | none | tall walker; beam sweeps a line of bugs | 🎯 `longshot` (i): one huge charged shot instead of a sweep<br>🕯️ `pyre_stilt` (i): beam leaves fire | D | 2 |
| `slug` | 🐌 | Bomb Slug | lob | none | slow crawler; rolls a bomb that blows up a clump | 💥 `bombslug` (i): super bomb every 3rd shot<br>🐚 `twin_slug` (i): two smaller bombs | D | 2 |
| `orb` | 🔮 | Nova Orb | support | passive | every 15 s releases a nova on the densest clump | 🎱 `quick_orb` (i): smaller nova every 8 s<br>🌕 `sunorb` (i): bigger nova | D | 2 |
| `mimic` | 🪞 | Mimic | support | passive | copies the attack of the strongest ally beside it | 😼 `copycat` (i): copies at full strength<br>🪆 `nesting_doll` (i): splits into two mimics when it dies | i | 3 |
| `mote` | 🧿 | Mote | ranged | passive | floating drone; zaps bugs; recharges shields of constructs | 🔋 `recharger` (i): only recharges shields, much faster<br>🌩️ `zapper` (i): only fights, faster zaps | i | 3 |
| `shard` | 🔷 | Shard | beam | passive | crystal minion; beam sometimes sparks a tiny storm | 🔶 `ember_shard` (i): beam burns<br>🔹 `resonant_shard` (i): stronger next to other shards | i | 3 |
| `nurse` | 🐝 | Nurse Bee | heal | passive | every 8 s a big heal on the most hurt ally | 🌼 `bloom_nurse` (i): heals all allies a little<br>🌸 `swift_nurse` (i): heal every 4 s | D | 2 |
| `nest` | 🪺 | Brood Nest | summon | mode | rooted in prep; hatches 2 short-lived biters every 15 s | 🪵 `burrow_nest` (i): hatchlings pop up at the front<br>🌰 `creeper_nest` (i): hatchlings explode<br>🪹 `winged_nest` (i): hatchlings fly | D | 2 |
| `puffer` | 🐡 | Puffer | melee | passive | rolls into bugs and bursts (splash, dies) | 🐟 `launcher` (i): launches itself from 6 tiles<br>🐠 `splitter` (i): splits into 2 small puffers | D | 2 |
| `ant` | 🐜 | Brood Ant | melee | none | fast biter that lives for one wave | 👑 `ant_queen` (i): grows stronger with each kill<br>🌶️ `fire_ant` (i): bites burn | D | 2 |
| `sporecap` | 🍄 | Sporecap | support | passive | every 10 s roots the densest clump of bugs in place | 🧫 `petri` (i): roots more often, smaller area<br>🍄‍🟫 `rootcap` (i): rooted bugs also take damage | D | 2 |
| `grub` | 🐛 | Plague Grub | support | passive | a dark cloud where allies inside take half damage | 🌫️ `cloudgrub` (i): bigger cloud<br>🪱 `rotgrub` (i): cloud poisons bugs instead | i | 3 |
| `mosquito` | 🦟 | Bloodsucker | ranged | passive | flyer; drains a bug and heals itself | 🪰 `blinder` (i): a cloud that stops spitters<br>🦠 `bomb_tick` (i): parasite bursts on its host | i | 3 |
| `egg` | 🥚 | Brood Egg | summon | mode | placed in prep; hatches into a random beast at wave start | 🐣 `hatchling_egg` (i): hatches three small biters<br>🥫 `tin_egg` (i): hatches an armored beast | i | 3 |
| `moth` | 🦋 | Brood Moth | summon | none | flyer; drops hatchlings on bugs from range | 🌺 `endless_moth` (i): drops twice as often<br>🪶 `iron_moth` (i): tougher hatchlings | i | 3 |
| `lasher` | 🐙 | Lasher | support | passive | every 8 s pulls a bug to the front line and holds it | 🦀 `grip_lasher` (i): holds two bugs<br>🦑 `long_lasher` (i): pulls from twice as far | i | 3 |
| `shade` | 👤 | Shade | melee | passive | always hidden; huge slow blade | 🩸 `bloodshade` (i): heals on kill<br>👥 `vengeblade` (i): blinks to the next bug after a kill | D | 2 |
| `dark_lens` | 💠 | Dark Lens | beam | none | flyer; beam grows stronger the longer it holds one bug | ❇️ `bounce_lens` (i): beam bounces to 3 bugs<br>✴️ `bright_lens` (i): beam splashes | D | 2 |
| `duskblade` | 👻 | Duskblade | melee | passive | shadow-charges the first bug; a dark coil pulls bugs in | 🪢 `coilblade` (i): bigger pull<br>😶 `flicker` (i): charges again on every kill | D | 2 |
| `seeing_eye` | 👁️ | Seeing Eye | support | passive | floating eye; bugs it sees take 15% more damage | 🕶️ `cruel_eye` (i): 25% more damage, smaller sight<br>👀 `far_eye` (i): sees twice as far | i | 3 |
| `rift` | 🕳️ | Rift | trap | mode | opened in prep on the lane; bugs that step in reappear further back | 🌑 `great_rift` (i): wider rift<br>🚪 `warp_door` (i): spits out a small ally every 20 s | i | 3 |
| `veil` | 😶‍🌫️ | Veil | support | passive | allies around it are hidden from spitters | 🎐 `recall_veil` (i): pulls dying allies back to it once<br>🧊 `stasis_veil` (i): every 20 s freezes a pack | i | 3 |
| `wisp` | 🌀 | Wisp | beam | passive | drains bugs: they slow and it heals | ☀️ `solar_wisp` (i): beam burns instead<br>✨ `spark_wisp` (i): leaves an egg that hatches another wisp | i | 3 |
| `revenant` | 💀 | Revenant | support | passive | once per wave raises a fallen ally as a ghost for 10 s | ☠️ `gravecaller` (i): raises two<br>🪦 `undertaker` (i): ghost lasts 20 s | i | 3 |

### Later heroes

| Kind | | Name | Tier | Ability | Idea | Paths | St | P |
|---|---|---|---|---|---|---|---|---|
| `psi_empress` | 👸 | Psi Empress | hero 500 | active | Q: psi blast cone | 💜 `grip_empress` (i): crushing grip on one bug<br>💫 `starborn` (i): great tier: wing beam and a nova | i | 3 |
| `suit_pilot` | 👨‍🚀 | Suit Pilot | hero 500 | active | Q: solar cannon; picks a combat suit | 🔧 `siege_suit` (i): purification blast<br>👩‍🚀 `stasis_suit` (i): freezes an area | i | 3 |
| `crystal_giant` | 💎 | Crystal Giant | great 1000 | active | Q: summon charged shards | ❄️ `essence_giant` (i): weakening wave<br>🪩 `form_giant` (i): psionic gale | i | 3 |
| `hive_queen` | 🧚‍♀️ | Hive Queen | hero 500 | active | Q: spawn a brood; regen aura | 🪷 `eternal_mother` (i): acid vomit slows; spawns creepers<br>🪻 `frenzy_queen` (i): mass frenzy on the brood | D | 2 |
| `plague_admiral` | 🧛‍♂️ | Plague Admiral | hero 500 | active | Q: spawn four short-lived husks | 👹 `beast_form` (i): huge beast with rockets<br>⚓ `plague_ship` (i): flying ship that drops husks | i | 3 |
| `chimera` | 👺 | Chimera | hero 500 | active | Q: bio-barrage; claws | 👿 `giant_chimera` (i): great tier, much bigger<br>🧠 `mind_chimera` (i): storm caster | i | 3 |
| `star_ark` | 🪐 | Star Ark | great 1000 | active | Q: time field; hides allies under it | 🌌 `black_ark` (i): black hole<br>🌘 `moon_ark` (i): warps in a beam flyer | i | 3 |
| `prime_construct` | 🗼 | Prime Construct | great 1000 | active | Q: purifying beam; spawns motes | ✂️ `cutter` (i): cutting beam along a line<br>🎛️ `mote_lord` (i): more motes | i | 3 |
| `dread_lord` | 😈 | Dread Lord | great 1000 | active | Q: destruction wave; drains souls | ⚔️ `first_blade` (i): blink strikes<br>❤️‍🔥 `soulbinder` (i): grows with each ally lost | i | 3 |
| `sun_king` | 🤴 | Sun King | great 1000 | active | Q: lightning dash; twin blades | 🌅 `dawn_king` (i): giant energy form, forked lightning<br>👼 `spirit` (i): energy beam and vortex | i | 3 |
| `voidwalker` | 🫥 | Voidwalker | hero 500 | active | Q: blink strike; always hidden | 🌒 `moon_mother` (i): shadow clones<br>🏺 `relic_walker` (i): great tier, shadow cleave | D | 2 |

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

- Swarm allies (🐝 🐜 🐛 🦟) may read as enemy bugs; they stay `later` until they get other emoji or a team tint.
- Beast numbers are a first pass and the scripted bot has not been rerun on maps with beasts (the 20-minute full run).
- Builder turrets: placed in prep, rebuilt by themselves; the fort paths last the round. The user judges the feel.
