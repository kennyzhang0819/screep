# Unit packs

Units come in themed packs, like Super Auto Pets. A new player starts with one pack and the campaign opens one more per map, so each pack is learned on its own before it is mixed with the rest. Every pack has one teachable rule. The tracker is `catalog.csv` (see README.md); this page is the plan it is built from, and the tables here were generated from it.

## Ability budget

There is no fixed limit. The prep phase can be deep: placing several turrets, each with its own key, setting modes and choosing paths is fine, even 20 steps in one room. What stays light is the battle: a wave should not ask for many button presses in one room. So:

- Most units have no button. They use **passive** traits (auras, armor, regen, on-death) or nothing.
- Where a unit needs a choice, it is a **mode** set once in the build phase: siege the howitzer, place the wall, burrow the burrower, pick the bomber's circle. Then it is never touched in the wave.
- **auto** abilities fire by themselves (medic mend, titan quake) and cost no attention.
- **prep** actions are unlimited: a unit may have several (a builder placing five different turrets on five keys).
- **active** abilities pressed during a wave are kept few per room. Most packs have one or two, a champion has one.

## Unlock order

| # | Pack | Unlocked by | Rule it teaches | In-battle actives (base units) |
|---|---|---|---|---|
| 1 | militia | First Choke | positioning: melee in front, ranged behind | 2 |
| 2 | builders | Twin Gates | structures placed before the wave hold a spot | 5 |
| 3 | machines | Three Halls | set a mode in prep, then leave it | 0 |
| 4 | beasts | Hive Run | regenerate out of combat: rotate the front line | 0 |
| 5 | outlaws | map 5 (new) | bounty: kills pay chips | 0 |
| 6 | skyfleet | map 6 (new) | flyers cross walls and rooms | 0 |
| 7 | mystics | map 7 (new) | few bodies, big spells | 2 |
| 8 | constructs | map 8 (new) | shields recharge out of combat | 0 |
| 9 | swarm | map 9 (new) | bodies that make bodies | 0 |
| 10 | void | map 10 (new) | hidden until they strike | 0 |
| - | champions | chips; a champion is offered once its theme pack is unlocked | One strong unit per room with at most one Q | 1 each |

The first four maps already exist (`data/squad/campaign.json`); from map 5 on, each new map adds one pack. On a map, bundles only draw from unlocked packs (`BUNDLES[*].packs` already records which packs a bundle needs). A later step could let the player pick 2 or 3 unlocked packs before a run.

## Paths

Every base unit has 2 (sometimes 3) specialization paths, bought with chips, permanent once chosen. In the pack JSON a path is a `variants` entry with `from` and its own kind, name and emoji. Many near-duplicate Zealot Defense units (the seven zealot forms, the siege tank family) fold into one base and its paths; the rest are marked `merged` in the catalog.

Status key: **I** implemented, **P** in progress, **D** designed, **i** idea.

## 1. Militia

Foot soldiers with plain weapons: blades, bows, fire, medicine, bombs.

- **Rule:** Placement is the skill. Melee stands in front, ranged and healers behind; nothing needs a button to work.
- **Unlocked by:** First Choke.
- **Base units:** 8. **Actives:** archer volley and sapper charge today (2). New militia units add none.

| Kind | | Name | Role | Ability | Idea | Paths | St | P |
|---|---|---|---|---|---|---|---|---|
| `guard` | 💂 | Guard | melee | passive | armored front-line blocker | 👮 `bulwark` (P): more armor; taunts bugs around it every 7 s<br>🧌 `berserker` (P): no armor; fast cleaving hits<br>💂‍♀️ `reborn` (i): once per round stands back up at half hp | I | 1 |
| `archer` | 🧝 | Archer | ranged | active | steady ranged fire; Q: volley on an area | 🕵️ `marksman` (P): long range, slow heavy shots, no volley<br>🥷 `skirmisher` (P): fast, rapid fire, shorter range<br>🧝‍♀️ `shieldbearer` (i): carries a buckler: armor, slower shots | I | 1 |
| `flamer` | 🧑‍🚒 | Flamer | cone | passive | short flame cone; leaves napalm when it dies | 🦹 `incinerator` (P): longer, hotter cone; bigger napalm<br>🧞 `frostcaller` (P): cone chills bugs<br>👩‍🚒 `venomist` (i): cone poisons; ticks after the bug leaves | I | 1 |
| `medic` | 🧑‍⚕️ | Medic | heal | auto | heals allies around it by itself | 🧚 `angel` (P): stronger heals<br>🦸 `combat_medic` (P): tough medic that also shoots | I | 1 |
| `sapper` | 👷 | Sapper | lob | active | lobbed charges with splash; Q: big charge | 🤾 `grenadier` (P): faster, shorter lobs<br>🤹 `demolisher` (P): bigger charge; blows up when it dies | I | 1 |
| `raider` | 🏃 | Raider | ranged | passive | fast skirmisher; tosses a small charge every 6 s by itself | 🤸 `acrobat` (D): charges knock bugs back<br>🏃‍♂️ `minelayer` (D): drops a mine where it stands every 10 s | D | 1 |
| `conscript` | 🙋‍♂️ | Conscript | ranged | - | very cheap rifle; comes in big numbers | 🧍‍♂️ `regular` (D): better rifle, more hp<br>👨‍🦰 `flametrooper` (D): swaps the rifle for a small flamer | D | 1 |
| `herald` | 🧑‍🎤 | Herald | support | passive | aura: allies around it attack 15% faster | 👨‍🎤 `warcrier` (D): aura gives damage instead<br>👩‍🎤 `ironsinger` (D): aura gives armor instead | D | 1 |

## 2. Builders

Professionals who each set up one structure: turrets, walls, plants, a soup pot.

- **Rule:** A structure holds a spot. You choose where it goes before the wave; then it works alone.
- **Unlocked by:** Twin Gates.
- **Base units:** 10. **Actives:** today every builder has a Q every 20 s during the wave. Plan: builders place their turrets in prep instead (several turrets and keys per builder are fine), so the pack asks for nothing during the wave. Each builder's first path (brewer, forgemaster, technician, lightsmith, cadet) already turns that into one turret that lasts the round. New builders (mason, farmer, cook, hacker, painter) are all prep modes.

| Kind | | Name | Role | Ability | Idea | Paths | St | P |
|---|---|---|---|---|---|---|---|---|
| `chemist` | 🧑‍🔬 | Chemist | builder | active | Q: glue turret that slows bugs | 🧑‍🍳 `brewer` (P): one glue turret that lasts the whole round<br>🧓 `herbalist` (P): no turret; shots chill | I | 1 |
| `welder` | 🧑‍🏭 | Welder | builder | active | Q: flame turret | 🧔 `forgemaster` (P): one flame turret that lasts the whole round<br>🏋️ `strongarm` (P): no turret; armored flame fighter | I | 1 |
| `mechanic` | 🧑‍🔧 | Mechanic | builder | active | Q: lightning turret | 🧑‍💻 `technician` (P): one lightning turret that lasts the whole round<br>🧗 `lineman` (P): no turret; heavy long-range zaps | I | 1 |
| `astronaut` | 🧑‍🚀 | Astronaut | builder | active | Q: laser turret | 🧑‍🎨 `lightsmith` (P): one laser turret that lasts the whole round<br>🛸 `saucer` (P): no turret; flies a small gun saucer | I | 1 |
| `bombardier` | 🧑‍✈️ | Bombardier | builder | active | Q: mortar turret | 🧑‍🎓 `cadet` (P): one mortar that lasts the whole round<br>🕴️ `spotter` (P): no turret; aura that helps allies hit | I | 1 |
| `mason` | 👷‍♀️ | Mason | builder | mode | in prep builds a wall that bugs must chew through | 👷‍♂️ `fortifier` (D): wall has two firing slots for ranged allies<br>🦺 `gatewright` (D): gate wall: open for allies, shut for bugs | D | 1 |
| `farmer` | 🧑‍🌾 | Farmer | builder | mode | in prep plants a thorn bush that stabs bugs walking past | 👩‍🌾 `sporeherd` (i): plants a spore pod: ranged, good vs crowds<br>👨‍🌾 `vinetender` (i): plants creeping vines that slow bugs | D | 2 |
| `cook` | 👨‍🍳 | Cook | builder | mode | in prep sets a soup pot that slowly heals units around it | 👩‍🍳 `feastmaster` (D): bigger pot, wider heal<br>🫕 `wardcook` (D): pot also gives a damage shield | D | 1 |
| `hacker` | 👩‍💻 | Hacker | builder | mode | in prep drops an auto-gun drone | 👨‍💻 `railhacker` (i): drone is a rail gun<br>🧐 `analyst` (i): no drone; bugs in reach take 15% more damage | i | 3 |
| `painter` | 👩‍🎨 | Painter | builder | mode | in prep paints a decoy that bugs attack first | 👨‍🎨 `mirrorist` (i): decoy reflects some damage<br>🎭 `crowdmaker` (i): three small decoys | i | 3 |

## 3. Machines

Vehicles: artillery, walkers, cars, mines, an ambulance.

- **Rule:** Set a mode in prep and leave it (siege the howitzer once). Machines are armored and are repaired, not healed.
- **Unlocked by:** Three Halls.
- **Base units:** 8. **Actives:** thunderer's barrage only (1, on a path). Siege, mines, the battle bus and the field hospital are prep modes.

| Kind | | Name | Role | Ability | Idea | Paths | St | P |
|---|---|---|---|---|---|---|---|---|
| `howitzer` | 🚜 | Howitzer | ranged | mode | siege in prep: long-range splash, cannot move | 🚛 `bastion` (P): more hp; longer, heavier siege<br>🚚 `breaker` (P): faster shells that stun briefly | P | 1 |
| `walker` | 🤖 | Walker | ranged | passive | slow armored gun walker; self-repairs | 🚀 `thunderer` (P): Q: barrage that stuns<br>🛡️ `aegis` (P): heavy armor, thorns, taunts | P | 1 |
| `buggy` | 🏎️ | Buggy | cone | - | fast flame buggy | 🚒 `torcher` (P): armored, slower, bigger flame<br>🏍️ `outrider` (P): fast bike that regenerates | P | 1 |
| `rover` | 🛻 | Rover | ranged | passive | gun rover | 🚙 `lancer` (P): long-range rail gun<br>🚓 `command_car` (P): aura that buffs allies | P | 1 |
| `snapmine` | 🪤 | Snapmine | trap | mode | placed in prep, hidden; fires a splash missile every 20 s | 🧨 `clustermine` (D): missile splits into 3<br>⚙️ `buzzbot` (D): laser that burns everything around it | D | 1 |
| `ambulance` | 🚑 | Ambulance | heal | passive | heals every living ally around it a little | 🏥 `field_hospital` (D): in prep parks and becomes a big heal station<br>🚐 `paramedic_van` (D): faster heals, smaller area | D | 1 |
| `battle_bus` | 🚌 | Battle Bus | support | mode | in prep load up to 4 infantry; they shoot from inside, safe | 🚍 `armored_bus` (i): bus has its own gun<br>🚎 `hive_bus` (i): spawns small biters when destroyed | i | 3 |
| `prowler` | 🐈‍⬛ | Prowler | melee | passive | robot cat; splash claws, shocks bugs around it | 🛞 `dozer` (i): damage grows while it keeps fighting<br>🐈 `stormcat` (i): bigger shock field | i | 3 |

## 4. Beasts

Creatures: wolves, rhinos, bears, spitting toads and long-necks, a few flyers.

- **Rule:** Beasts regenerate when nothing is hitting them, so you rotate a hurt front line back instead of healing it.
- **Unlocked by:** Hive Run.
- **Base units:** 12. **Actives:** none. The burrower burrows in prep (mode).

| Kind | | Name | Role | Ability | Idea | Paths | St | P |
|---|---|---|---|---|---|---|---|---|
| `wolf` | 🐺 | Dire Wolf | melee | passive | fast cheap melee; regenerates out of combat | 🦊 `fox` (D): leaps onto bugs from 3 tiles<br>🐕 `hound` (D): every 4th bite stuns | D | 1 |
| `snapper` | 🐢 | Snapper | ranged | passive | armored spitter; regenerates very fast when not hit | 🦨 `stinkback` (D): spit slows<br>🦎 `igniter` (D): fire breath cone instead of spit | D | 1 |
| `toad` | 🐸 | Bile Toad | lob | passive | lobs bile; every 8 s a big glob on the densest clump | 🦛 `hippo` (D): two globs at once<br>🦞 `lobster` (D): armored, faster lobs | D | 1 |
| `longneck` | 🦕 | Longneck | lob | - | very long range acid spit | 🦖 `rex` (i): spit leaves a spike that hits again<br>🦙 `llama` (i): faster splash spit | D | 2 |
| `quillback` | 🦔 | Quillback | ranged | passive | spine shooter; regenerates out of combat | 🦡 `spinehunter` (D): spines also hit a cone behind the target<br>🦝 `wildquill` (D): faster spines, less hp | D | 1 |
| `croc` | 🐊 | Burrower | ranged | mode | burrows in prep; spines hit every bug in a line | 🦈 `spearjaw` (D): one long spike, bonus vs big bugs<br>🐍 `sand_serpent` (D): longer line, more damage | D | 1 |
| `rhino` | 🦏 | Rhino | melee | passive | cleaving horn; immune to slows and stuns | 🐗 `toxic_boar` (D): poison cloud around it<br>🐃 `undying_buffalo` (D): revives once per round | D | 1 |
| `mammoth` | 🦣 | Mammoth | melee | passive | huge melee; swipes hit every bug around it | 🐘 `war_elephant` (i): spike bursts at range<br>🦬 `tyrant_bison` (i): bigger; hits flyers too<br>🫎 `charger` (i): charges the first bug each wave | D | 2 |
| `bear` | 🐻 | Brute Bear | melee | passive | durable bruiser; rapid regeneration | 🐻‍❄️ `polar_bear` (D): bigger, heavier hits<br>🐼 `rot_panda` (D): leaves a poison cloud when it dies | D | 1 |
| `bat` | 🦇 | Glaive Bat | ranged | passive | flyer; its shot bounces to 3 bugs | 🦉 `night_owl` (i): pulls one bug back every 10 s<br>🐦‍⬛ `crow` (i): bounces keep full damage | D | 2 |
| `eagle` | 🦅 | Sky Eagle | lob | - | flyer; long-range acid drops on ground bugs | 🦢 `acid_swan` (i): acid splashes<br>🪿 `war_goose` (i): faster; also hits flyers | D | 2 |
| `pouncer` | 🐆 | Pouncer | melee | passive | leaps at a bug from 4 tiles and stuns it | 🐅 `tiger` (i): landing stuns all bugs nearby<br>🦘 `kangaroo` (i): leaps again on every kill | D | 2 |

## 5. Outlaws

Hired guns: gunslingers, brawlers, convicts, rioters, a back-alley doctor.

- **Rule:** Bounty: outlaw kills pay a few chips, so keeping them alive pays for the next roll. They are fragile.
- **Unlocked by:** map 5 (new).
- **Base units:** 8. **Actives:** none.

| Kind | | Name | Role | Ability | Idea | Paths | St | P |
|---|---|---|---|---|---|---|---|---|
| `gunslinger` | 🤠 | Gunslinger | ranged | passive | heavy single shots; first shot each wave crits; bounty | 🦹‍♀️ `desperado` (i): two quick shots instead of one heavy<br>🕵️‍♂️ `bounty_hunter` (i): double bounty on big bugs | D | 2 |
| `brawler` | 🧔‍♀️ | Brawler | melee | passive | splash punches; hooks one bug in every 10 s; bounty | 💪 `hulk` (i): much more hp, slower<br>🥊 `prizefighter` (i): faster punches, combo stun | D | 2 |
| `convict` | 👨‍🦲 | Convict | melee | - | very cheap fists; comes in crowds | 👩‍🦲 `glowfist` (i): glowing fists: small splash<br>🧑‍🦲 `ex_agent` (i): fast, hard-hitting fists | D | 2 |
| `rioter` | 👱 | Rioter | lob | - | throws fire bottles; small burning splash | 👱‍♂️ `firebomber` (i): bigger firebombs<br>🏄 `beach_bum` (i): just punches, but very cheap and very many | D | 2 |
| `quack` | 👨‍⚕️ | Back-Alley Doc | heal | passive | heals in bursts; overheal becomes a shield | 👩‍⚕️ `stim_doc` (i): healed allies attack faster for 3 s<br>🩺 `matrix_doc` (i): shields one ally from its next big hit | D | 2 |
| `hitman` | 🤵 | Hitman | ranged | passive | hidden until it fires; every 12 s a pulse stuns bugs around it | 🤵‍♂️ `cleaner` (i): stays hidden longer, more damage<br>🤵‍♀️ `screamer` (i): bigger stun pulse | D | 2 |
| `fence` | 🧑‍💼 | Fence | support | passive | does not fight; pays chips at the end of each round it survives | 👨‍💼 `banker` (i): pays interest on chips held<br>👩‍💼 `smuggler` (i): once per run, a free shop buy | i | 3 |
| `duelist` | 🤺 | Duelist | melee | passive | fast single-target lunges; bounty | 👨‍🦱 `riposte` (i): strikes back at the bug that hit it<br>👩‍🦱 `flurry` (i): every 5th lunge hits 3 bugs | i | 3 |

## 6. Skyfleet

Flyers: gunships, two-mode fighters, bombers, a balloon, a drone mother.

- **Rule:** Flyers ignore walls and may leave their room to help a neighbour, like the dragon. Spitters can hit them.
- **Unlocked by:** map 6 (new).
- **Base units:** 8. **Actives:** none. The skyhawk (fly or land) and the bomber (pick a circle) are prep modes.

| Kind | | Name | Role | Ability | Idea | Paths | St | P |
|---|---|---|---|---|---|---|---|---|
| `chopper` | 🚁 | Gunship | ranged | - | rocket strafes on ground bugs | 🌙 `silent_gunship` (i): hidden from spitters<br>🎇 `rocket_gunship` (i): rocket barrage with splash | D | 2 |
| `skyhawk` | 🛩️ | Skyhawk | ranged | mode | prep mode: fly (fast, long range) or land (walker, gatling) | 🪁 `kitehawk` (i): air mode hits harder<br>🗜️ `ironhawk` (i): land mode is armored | D | 2 |
| `jet` | ✈️ | Jet | ranged | - | fast flyer with laser bursts | 🌃 `night_jet` (i): hidden until it fires<br>💨 `streak_jet` (i): more hp, faster lasers | i | 3 |
| `cruiser` | ⛴️ | Cruiser | ranged | passive | big slow flyer; every 15 s a huge shot at the biggest bug | ☄️ `broadside` (i): missile pods with splash<br>🌠 `long_gun` (i): huge shot every 8 s | i | 3 |
| `bomber` | 🛫 | Bomber | lob | mode | in prep pick a circle; it bombs bugs inside all wave | 🛬 `raid_bomber` (i): bigger circle<br>🍂 `spore_bomber` (i): bombs leave lingering spores | D | 2 |
| `balloon` | 🎈 | Science Balloon | support | passive | shields the most hurt ally every 10 s | ☢️ `irradiator` (i): instead burns the biggest bug<br>🧰 `repair_drop` (i): repairs machines | i | 3 |
| `drone_mother` | 🛰️ | Drone Mother | summon | passive | launches small drones that attack | 📡 `drone_swarm` (i): twice as many drones<br>📶 `drone_queen` (i): tougher drones and a beam | i | 3 |
| `firebird` | 🐦‍🔥 | Firebird | ranged | passive | every 10 s lifts a bug off the ground | 🐦 `twinbird` (i): lifts two bugs<br>🕸️ `webwing` (i): drops a web that stops bugs biting | D | 2 |

## 7. Mystics

Casters: storms, time fields, force walls, mind tricks.

- **Rule:** Few bodies, strong spells. This is the pack that spends the active budget, so it is learned late.
- **Unlocked by:** map 7 (new).
- **Base units:** 8. **Actives:** stormcaller storm and timekeeper field (2). Ward monk wall and seeress ward are prep modes.

| Kind | | Name | Role | Ability | Idea | Paths | St | P |
|---|---|---|---|---|---|---|---|---|
| `stormcaller` | 🧙‍♂️ | Stormcaller | support | active | Q: storm on an area (the pack's one big spell) | ⛈️ `thundercaller` (i): bigger storm<br>🧑‍⚖️ `judge` (i): storm marks bugs to take more damage | D | 2 |
| `sunborn` | 🌞 | Sunborn | ranged | - | energy being; splash bolts; all shield, no hp | 🌝 `eclipse` (i): bolts stun briefly<br>🌟 `radiant` (i): aura burns bugs nearby | D | 2 |
| `mesmer` | 🌚 | Mesmer | support | passive | every 20 s turns the biggest bug nearby to fight for you for 8 s | 😵‍💫 `confuser` (i): bugs in an area attack each other<br>🌪️ `whirlmind` (i): stuns a clump instead | D | 2 |
| `ward_monk` | 🧘 | Ward Monk | support | mode | in prep raises a force wall; aura cuts damage allies take | 🧘‍♀️ `twin_ward` (i): two walls<br>🧘‍♂️ `hush_monk` (i): no wall; bigger damage-cut aura<br>🙏 `haste_monk` (i): aura speeds allied attacks | D | 2 |
| `seeress` | 🧙‍♀️ | Seeress | trap | mode | in prep sets a stasis ward that freezes the first pack to touch it | 🪬 `farseer` (i): two wards<br>🏮 `lantern_seeress` (i): no wards; strong beam vs small bugs | D | 2 |
| `glaivist` | 🧝‍♂️ | Glaivist | ranged | passive | glaive bounces to a second bug | 🪄 `drainer` (i): shots slow<br>🙇 `devotee` (i): gives its shield to a hurt ally | D | 2 |
| `timekeeper` | 👵 | Timekeeper | support | active | Q: time field slows all bugs in an area for 6 s | ⏱️ `hastekeeper` (i): field speeds allies instead<br>⌛ `stillkeeper` (i): smaller field that stops bugs fully | i | 3 |
| `lightweaver` | 🧚‍♂️ | Lightweaver | heal | passive | restores shields to allies around it | 💖 `mender` (i): heals in a pulse every 6 s<br>🧶 `bondweaver` (i): shares damage with one ally | i | 3 |

## 8. Constructs

Ancient walkers: blink striders, temple walkers, stilt beams, bomb slugs, novas.

- **Rule:** Shields: a second pool that recharges out of combat. A broken shield means pull it back for a moment.
- **Unlocked by:** map 8 (new).
- **Base units:** 8. **Actives:** none.

| Kind | | Name | Role | Ability | Idea | Paths | St | P |
|---|---|---|---|---|---|---|---|---|
| `strider` | 👾 | Strider | ranged | passive | shielded walker; blinks back when its shield breaks | 👽 `blinker` (i): more blinks, faster shots<br>🦾 `phase_strider` (i): blink restores shield | D | 2 |
| `temple_walker` | 🏛️ | Temple Walker | ranged | passive | barrier absorbs the first 200 damage each wave; bonus vs big bugs | 🪡 `piercer` (i): shots pierce<br>🎆 `scatterer` (i): shots splash | D | 2 |
| `stilt` | 🦿 | Stiltwalker | beam | - | tall walker; beam sweeps a line of bugs | 🕯️ `pyre_stilt` (i): beam leaves fire<br>🎯 `longshot` (i): one huge charged shot instead of a sweep | D | 2 |
| `slug` | 🐌 | Bomb Slug | lob | - | slow crawler; rolls a bomb that blows up a clump | 💥 `bombslug` (i): super bomb every 3rd shot<br>🐚 `twin_slug` (i): two smaller bombs | D | 2 |
| `orb` | 🔮 | Nova Orb | support | passive | every 15 s releases a nova on the densest clump | 🌕 `sunorb` (i): bigger nova<br>🎱 `quick_orb` (i): smaller nova every 8 s | D | 2 |
| `mimic` | 🪞 | Mimic | support | passive | copies the attack of the strongest ally beside it | 😼 `copycat` (i): copies at full strength<br>🪆 `nesting_doll` (i): splits into two mimics when it dies | i | 3 |
| `mote` | 🧿 | Mote | ranged | passive | floating drone; zaps bugs; recharges shields of constructs | 🔋 `recharger` (i): only recharges shields, much faster<br>🌩️ `zapper` (i): only fights, faster zaps | i | 3 |
| `shard` | 🔷 | Shard | beam | passive | crystal minion; beam sometimes sparks a tiny storm | 🔶 `ember_shard` (i): beam burns<br>🔹 `resonant_shard` (i): stronger next to other shards | i | 3 |

## 9. Swarm

Brood allies: nests, eggs, puffers, nurse bees, spore caps.

- **Rule:** Bodies that make bodies. Hatchlings are weak and short-lived but soak bites and swarm a pack.
- **Unlocked by:** map 9 (new).
- **Base units:** 10. **Actives:** none. Nests and eggs are placed in prep.

| Kind | | Name | Role | Ability | Idea | Paths | St | P |
|---|---|---|---|---|---|---|---|---|
| `nurse` | 🐝 | Nurse Bee | heal | passive | every 8 s a big heal on the most hurt ally | 🌼 `bloom_nurse` (i): heals all allies a little<br>🌸 `swift_nurse` (i): heal every 4 s | D | 2 |
| `nest` | 🪺 | Brood Nest | summon | mode | rooted in prep; hatches 2 short-lived biters every 15 s | 🪹 `winged_nest` (i): hatchlings fly<br>🪵 `burrow_nest` (i): hatchlings pop up at the front<br>🌰 `creeper_nest` (i): hatchlings explode | D | 2 |
| `puffer` | 🐡 | Puffer | melee | passive | rolls into bugs and bursts (splash, dies) | 🐠 `splitter` (i): splits into 2 small puffers<br>🐟 `launcher` (i): launches itself from 6 tiles | D | 2 |
| `ant` | 🐜 | Brood Ant | melee | - | fast biter that lives for one wave | 👑 `ant_queen` (i): grows stronger with each kill<br>🌶️ `fire_ant` (i): bites burn | D | 2 |
| `sporecap` | 🍄 | Sporecap | support | passive | every 10 s roots the densest clump of bugs in place | 🍄‍🟫 `rootcap` (i): rooted bugs also take damage<br>🧫 `petri` (i): roots more often, smaller area | D | 2 |
| `grub` | 🐛 | Plague Grub | support | passive | a dark cloud where allies inside take half damage | 🪱 `rotgrub` (i): cloud poisons bugs instead<br>🌫️ `cloudgrub` (i): bigger cloud | i | 3 |
| `mosquito` | 🦟 | Bloodsucker | ranged | passive | flyer; drains a bug and heals itself | 🪰 `blinder` (i): a cloud that stops spitters<br>🦠 `bomb_tick` (i): parasite bursts on its host | i | 3 |
| `egg` | 🥚 | Brood Egg | summon | mode | placed in prep; hatches into a random beast at wave start | 🥫 `tin_egg` (i): hatches an armored beast<br>🐣 `hatchling_egg` (i): hatches three small biters | i | 3 |
| `moth` | 🦋 | Brood Moth | summon | - | flyer; drops hatchlings on bugs from range | 🌺 `endless_moth` (i): drops twice as often<br>🪶 `iron_moth` (i): tougher hatchlings | i | 3 |
| `lasher` | 🐙 | Lasher | support | passive | every 8 s pulls a bug to the front line and holds it | 🦑 `long_lasher` (i): pulls from twice as far<br>🦀 `grip_lasher` (i): holds two bugs | i | 3 |

## 10. Void

Shadows and energy: hidden blades, beam lenses, rifts, eyes, wisps.

- **Rule:** Hidden: bugs ignore a void unit until it strikes. Rifts and eyes change where and how bugs walk.
- **Unlocked by:** map 10 (new).
- **Base units:** 8. **Actives:** none. The rift is placed in prep.

| Kind | | Name | Role | Ability | Idea | Paths | St | P |
|---|---|---|---|---|---|---|---|---|
| `shade` | 👤 | Shade | melee | passive | always hidden; huge slow blade | 👥 `vengeblade` (i): blinks to the next bug after a kill<br>🩸 `bloodshade` (i): heals on kill | D | 2 |
| `dark_lens` | 💠 | Dark Lens | beam | - | flyer; beam grows stronger the longer it holds one bug | ✴️ `bright_lens` (i): beam splashes<br>❇️ `bounce_lens` (i): beam bounces to 3 bugs | D | 2 |
| `duskblade` | 👻 | Duskblade | melee | passive | shadow-charges the first bug; a dark coil pulls bugs in | 🪢 `coilblade` (i): bigger pull<br>😶 `flicker` (i): charges again on every kill | D | 2 |
| `seeing_eye` | 👁️ | Seeing Eye | support | passive | floating eye; bugs it sees take 15% more damage | 👀 `far_eye` (i): sees twice as far<br>🕶️ `cruel_eye` (i): 25% more damage, smaller sight | i | 3 |
| `rift` | 🕳️ | Rift | trap | mode | opened in prep on the lane; bugs that step in reappear further back | 🚪 `warp_door` (i): spits out a small ally every 20 s<br>🌑 `great_rift` (i): wider rift | i | 3 |
| `veil` | 😶‍🌫️ | Veil | support | passive | allies around it are hidden from spitters | 🧊 `stasis_veil` (i): every 20 s freezes a pack<br>🎐 `recall_veil` (i): pulls dying allies back to it once | i | 3 |
| `wisp` | 🌀 | Wisp | beam | passive | drains bugs: they slow and it heals | ☀️ `solar_wisp` (i): beam burns instead<br>✨ `spark_wisp` (i): leaves an egg that hatches another wisp | i | 3 |
| `revenant` | 💀 | Revenant | support | passive | once per wave raises a fallen ally as a ghost for 10 s | ☠️ `gravecaller` (i): raises two<br>🪦 `undertaker` (i): ghost lasts 20 s | i | 3 |

## Champions

Rolled with chips, one per room (hero 500, great 1000). Each has at most one active. A champion is themed to a pack and is offered once that pack is unlocked; warden and sage are there from the start, dragon and titan are the first great champions.

| Kind | | Name | Tier | Theme | Ability | Paths | St | P |
|---|---|---|---|---|---|---|---|---|
| `warden` | 🗿 | Warden | hero 500 | militia | Q: rampart wall; cleaving tank | 🏯 `shieldwarden`: shield aura on allies around it<br>⛰️ `stoneborn`: statue: huge armor, eye beams, cannot move | I | 1 |
| `sage` | 🧙 | Sage | hero 500 | mystics | Q: stunning nova | 🌈 `elementalist`: cycles rock, fire, frost and lightning spells<br>😇 `soul_drinker`: grows stronger from fallen allies | I | 1 |
| `dragon` | 🐉 | Dragon | great 1000 | beasts | Q: meteor; flying breath | 🐲 `ember_wyrm`: breath leaves burning ground<br>🐋 `sky_whale`: huge sky beast that drops bats | I | 1 |
| `titan` | 🦍 | Titan | great 1000 | beasts | quake by itself; huge cleave | 🦧 `rampager`: charges through a line of bugs<br>🐒 `sky_leaper`: leaps and stuns where it lands | I | 1 |
| `marshal` | 🧔‍♂️ | Marshal | hero 500 | militia | Q: grenade; tough rifleman | 🔭 `long_marshal`: piercing rifle round<br>📣 `rebel_marshal`: calls in an air strike | D | 1 |
| `general` | 👨‍🦳 | General | hero 500 | militia | Q: artillery call on an area | 🫅 `emperor`: calls in a drop of conscripts<br>🎖️ `siege_general`: machines near it hit harder | i | 3 |
| `night_agent` | 🕵️‍♀️ | Night Agent | hero 500 | outlaws | Q: snipe the biggest bug; always hidden | 🗡️ `blade_agent`: dashes through bugs with a blade<br>💼 `case_agent`: sets mines in prep | D | 2 |
| `ringleader` | 🦹‍♂️ | Ringleader | great 1000 | outlaws | Q: shredder grenade; minigun | 🕹️ `mech_boss`: rides a giant walker<br>🔫 `lead_gunner`: hail of lead in a cone | D | 2 |
| `psi_empress` | 👸 | Psi Empress | hero 500 | swarm | Q: psi blast cone | 💫 `starborn`: great tier: wing beam and a nova<br>💜 `grip_empress`: crushing grip on one bug | i | 3 |
| `suit_pilot` | 👨‍🚀 | Suit Pilot | hero 500 | constructs | Q: solar cannon; picks a combat suit | 👩‍🚀 `stasis_suit`: freezes an area<br>🔧 `siege_suit`: purification blast | i | 3 |
| `crystal_giant` | 💎 | Crystal Giant | great 1000 | constructs | Q: summon charged shards | 🪩 `form_giant`: psionic gale<br>❄️ `essence_giant`: weakening wave | i | 3 |
| `tinkerer` | 👨‍🔬 | Tinkerer | hero 500 | builders | Q: emergency heal; heals fast, no attack | 🫠 `pal`: brings a big friendly blob that fights<br>🔌 `overload`: overcharges a turret | i | 3 |
| `foreman` | 👨‍🏭 | Foreman | hero 500 | builders | in prep places a strong permanent flame turret | 🏭 `decimator`: turret is a heavy laser<br>⚒️ `wardsmith`: builds a shield pylon | D | 1 |
| `hive_queen` | 🧚‍♀️ | Hive Queen | hero 500 | swarm | Q: spawn a brood; regen aura | 🪻 `frenzy_queen`: mass frenzy on the brood<br>🪷 `eternal_mother`: acid vomit slows; spawns creepers | D | 2 |
| `plague_admiral` | 🧛‍♂️ | Plague Admiral | hero 500 | swarm | Q: spawn four short-lived husks | 👹 `beast_form`: huge beast with rockets<br>⚓ `plague_ship`: flying ship that drops husks | i | 3 |
| `pack_alpha` | 🦁 | Pack Alpha | hero 500 | beasts | Q: leap; devours bugs to grow | 🐯 `glutton`: grows a level every 50 kills<br>🐂 `smasher`: ground smash stun | D | 1 |
| `gobbler` | 🦃 | Gobbler | hero 500 | beasts | Q: terrifying gobble scatters bugs | 🐓 `gobbler_king`: great tier; spits spines<br>🐔 `flock`: spawns mini gobblers | i | 3 |
| `chimera` | 👺 | Chimera | hero 500 | void | Q: bio-barrage; claws | 👿 `giant_chimera`: great tier, much bigger<br>🧠 `mind_chimera`: storm caster | i | 3 |
| `seraph` | 🪽 | Seraph | hero 500 | skyfleet | Q: bombing run; flyer | 🔱 `heavy_seraph`: great tier, more guns<br>🌬️ `stormhawk`: giant EMP | i | 3 |
| `dreadnought` | 🛳️ | Dreadnought | great 1000 | skyfleet | Q: huge cannon shot; flagship | 🚢 `ironclad`: nearly immune to small hits<br>⛵ `privateer`: tractor beam pulls bugs | i | 3 |
| `star_ark` | 🪐 | Star Ark | great 1000 | void | Q: time field; hides allies under it | 🌌 `black_ark`: black hole<br>🌘 `moon_ark`: warps in a beam flyer | i | 3 |
| `iron_colossus` | 🏗️ | Iron Colossus | great 1000 | machines | Q: barrage; giant walker | 🪚 `saw_colossus`: saw blade sweep<br>🚂 `war_engine`: death laser | i | 3 |
| `iron_sergeant` | 🪖 | Iron Sergeant | great 1000 | machines | siege in prep; tank hero | 🧲 `gravity_sergeant`: shells pull bugs together<br>🔩 `mine_sergeant`: mines around the tank | i | 3 |
| `prime_construct` | 🗼 | Prime Construct | great 1000 | constructs | Q: purifying beam; spawns motes | ✂️ `cutter`: cutting beam along a line<br>🎛️ `mote_lord`: more motes | i | 3 |
| `dread_lord` | 😈 | Dread Lord | great 1000 | mystics | Q: destruction wave; drains souls | ⚔️ `first_blade`: blink strikes<br>❤️‍🔥 `soulbinder`: grows with each ally lost | i | 3 |
| `sun_king` | 🤴 | Sun King | great 1000 | mystics | Q: lightning dash; twin blades | 🌅 `dawn_king`: giant energy form, forked lightning<br>👼 `spirit`: energy beam and vortex | i | 3 |
| `voidwalker` | 🫥 | Voidwalker | hero 500 | void | Q: blink strike; always hidden | 🏺 `relic_walker`: great tier, shadow cleave<br>🌒 `moon_mother`: shadow clones | D | 2 |
| `sky_ace` | 👨‍✈️ | Sky Ace | great 1000 | skyfleet | Q: lifts bugs off the ground; flyer | 👩‍✈️ `phase_ace`: phasing: dodges hits<br>🪃 `boomerang_ace`: faster cannons | i | 3 |

## Open questions

- Insect emoji (🐝 🐜 🐛 🦟) for swarm allies may read as enemy bugs. Tint them team blue or pick other emoji before building that pack.
- Outlaw bounty, beast regen, construct shields, void hiding and flyers leaving their room are new sim rules; each needs to be built once for its whole pack.
- Builder turrets: the proposal above (place in prep, last the round) changes balance; the user judges feel.
