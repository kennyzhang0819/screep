# Squad defense

Screep's own take on gacha squad defense, scaled to feel like the Zealot Defense arcade map: bugs march through six rooms on a loop toward your hive, and every room is defended by troops you roll at random. It is played as a roguelike run: every round lets you place an artifact that lasts the run, every round starts with a fresh army, and each run unlocks more units for the next. Names, units and rules are Screep's own; the numbers follow the teardown in `docs/zealot-defense/numbers.md`. Controls follow `docs/sc2-controls.md`.

## A run

- **Squad run** on the title page starts a run. The other mode, Play, is a match between two commanders ([missions/design.md](missions/design.md)).
- **The map** is the same shape in every run (`GRID`, `Squad.grid_plan`), 3 by 3:

  | | | |
  |---|---|---|
  | nest | side room | passage |
  | side room | **base** | side room |
  | passage | side room | passage |

  Bugs walk from the nest clockwise round the edge, then from the left into the base in the middle. Allies land in the four side rooms and the base (`homes()`), on a lit landing pad (`landing` in `tools/pixel/rich/structures.py`) with nothing standing in the 5 by 5 cells round the middle of a layout; the three passages are only on the way, for now, though flyers, tunnels, leaps and turrets may use them. Each run draws the side rooms' layouts at random, no two alike, and keeps them for all its rounds; the base and the passages are plain (`PLAIN_ROOM`).
- **Artifacts are shelved for now** (`RELICS` in `sim/squad_defs.gd` is false): a cleared round opens the next one at once, there are no stands by the crystal, and every round pays the Mint's 1,000 (`RELIC_PAY`) by itself. The rules below are kept and tested, and come back when it is true.
- **Artifacts** stand on 3 by 3 slots (`VAULT`) right of the crystal, in the base's room; nobody walks over them. Every run starts with the Mint in their middle (`FIRST_ARTIFACT`), which pays 1,000 chips a round. After every cleared round the player picks one of three artifacts the run does not have yet and sets it on a free slot (click the card then the slot, or drag it there); that opens the next round. Artifacts last the whole run and their effects add up. They are data: `data/squad/artifacts.json`, one entry each with a name, a line of text and effect keys (`chips`, `carry`, `roll`, `dmg`, `hp`, `rate`, `units`, `regen`, `hero`, `cooldown`, `turret`, `cannon`, `repair`, `slow`) that the sim reads through `perk()`. Which slot an artifact stands on changes nothing yet. Each needs `art/pixel/artifact_<id>.png`, drawn by `tools/pixel/artifacts.py`.
- **The way:** `rooms[0]` is the base's own room, `rooms[-1]` the first the bugs reach. A room knows where the bugs come in (`mouth`) and which way they face there (`into`). A run opens with the whole map in view, right of the shop (`see_all`), and zooming out always goes that far.
- **Rounds:** 6 (`ROUNDS`).
  - **Build phase:** roll, buy and move units into place for as long as you like; Ready (R) starts the round.
  - **Battle:** units take orders just as in the build phase, and Ready changes nobody's orders. An idle unit fights what comes near, chases a little way past its range (`LEASH`) and walks back; one on Hold never leaves its spot. Idle units step sideways for an ally walking past.
  - **Wave:** every wave is the same size (`WAVE_SIZE`, 40 bugs) in every round and with any number of rooms. Later rounds send more of them (`WAVES`: 5, 7, 9, 11, 13, 15). A wave comes every `WAVE_EVERY` (10 s), cleared or not, so waves overlap when the squad is slow. The round ends once every bug is dead. These numbers are placeholders: balancing waits until the game settles.
  - **Nest:** it sits in the middle of its yard. A wave bursts out of it as one pack in half a second (`SPAWN_GAP`): each bug on the free spot nearest the nest (`_spawn`, `Horde.spots`), so the pack is a tight, ragged disc that then marches off together. With ground still taken by the last wave the pack grows wider, and what finds no room in the yard waits its turn (`SPAWN_WAIT`). Nobody comes up in rock or in another body. The nest's room is as big as any other, about 165 bugs at once.
  - **Bug health** never grows.
  - **Charge:** from round 5, bugs run faster and lunge at the first unit they meet.
- **Every round starts over** (`ROUND_RESETS` is true): when a round is cleared, every unit, turret and squad-wide effect is wiped. Half of the unspent chips stay (`CARRY`). Rooms, the hive's damage and unlocks stay. Set it false to keep them all, with units healed by half.
  - The view first shows it: the army and turrets still standing all blow up at the same moment (`_start_ruin`), then the artifact cards come up. The camera stays where the player left it, and goes to the artifact room only once a card is picked up.
- **Units and turrets:** a unit can never leave its room; flyers (the dragon) can. Turrets come only from builders (chemist: glue, welder: flame, mechanic: lightning, astronaut: laser, bombardier: mortar). A builder's Q sets one down on the very cell clicked, on any floor of any room or hall (not at the hive's door or in the nest's yard); a taken cell gives way to the nearest free one within `TURRET_SNAP`. In the build phase it can be set down again elsewhere as often as you like; in a wave the cooldown is 20 s (mortar 22 s). A turret set in the build phase waits; once the wave is on it stands for 15 s, with a bar under it counting down, and the builder rebuilds it on the same spot by itself whenever its cooldown is up and its turret is gone. It hits harder from a higher-rank builder. A builder's "fort" path (brewer, forgemaster, technician, lightsmith, cadet) builds once a round instead, and that turret stands until the round ends.
- **Losing:** the hive has 2,500 hit points, shown on a bar over it. Bugs that reach it stop and bite it like any body. At 0 the run is lost; holding all 6 rounds wins.
- **The base is a crystal** (`hive` in the code) that fires at the bug with the least way left to it, anywhere on the map: 1.5 shots a second for 10 each with a 0.8-tile splash (`HIVE_GUN`). It helps everywhere and holds nothing. Shooters within 6 tiles of it reach 7 tiles farther (`AMPLIFY`, `amplified`), far enough to hit the way round it in the next rooms; the ring on the floor shows how close that is. Troops walk round it (`crystal`); in its room they land, move and build like anywhere.
- **Sizes:** all nine places, the nest's and the base's too, are 15 by 11 cells (`ROOM_SIZE`), halls 5 long and 5 wide (`HALL`). Tests and `tools/pack_demo.gd` lay rooms in a straight line instead (`tests/chain.gd`); `Squad.lay_out` takes any plan. Ghouls fly over walls but from room to room like everyone else (`_next_stop`).

## Room layouts

One JSON file per layout in `data/squad/rooms/`, read once in file-name order (`D.ROOMS`, `D.ROOM_IDS`): a `name` and `rows` of 11 lines, 15 characters each.

- Only floor (`.`) and rock (`#`). The outline is always a plain rectangle: rock is straight walls and blocks, never a stepped corner.
- The middle 5 cells of all four sides stay open, since a room's doors depend on its place in the loop.
- The halls' 5 cells take up nearly half of a side wall, so a wall across the room cannot reach it: hang it from the top or bottom instead.
- The 5 by 5 cells in the middle are floor.
- Every way is at least 3 cells wide, so a Hulk fits, and at least 40 floor cells lie within 5 of the middle, where troops land.
- `tests/squad_check.gd` checks all of this. See a run's map with `tools/squad_shot.gd -- out.png map`, one layout with `-- out.png <id>`.

| File | Name | What stands in it |
|---|---|---|
| aisles | Side Aisles | two walls across, open round both ends |
| blocks | Four Blocks | four wide ones |
| bulwark | Bulwark | a block at the left, a gap at the right |
| galleries | Gun Galleries | two brackets, open to the middle, for shooters to stand in |
| gate_left | West Gate | a wall with a 3-wide gap at the left |
| gate_right | East Gate | the same at the right |
| gates | Double Gate | both |
| hall | Open Hall | nothing in the way |
| lock_bottom | South Lock | only the bottom one |
| lock_top | North Lock | only the top one |
| locks | North and South Locks | two thin walls carry the hall into the room at the top and the bottom |
| pillars | Pillar Hall | four small pillars |
| screens | Four Screens | two bent screens in opposite corners of the middle |
| stairs | Switchback | a wall down from the top at the left, one up from the bottom at the right |
| zagzig | Zag-Zig | open at the top, then at the bottom |
| zigzag | Zig-Zag | two walls, open at the bottom, then at the top |

### Floor features

No room of a run has any now; the engine still knows them, and the test layouts in `tests/fixtures/rooms/` (never in `D.ROOM_IDS`, read with `D.load_room`) use them. Their numbers and tooltip text are in `FEATURES` in `sim/squad_defs.gd`; the board draws them flat, and hovering a feature cell shows its tooltip.

| Feature | Char | What it does |
|---|---|---|
| Plinth | `P` | A builder's turret set on it hits 50% harder and stands for the whole round instead of 15 s (the builder does not rebuild while it stands). |
| Shrine | `S` | Units of that room within 2.5 tiles heal 4% of their health a second. |
| High ground | `^` | Ranged and lobbing units standing on it reach 1.5 tiles farther. |
| Sandbags | `=` | Bugs cannot walk on them or through them (their flow field treats them as walls); units can walk and stand on them. Nothing blocks shots anywhere. |
| Tar | `~` | Bugs wading through it are 40% slower. |

A new feature needs a character and numbers in `FEATURES`, its name appended to `FEATURE_IDS`, its rule in `sim/squad.gd` (look for `feature_at`), its drawing in `_draw_features` in `view/squad_view.gd` and a colour in `FEATURE_COL`, and a check in `check_features`.

## Gacha and the economy

- **Chips are the only money, and every purchase is for every room.** A round pays `CHIPS_PER_ROUND` and what the artifacts pay. With the Mint that is 1,500 in round 1 and 500 more every round, 4,000 in round 6. Half of what is not spent is kept for the next round (`CARRY`; the Vault keeps all of it).
  - **Roll (1,000, `ROLL_COST`):** a random bundle in every room. Each room rolls its own, so they get different troops. Nothing is shown before it lands.
  - **Hero (500):** a random unlocked tier-0 hero in every room, each room rolling its own.
  - **Great hero (1,000):** the same with tier-1 heroes.
  - **Unit menu:** one of a chosen basic unit in every room, for one price. It is the dear way to get exactly what you need: a unit costs `MARKUP` (2.5) times what it is worth (its `shop` in the pack file), so a roll goes further.
    - A run draws `MENU` (10) random unlocked kinds as it starts, and they stay for every round.
    - Never on it: heroes, and anything that crosses rooms or helps others across (`D.crosses`): flyers, transports, hoppers and Glaive Ferns, the long-legged Sun Reed, Brood Nests and Heartwoods. Those only come from rolls.
    - **Reroll** draws a new menu for `REROLL` (100) chips, and each one in a run costs 100 more than the last. With 10 or fewer kinds to draw from there is nothing to reroll.
  - **Paths:** turn one unit into one of its kind's variants (below).
- **Bundles:** a roll draws from `sim.bundles()`: every pack bundle (`bundles` in the pack files, from its `from` round) whose units are all unlocked, plus, for each unlocked kind that none of those holds, a bundle of that kind alone (worth `SOLO_BUNDLE` = 900 chips by its `shop` worth, 1–8 units, weight 6). So a fresh unlock drops at once even before a pack bundle uses it, and a mixed bundle waits until all its kinds are unlocked. Squad-wide effects in a bundle (might, vigor, haste, renew) still lift every room.

## Unlocks

- A new player has the starter roster: guard, archer, flamer, medic and the warden hero (`STARTER` in `sim/squad_defs.gd`). Rolls, the hero gachas and the unit menu only give unlocked base kinds; a unit's paths are open once its base is unlocked.
- **After every run**, won or lost, the end screen offers 3 locked base kinds (`UNLOCK_OFFER`, drawn with the run's seed) as cards; clicking one unlocks it. A run earns 1 pick plus 1 for every 2 rounds held (`UNLOCK_EVERY`), and each pick draws a fresh offer.
- Unlocks are kept in `user://progress.cfg`, section `unlocks`, key `kinds` (`Progress.unlocks()` and `Progress.unlock()` in `view/progress.gd`).
- **Dev switch:** `UNLOCK_ALL` in `view/app.gd` is true for now, so every run has every unit and the end screen offers nothing. Set it false to play with unlocks.

## Packs

Units come in packs, one JSON file each under `data/squad/packs/` (like Super Auto Pets packs). `sim/squad_defs.gd` reads every file once, in file-name order, into `UNITS` (bases, variants and heroes), `CHAMPIONS`, `BUNDLES` and `SHOP`. No code names a pack; runs gate units one kind at a time through unlocks.

| Pack | Rule | Units | Heroes |
|---|---|---|---|
| Humans (`humans.json`) | placement: melee in front, ranged behind; builders set turrets before the wave; vehicles set a mode in prep and leave it, armored, repairing themselves | guard, archer, flamer, medic, sapper; chemist, welder, mechanic, astronaut, bombardier; howitzer, walker, buggy, rover | warden, sage, tinkerer, night agent, iron sergeant (500); war engine (1,000) |
| Beasts (`beasts.json`) | beasts look after themselves: most regenerate, some hurt what bites them, pull enemies or burst when they fall. Bugs and swarm creatures belong here too (designed, not built yet) | wolf, bear, rhino, mammoth, toad, quillback, snapper, croc (burrower), bat | pack alpha, sky eagle, gobbler, old mole (500); dragon, titan (1,000) |

The horde is described in [enemies.md](enemies.md): the kinds are `BUGS`, what each round sends is `HORDE`, both in `sim/squad_defs.gd`; their tricks are in `sim/horde.gd`.

What each unit must stay good at is in `docs/units/roles.md`. The plan for each pack, the ideas still to build and the mechanics beasts want are in `docs/units/packs.md`.

A pack file holds:

- `name`, `blurb`, and `icon` (the unit whose emoji stands for the pack on map cards).
- `units`: kind -> stats. `name`, `desc` (a sentence or two for tooltips, its numbers as `{path}`, see Words), `emoji` (a key of `art/fluent/index.json`), `color` (hex), optional `faces: "left"` for emoji drawn facing left (the vehicles); `hp`, `dmg`, `rate`, `range`, `speed`, `r`, `role` (melee, ranged, lob, cone, heal), `weight` (light or heavy); optional `bonus` (extra damage by weight), `splash`, `cleave`, `line`, `multi`, `bounce`, `brood`, `air`, `stun`, `hatch` (only hatched by others, never unlocked or sold); `shop` (chips, if the shop sells it); `tier` (0 or 1, makes it a hero); `ability`, `mode`, `passive` (below); `paths`.
- `variants`: kind -> the fields that differ from `from` (the base kind) plus `cost` in chips. Nested dictionaries merge; `null` removes a field (`"ability": null` takes the Q away); an ability with a new `name` replaces the old one.
- `bundles`: name -> `{from: first round, w: weight, units: {kind: n}, effects: [...]}`. A bundle may mix units from other packs.

## Words

Ability names are our own, never the source game's: players see `NAMES` in `view/words.gd` (cloak is Smoke Veil, abduct Tongue Snare, siege Anchor). The ids in the data stay as they are; keep them out of texts.

A text a player reads never holds a typed-in number that the stats already have. `desc` in the packs, `artifacts.json` and `FEATURES`, and the ability, turret and trait texts in `view/words.gd`, name the stat instead, and `Words.fill` puts the number in when the text is shown.

- `{passive.spawn.every}`: the number at that path in the kind's own (merged) stats. In an ability text, paths start at the ability.
- `{mode:dmg}` reads the unit in its mode, `{turret:rate}` the turret its ability builds, `{hatchling:hp}` another kind, `{game:bounce.keep}` a rule number listed in `Words.GAME`.
- `{dmg!}` is damage as the card shows it, times `ALLY_POWER`. Use it for attacks, heal beams, drones, tosses and turrets. Ability, mine, thorn and death damage and burst heals are dealt as written: no mark.
- `{ability.rate%}` shows a share as a percentage, `{rate/}` a rate as the seconds between two.

A path that does not exist keeps its braces, and `check_words` in `tests/squad_check.gd` fails on it. Players read "zombie", never "bug".

## Paths (specialization)

Click a unit, or select units of one kind, and the command card grows a bottom row with that kind's paths: the variant's emoji and its price in chips per unit. Hovering one shows a tooltip with the variant's description (`desc` in its pack file), what changes most (its two biggest stat changes, a new trait or ability) and the price. Clicking one turns every selected unit of that kind into the variant while the chips last (`sim.specialize(id, variant)`). It works in the build phase and during waves. It cannot be undone, a variant has no further paths, and the unit keeps its share of hit points, rank, room and orders. Armies reset, so a path lasts until the round ends.

| Base | Path | Cost | What changes |
|---|---|---|---|
| guard | bulwark | 120 | heavy: 420 HP, armor 5, taunts bugs within 2.5 tiles every 7 s; no charge, less damage |
| guard | berserker | 120 | dashes out at bugs, 30 damage, faster swings, cleave; less HP, no armor |
| archer | marksman | 120 | unseen by bugs; range 9, 40 damage, slow shots; no stim |
| archer | skirmisher | 100 | fast feet, quick short shots, a stronger stim |
| flamer | incinerator | 150 | hotter, longer flame, bigger fire on death |
| flamer | frostcaller | 150 | its flame slows bugs; no fire on death |
| medic | angel | 150 | faster heal beam, bigger and more frequent mend |
| medic | combat medic | 120 | shoots instead of beaming, regenerates, smaller mend |
| sapper | grenadier | 150 | faster shells that slow more |
| sapper | demolisher | 180 | tougher, shells burst, blows up on death |
| chemist | brewer | 150 | fort: one glue turret that lasts the round |
| chemist | herbalist | 120 | no turret; its shots slow |
| welder | forgemaster | 150 | fort: one flame turret that lasts the round |
| welder | strongarm | 120 | no turret; a tough flamer up front (armor 2) |
| mechanic | technician | 150 | fort: one lightning turret that lasts the round |
| mechanic | lineman | 120 | no turret; slow, heavy zaps at range 6 that stun |
| astronaut | lightsmith | 150 | fort: one laser turret that lasts the round |
| astronaut | saucer | 120 | no turret; a steady gun at range 7 |
| bombardier | cadet | 150 | fort: one mortar that lasts the round |
| bombardier | spotter | 150 | no turret; allies within 3.5 tiles deal 25% more |
| howitzer | bastion | 250 | sieged: range 13, bigger splash, 70 damage; more HP |
| howitzer | breaker | 220 | a stronger gun on the move; sieged: shorter range, faster shells that stun |
| walker | thunderer | 300 | 900 HP, bigger guns, repairs itself to half; gains a Q: a missile barrage that stuns |
| walker | aegis | 250 | 700 HP, armor 4, fires at three bugs at once |
| buggy | torcher | 150 | heavy: slower, 380 HP, armor 3, a wide fire cone instead of the line |
| buggy | outrider | 150 | even faster, a single gun, leaves mines |
| rover | lancer | 200 | range 8.5, heavy slow shots, extra against heavy |
| rover | command car | 220 | allies within 3.5 tiles attack 20% faster |
| wolf | hound | 40 | bigger; allies within 3 tiles attack 15% faster |
| wolf | fox | 30 | leaps at bugs, even faster bites and feet |
| bear | polar bear | 150 | 620 HP, armor 2, heavier cleaving swipes |
| bear | rot panda | 150 | regen 12; a poison fire where it falls |
| rhino | razorback | 150 | faster; thorns 10 |
| rhino | herd buffalo | 180 | 650 HP, armor 5, taunts bugs within 2.5 tiles every 8 s; less damage |
| mammoth | war elephant | 300 | 1,300 HP, armor 4, taunts; stomp stuns 2.5 s |
| mammoth | tyrant bison | 250 | 60 damage, wider cleave, stomps every 11 s |
| toad | bile hippo | 180 | 420 HP, armor 1, 50-damage globs with a bigger splash |
| toad | iron lobster | 150 | armor 3, faster, smaller lobs |
| quillback | spinehunter | 130 | 220 HP, heavier spines with a small splash |
| quillback | wildquill | 110 | faster fire and feet; less HP |
| snapper | stinkback | 130 | its spit slows |
| snapper | igniter | 150 | a fire cone instead of spit |
| croc | spearjaw | 220 | burrowed: range 8, one 90-damage spike, extra against heavy |
| croc | sand ripper (`sand_serpent`) | 220 | burrowed: a shorter, wider line that slows |
| bat | night owl | 150 | range 5.5, heavier shots that daze 0.3 s |
| bat | crow | 120 | faster wings and strikes |

## Abilities: active, mode, passive

The rule is about the battle, not the build phase. The build phase can be deep: rolling, buying paths, posting units, sieging, placing turrets can take twenty steps and that is fine. During a wave a room should need only a few presses. There is no fixed number; when adding a unit, ask what it needs pressed mid-wave. So a unit has at most one active ability (Q), many have none, and the rest of the power goes into things set before the wave or that need no input:

- **Active (Q):** aimed or instant, on a cooldown, or paid with energy by spellcasters (`energy` in the ability; see [units/roles.md](units/roles.md)). The command card shows it; Q casts it.
- **Prep active:** used in the build phase and then kept up by the unit (`"rebuild": true`): builders place turrets by hand before the wave and rebuild them on the same spot during it.
- **Mode (E):** set in the build phase and left alone, like a siege tank (the burrower's `burrow` works the same way). A howitzer sieged cannot move, reaches 11 tiles, splashes, and cannot hit bugs within 2 tiles. Switching is instant in the build phase and takes 3 s mid-wave (rooted, not firing, a ring fills). `sim.set_mode(id, on)`; the bot switches on every unit's mode once it reaches its post.
- **Passive:** needs no input. What each unit is for, light and heavy, and the traits `charge`, `hidden`, `barrier`, `mobile` (fires at what is in reach while it walks), `spawn` and `mine` are in [units/roles.md](units/roles.md). The rest of `passive` in the stats: `armor` (flat cut from every bite), `regen` (HP a second, up to `regen_cap` of max), `thorns` (damage back to the biter), `taunt` ({radius, time, every}), `aura` ({radius, dmg, rate} for allies in the room), `death` ({kind: napalm or charge, radius, dps or dmg, time}), `chill` ({slow, time} on its hits). An ability with `"auto": true` is used by the unit itself (it shows on the card with no key).

Per unit:

| Unit | Kind | Why |
|---|---|---|
| guard | passive (armor 2) | The wall: it never leaves its post. |
| archer | auto (stim) | They come many at a time, so the trade of health for speed is made for you when 3 bugs are near. |
| flamer | passive (fire on death) | napalm (Q) asked for aim in the thick of a fight; now it burns where the flamer falls. |
| medic | auto (mend) | a heal is a reaction, not a decision: it goes off when an ally nearby drops below 70%. |
| sapper | passive (slowing shells) | A tough gun that needs no aim. |
| builders | prep active (build) | where a turret goes is a build-phase decision; mid-wave the builder rebuilds it there by itself, so five builders cost nothing to run in battle. The fort paths build once a round, a turret that lasts the round. |
| warden, sage, dragon | active | heroes are the room's headline moves. |
| titan | auto (quake) | stomps when 3 or more bugs are around it. |
| howitzer | mode (siege) | set in prep and never touched, as in the original. |
| walker | passive (two targets) | It just shoots, at two things. |
| buggy, rover | none; passive (locks on) | Both are played by where you park them. |
| iron sergeant | mode (siege) | a hero tank; sieged in prep like the howitzer. |
| war engine | active (barrage) | the vehicles' great hero; also repairs itself and speeds allies' attacks. |
| beasts | passive | charge, regen, armor, taunts, auras and death blasts instead of buttons. |
| sporecaller | active (storm) | its whole worth is one storm, so where it lands is the choice. |
| bulb | active (rampart) | a short wall at the right spot and moment. |
| mammoth | auto (quake) | stomps by itself when 3 or more bugs crowd it. |
| croc (burrower) | mode (burrow) | Harmless until burrowed in prep; then an unseen, rooted spine line, never touched in the wave. |
| pack alpha, sky eagle | passive | beast heroes with no button: a leaping leader and slow air artillery. |

Mid-wave, most bundles ask for no button at all; only the plants have two active kinds that can share one. A room gets two rolls a round plus heroes, and keeps them, so it usually holds 2 to 4 active kinds.

## Adding a unit

1. Add it to a pack file in `data/squad/packs/` (or a new `<pack>.json`), with `name`, `emoji`, `color` and its stats. Check the emoji is a key in `art/fluent/index.json` (copy it from there; some need `U+FE0F`). For a variant, add it under `variants` with `from` and `cost`, and list it in the base's `paths`. A path is the same unit with new gear: different armour, weapon, colours or a small change (knight to dark knight, paladin or spiked knight), never a different creature or a total redesign. Name it and draw it that way, and give it its base's emoji.
2. Put it in a bundle (and give it a `shop` worth in chips, which also puts it up for the unit menu unless it crosses rooms). Until a bundle holds it, an unlocked kind still rolls as a bundle of its own.
3. A new ability name, passive key or role needs code in `sim/squad.gd` (`_use`, `_passives`, `_hurt_squad`, `_attack`) and a label in `NAMES` in `view/words.gd`.
4. Run `tests/squad_check.gd`: `check_packs` checks every emoji is in the set and every path points at a real variant. Add a check for any new rule. See it with `tools/squad_shot.gd -- out.png hive 20 <kind>`.
5. Mark it in the unit tracker under `docs/units/`.

## Controls (StarCraft II style)

- **Selection:**
  - Left-drag box-selects every unit the box touches, not only those whose centre is inside.
  - A click selects one unit or structure. Ctrl+click or a double-click selects every one of that kind on screen.
  - What the pointer is on has a grey ring (`_aimed`, `_draw_rings`), the same thing a click would take. A body has one ring only: on something already selected, that ring lights up instead.
  - Structures (turrets, walls, the crystal, artifacts) are selected in every way units are: Shift, a box, groups, tiles. A box that holds any unit leaves structures out, as in StarCraft II. Their ids are in `sites`, apart from `selected`, so orders only ever see units.
  - Shift adds to or toggles the selection.
- **Orders:**
  - Right-click moves, or attacks the bug under the cursor. Right-click on a transport boards it; a transport right-clicking a ground unit picks it up.
  - Right-click moves, attacks the bug under the pointer, or follows the troop under it; Shift queues. Hold (H) has a button, lit while the lead unit holds; A then a click attack-moves (F in the WASD scheme), on the key only; on a zombie, or on a unit or turret of yours, it attacks that until it is dead (`_attack_own` in `sim/squad.gd`: the plain weapon, and only the target is hurt).
  - Abilities that take one body (`Squad.SINGLE`: lift, abduct, sun cannon, take over, copy) and a transport's Load (L) catch the one nearest the pointer (`_snap`), which has a ring: red on a zombie, green on one of ours, grey when it cannot be taken. The pointer is a crosshair in the same colour (`_show_cursor`), as it is for every order that waits for a click. A click that does nothing leaves the order waiting.
  - The command card (bottom right) shows the lead kind's ability (Q), mode (E), its way across rooms (R: Unload or Tunnel, see Crossing rooms), and its paths; a unit with none of these has no card. The hotkey sits in each button's corner, and hovering a button shows a tooltip saying what it does.
  - Shift with any order queues it. A click on the ground leaves a marker that is gone within half a second; one on a unit or structure blinks its ring instead (`_blink`); there are no path lines.
  - A follower walks at its full speed right up to its leader and stops exactly there: touching it, or over it when only one of them flies (`_follow` in `sim/squad.gd`). Followers of one unit pack in until they touch.
  - A compact group sent outside its own spread keeps its formation; a spread-out group converges and balls up at the target.
- **Pushing:**
  - Units on Hold can't be pushed by allies or by bugs.
  - Moving units push idle allies aside, so a front-line unit can walk to the back through its own army.
  - Foes never shove each other, as in StarCraft II. A standing or fighting unit is a wall to bugs, however many surround it; they flow around it. A walking unit slides off bugs that are biting, and splits the push with bugs that are walking.
  - Bugs pile up around a target instead of shoving through each other.
  - **One healer to a unit:** a healer takes the most hurt ally no other healer is busy with, and a burst heal (mend) skips units someone else heals or has just mended. More healers heal more units, never one unit faster.
  - **Nothing phases** (`_solid`): bugs never enter a unit, a turret or a gap they do not fit, they queue instead of standing in each other (`CROWD` is how tightly they pack), and a walking unit cannot enter a bug, a turret or a unit on Hold. One that gets stuck behind units on Hold or turrets walks round them by the shorter side that is open (`_way_round`, `_outline`); chasing units do not. Three troops side by side close a hall.
  - Separation between the rest is soft, as in StarCraft II: overlaps are eased apart over a few ticks (`SEPARATE`), and no body is ever pushed faster than it walks (`PUSH_SPEED`). Bodies pushed into rock or out of their room slide back along the edge; nothing snaps or teleports.
  - An idle unit nudged less than a tile (`SETTLE`) stays where it ends up; only a unit returning from a chase walks back to its post.
- **Attacks and turning:**
  - Units turn almost at once (about 1,000°/s).
  - Each hit has a short wind-up; moving away during it cancels the hit. Moving after it costs nothing, so stutter-stepping works.
- **Abilities:** Q uses the lead kind's ability. An aimed ability is cast by the one ready unit nearest the click. Shift keeps the cast cursor. E switches the lead kind's mode (siege) for every selected unit of that kind.
- **Paths:** with one kind selected, its paths fill the command card's bottom row; a click buys that path for every selected unit you can afford. Hovering a selected unit's tile shows its description.
- **Title page:** Play opens the commanders, Squad run starts a run, Settings opens the settings, Quit closes the game. The squad fighting below the buttons is only for show (`view/title.gd`).
- **Rooms:** Tab (Shift+Tab back) goes from room to room.
- **HUD:** hit points show over every unit and bug. The shop is at the top left under the round, the selection in the middle of the bottom edge (`centred`). The selected units sit as tiles there, 20 to a page (`SEL_COLS` by `SEL_ROWS`) with numbered tabs for more; clicking a tile selects just that unit. A single selected unit shows a card instead (`view/card.gd`); the command card is separate, at the bottom right. The card has the unit's name, health, damage as it stands (buffs and mode counted, and any bonus against a weight), what its attack hits, rate, range, speed, armor, tags, and a chip for every effect on it (green helps, red hurts) with its strength and the seconds left; hovering a chip says what it does.
- **Looking at a structure:** a click on the crystal, a turret, a piece of wall, a placed artifact or the spawner shows the same card (`_structure_under`; `view/card.gd`). Troops and zombies under the pointer go first. A turret also shows its range, the spawner the kinds of zombie its round sends. Structures take no orders.
- **Looking at a zombie:** a click on its drawn body shows the same card for it, with a red ring under it, in place of any selection of ours (as in StarCraft). It takes no orders. A unit of ours under the pointer wins, and Shift+click with units selected changes nothing. The card goes when the zombie dies, on Escape, or when something else is clicked. `watched` in `view/squad_view.gd` is its id; its name, line and trick are in `BUGS`.
- **What an attack hits:** `D.can_hit` is the rule the targeting asks and `D.hits` the words for it (`Horde.hits_air` and `Horde.hits` for zombies). Blades on the ground cannot aim at flyers, but a cleave, a blast or thorns still hurts one that is near.
- **Groups:** Ctrl+1–9 sets a group, Shift+N adds the selection to it, Alt+N steals the selection into it, N recalls it, and a double tap centres the camera on it.
- **Camera and other keys:**
  - Ctrl or Cmd with a click on a unit, or a double click, selects every unit of its kind in view; on a tile of the selection panel, those of its kind in the selection. Ctrl or Cmd + A selects all of ours (as F2 does).
  - F2 selects everything, Space jumps to the busiest room.
  - The pointer at the screen's edge pans, or WASD in the other control scheme; the arrow keys and a middle-drag pan in both; the wheel, a two-finger scroll or a pinch zooms one pixel-perfect step at a time.
  - P pauses.

## Settings

One page, opened from the title page or the Escape menu, with four tabs. A change acts at once and is kept in `user://settings.cfg`; Defaults puts the open tab back.

- **Video:** display (window, borderless, fullscreen), monitor, resolution, V-Sync, frame limit, FPS counter, brightness. Resolution is the window's size; fullscreen always runs at the monitor's own, so the pixel art stays sharp.
- **Audio:** master, music, effects and interface volume, and mute in the background. The game has no sounds yet: the volumes are the audio buses `Master`, `Music`, `Effects` and `Interface`, so play each sound on the bus it belongs to.
- **Game:** screen shake, health bars (always, or only when hurt), pause in the background.
- **Controls:** the scheme, scroll and zoom speed, invert zoom, mouse lock (off, in fullscreen, always; never while a menu is open), and the scheme's keys.
  - **Screen edge** (default): the pointer at the edge of the screen scrolls the map; A attacks.
  - **WASD:** those keys scroll it, the edge does nothing; F attacks.

A new setting is an entry in `ALL` in `view/settings.gd`; the page draws itself from that list. Read it with `Settings.get_value(key)`, or handle it in `apply` if the engine has to be told.

## Crossing rooms

Ground units stay in the room they dropped in; flyers go anywhere. Ships, diggers and seed hops take others across. The way the lead unit has sits in the command card's fifth slot (key R); the card is five wide only when it has one. With nothing to cross, R is still Ready.

- **Ships: Airlift.** Each pack has a flying transport (`"carry": N` slots): the Ambulance and the bigger, unarmed Hauler, the Gazer, and the Seed Gate. A ship takes only light ground troops of its own pack, never a heavy unit or a hero (`can_board`); each takes 1 slot. With ground units selected, right-click the transport: they walk to it (only from the room it can reach them in) and board when touching. With a transport selected, right-click a ground unit: it flies over and loads it. Passengers leave the board (not drawn, can't be hit, don't act) and show as pips over the transport and as tiles above the selection card. **Unload (R)** drops everyone around it on the floor of the room below, which becomes their room; over a hall it does nothing. A transport that falls drops its passengers where it was, in the nearest room. Orders `board` / `load`, command `sim.unload(id)`.
- **Diggers.** A unit with passive `"deep": true` (the Titan) tunnels: **R, then click** a floor cell of another room; it surfaces there after distance / `TUNNEL_SPEED` seconds (bodies bigger than `TUNNEL_R` dig slower). Underground it is off the board; a dirt mound shows it moving. `sim.tunnel(id, at)`. The Old Mole's Q does it for a whole group.
- **Seed hop** is an ability (`{"name": "hop", "cd": 8, "range": 6}`, Q then click): a blink inside the room or through one hall into the next room, whose unit it then becomes.

What a room's own support does:

- **Bark:** stat `"bark": B` is a shield over HP (Protoss shields): hits take it first, and after `BARK_DELAY` (3 s) without a hit it grows back at `BARK_RATE` (10% of B) a second. A sky-blue bar over the HP bar.
- **Heartwood:** passive `"root": {"name": "root", "feed": F}` roots its room while it lives (roots drawn round it, a leaf over the room). Every plant in that room gets the share F of its bark back a second, even while something is biting it (`sim.fed`); out of a fight the faster `BARK_RATE` takes over.
- **Den:** passive `"den": {"radius": R, "speed": S, "heal": H}` (Brood Nest, Nurse Bee and their paths): beasts on the ground within R tiles walk S faster and heal the share H of their health a second. Dens do not add up, and a flyer helps whoever is under it. A selected den shows its reach as a ring.

The tunables are in `sim/squad_defs.gd` under "Crossing rooms". Units underground wait in `sim.away`; passengers in their transport's `cargo`; `sim.all_units()` lists every one. A unit's `room` is always set when it comes back.

## Code

- **Rules:** `sim/squad.gd` (rules: `start`, `pick`, `add_room` build a run), `sim/squad_defs.gd` (numbers, the pack and layout loaders), `data/squad/packs/*.json` (humans, beasts: units, variants, heroes, bundles), `data/squad/rooms/*.json` (layouts), `sim/squad_bot.gd` (the scripted player: takes the first artifact offered, rolls every coin, buys heroes and guards, 40% of the leftover chips on each kind's first path, builders on plinths, then sieges and readies).
- **View:** `view/squad_view.gd` (view and input).
- **Art:** pixel art, see below. Kinds without a PNG fall back to Fluent Emoji flat (`art/fluent/`, loaded by `view/fluent.gd`): units name their emoji in their pack file; bugs, turrets and the hive are mapped in `view/sprites.gd`.
- **Tests:** `tests/squad_check.gd` checks layouts, artifacts, features, unlocks, the rules, the gacha, packs, paths, modes, passives, a full scripted run (`-- full`), the job of each unit, the controls, artifact and unlock picks through the real view, pixel art sizing, fallback, zoom steps and flyer picking, and the title page and Escape menu through the real main scene.
- **Balance:** `godot --headless --path . -s tools/squad_trace.gd -- [seed] [starter]` prints the bot's run round by round. `tools/squad_balance.gd` prints how many waves an idle, casual (`sim/squad_bot.gd`) or strong (`sim/squad_pro.gd`) scripted player holds in each round.
- **Screenshots:** `godot --path . -s tools/squad_shot.gd -- out.png [title|draft|unlock|layout,layout,...] [bot_seconds] [kind,kind...] [siege]`; its header lists the rest (`shop=`, `menu=`, `settings=`, `mouse=`, `win=`).

## Pixel art

- **Files:** `art/pixel/<kind>.png`, named by the exact kind id (`guard`, `basic` for the zombie, `lightning` for the turret, `hive`, `shrine` for the feature), facing right, transparent background. An optional `<kind>_1.png` is the walk frame, swapped in while the unit walks; art without one hops one art pixel instead. Any kind without a file falls back to its emoji, so art can land a kind at a time. `art/pixel` has a `.gdignore`: the PNGs are read as bytes at runtime (`Sprites.pixel`), so an export must pack the folder explicitly.
- **Size:** one art pixel is 3 board units (`Sprites.TEXEL`, TILE / 16) for every sprite, so all art shares one resolution on screen: a 16 px troop covers one tile, a 24 px hero 1.5, a 32 px giant 2, a 48 px ship 3. The canvas size sets drawn size, not the body radius (`Sprites.dims`, `Sprites.pixel_rect`). Sprites only mirror to face left or right; sprites, rings, bars and effects move by screen pixels, never by art pixels, and bodies are drawn between their last two ticks so they glide at any frame rate; a tilt becomes a lean of up to two art pixels. Melee art carries its own blade, so only the slash crescent is drawn over it (in art pixels).
- **Camera:** the wheel, a two-finger scroll or a pinch glides the zoom between 0.3 and 2 around the pointer. The zoom speed setting (1 to 9, 5 by default, saved in `user://settings.cfg`) scales it, each step half as fast again. A view starts at a zoom where an art pixel is a whole number of screen pixels (`levels_for`). The board's position is rounded to screen pixels, so nothing shimmers while panning, and pixel textures carry nearest filtering themselves (a `CanvasTexture`).
- **Board shapes:** `view/pix.gd` draws everything else in art pixels of the same size, counted from each shape's own place so it glides as it moves: room floors as a faint 16 px checker with specks, rooms with square corners and a hard drop shadow, rock with a darker face over floor, plinths, sandbags, tar, high ground and the shrine circle as pixel tiles, turret and siege plates (a 16 px plate, lighter than the floor), ground shadows, 1 art pixel HP bars in a dark frame, selection rings as flat pixel ellipses at the feet, click markers, and every effect (`view/fx.gd`: rings, bursts, sparks, shards, bolts, beams, cones in three flat bands, claws, smoke as flat discs).
- **Flyers:** a unit (or bug) with `air` hovers 10 art pixels above its ground point, bobbing one art pixel slowly. Its shadow stays on the ground, smaller and darker than a walker's, with its selection ring around it, and a thin solid drop line joins the two, so the gap reads as height at a glance. Flyers and their bars draw after every ground body and bar. Clicks and boxes hit a flyer where it is drawn.
- **HUD:** cards, buttons, slots, bars and tooltips are pixel art as well, drawn by `view/ui.gd` in UI pixels (`Ui.P`, two screen pixels at 1280×720): stepped corners, a one-pixel outline, a light top edge, a dark bottom one and a hard shadow. Text is a bitmap font drawn in `view/font.gd`; only tooltip sentences use the system font, which reads better that small. Unit icons in the HUD (selection tiles, path buttons, shop, unlock picks, artifact cards) use the pixel art at a whole number of screen pixels per art pixel.
- **Check it:** `tools/squad_shot.gd -- out.png hall,cross 40 bat,guard,dragon zoom=2` (`art=DIR` reads PNGs from another folder).
