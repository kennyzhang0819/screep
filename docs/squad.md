# Squad defense

Screep's own take on gacha squad defense, scaled to feel like the Zealot Defense arcade map: bugs march down one lane through a chain of rooms toward your hive, and every room is defended by troops you roll at random. It is played as a roguelike run: you draft the rooms one at a time, your army carries over from round to round, and each run unlocks more units for the next. Names, units and rules are Screep's own; the numbers follow the teardown in `docs/zealot-defense/numbers.md`. Controls follow `docs/sc2-controls.md`.

## A run

- **Play** on the title page starts a run. There is one squad mode; Classic (the old tower defense levels) and Create (their editor) are still on the title page.
- **The draft:** a run opens on three room layouts, each a card with the layout drawn small, its name, its size and an icon per built-in feature (hover for what they do). Pick one: that room is the whole chain for round 1.
- **After every cleared round** the next draft opens (three layouts, never the one just taken). The picked room joins the chain on the **nest side**: the newest room is the first line the bugs hit, the older rooms are the fall-backs behind it. The nest moves to stay in front; rooms already in the chain keep their place, so nothing in them moves. The ground, rooms and the bugs' flow field are rebuilt from the chain (`sim.add_room`).
- **Rounds:** 6 (`ROUNDS`), so a run that holds ends with 6 rooms.
  - **Build phase:** up to 60 s to roll and place. Press Ready (R) to start early.
  - **Wave:** a round sends `WAVE_PER_ROOM[round]` bugs for every room in the chain: 90, 130, 200, 240, 290, 320 per room, so round 1 with one room is 90 bugs and round 6 with six rooms is 1,920. They come in packs every 6.4 s; a pack is the original's (30 in rounds 1–2, then 40, for five rooms) scaled to the rooms in the chain (`PACK_ROOMS`), so a round lasts about as long however many rooms there are.
  - **Bug health** grows 60% a round (`HP_GROWTH`): the original only grows the count, but a run keeps its armies. Tuned with `tools/squad_trace.gd`: the scripted player with every unit wins seeds 4 and 7 losing a third to a half of its army in round 6; with the starter roster it wins seed 4 and loses seed 7 in round 5.
  - **Alive cap:** spawning waits while 380 bugs are alive.
  - **Charge:** from round 5, bugs run faster and lunge at the first unit they meet.
- **Armies carry over** (`ARMY_RESETS` is false): units that live through a round are still there next round, healed by half their health, abilities ready. A run builds up. Turrets do not carry over: when a round ends every turret is cleared, and each builder sets its own back on the spot it last built on (`post`), waiting for the next wave.
- **Units and turrets:** a unit can never leave its room; flyers (the dragon) can. Turrets come only from builders (chemist: glue, welder: flame, mechanic: lightning, astronaut: laser, bombardier: mortar). In the build phase a builder's Q sets one down on a free cell of its own room near where you aim, every 20 s (mortar 22 s). A turret set in the build phase waits; once the wave is on it stands for 15 s, with a bar under it counting down, and the builder rebuilds it on the same spot by itself whenever its cooldown is up and its turret is gone. It hits harder from a higher-rank builder. A builder's "fort" path (brewer, forgemaster, technician, lightsmith, cadet) builds once a round instead, and that turret stands until the round ends.
- **Losing:** the hive has 3,000 hit points, shown on a bar over it. Bugs that reach it stop and bite it like any body. At 0 the run is lost; holding all 6 rounds wins.
- **Hive cannon:** the hive shells the nearest bug within 7 tiles, 2 shots a second for 45 each with a 1.2-tile splash (`HIVE_GUN`). It stalls a leak; it does not hold a round.
- **The chain on the map:** the hive's yard is on the left, the nest's yard on the right, so bugs walk right to left. Every room's middle row sits on one lane row (`LANE_ROW`), and 3-wide halls, 4 cells long (`HALL`), join the middle of each room's sides. `rooms[0]` is the oldest room, by the hive; `rooms[-1]` is the front.

## Room layouts

One JSON file per layout in `data/squad/rooms/`, read once in file-name order (`D.ROOMS`, `D.ROOM_IDS`):

```json
{
  "name": "Narrow Choke",
  "rows": [
    "......###......",
    "....=.###......",
    "..............."
  ]
}
```

- `#` is rock inside the room's box (pillars, walls, cut corners), `.` is floor, and a feature's character (below) is floor with that feature.
- Rows must all be the same length, an odd number of them, at most 21. The middle row and the rows either side of it must be open at both the left and right edge (not rock or sandbags): that is where the halls join. `check_layouts` in `tests/squad_check.gd` checks this, and that bugs can walk through.
- Units walk straight across a plain room. In a room with rock in it, a unit whose straight line is blocked follows a distance field over its own room (cached per goal cell).

| Layout | Size | Shape and features |
|---|---|---|
| hall (Square Hall) | 12×11 | plain, the original's room |
| corridor (Long Corridor) | 22×7 | long and low, high ground along both walls |
| zigzag (Zig-Zag) | 16×13 | two walls force an S bend; a plinth at each bend |
| pillars (Pillar Hall) | 14×13 | nine square pillars |
| choke (Narrow Choke) | 15×13 | a wall across the middle with a 3-wide gap; sandbags flank its hive side |
| arena (Wide Arena) | 18×17 | big, cut corners, a shrine in the middle, four plinths |
| twin (Twin Lanes) | 16×13 | a wall down the middle splits the lane in two |
| sandbags (Sandbag Line) | 13×11 | two sandbag lines with gaps at the edges and the middle |
| marsh (Tar Marsh) | 14×11 | four tar pools |
| watchtower (Watchtower) | 12×13 | two high-ground platforms beside the lane |
| shrine (Old Shrine) | 11×11 | round, a shrine in the middle |
| plinths (Plinth Yard) | 13×11 | four plinths |
| cross (Crossroads) | 15×15 | a plus shape, high ground in the two arms |

**Adding a layout:** write `data/squad/rooms/<id>.json` with a `name` and `rows` as above, then run `tests/squad_check.gd`. It joins the draft pool at once. See it with `tools/squad_shot.gd -- out.png <id>`.

### Built-in features

Their numbers and tooltip text are in `FEATURES` in `sim/squad_defs.gd`; the board draws them flat, and hovering a feature cell shows its tooltip.

| Feature | Char | What it does |
|---|---|---|
| Plinth | `P` | A builder's turret set on it hits 50% harder and stands for the whole round instead of 15 s (the builder does not rebuild while it stands). |
| Shrine | `S` | Units of that room within 2.5 tiles heal 4% of their health a second. |
| High ground | `^` | Ranged and lobbing units standing on it reach 1.5 tiles farther. |
| Sandbags | `=` | Bugs cannot walk on them or through them (their flow field treats them as walls); units can walk and stand on them. Nothing blocks shots anywhere. |
| Tar | `~` | Bugs wading through it are 40% slower. |

A new feature needs a character and numbers in `FEATURES`, its name appended to `FEATURE_IDS`, its rule in `sim/squad.gd` (look for `feature_at`), its drawing in `_draw_features` in `view/squad_view.gd` and a colour in `Thumb.FEATURE_COL`, and a check in `check_features`.

## Gacha and the per-room economy

- **Coins belong to rooms.** A new room arrives with 2 coins (`START_COINS`); every cleared round pays every room 2 more (`COINS_PER_ROUND`). Unspent coins carry over. The panel shows and spends the coins of the **focused room** (the one in view; it gets no outline on the board), with its name in the panel. Each room also shows its coins in a small pill above it.
- **Focus:** a click on a room's floor or its coin pill focuses it, Tab (Shift+Tab back) cycles rooms and centres the camera, a new room takes the focus as it joins, and moving the camera focuses the room it comes to rest over.
- A coin either:
  - **Rolls** the basic gacha: one random bundle lands in that room only. Rooms roll separately, so each gets different troops. Nothing is shown before it lands.
  - **Exchanges** for 500–1,500 chips.
- **Chips** are shared by every room. Each build phase pays `CHIPS_PER_ROUND[round]` (250, 300, 625, 650, 1,160, 1,190) for every room in the chain.
  - **Hero (500):** a random unlocked tier-0 hero into the focused room.
  - **Great hero (1,000):** a random unlocked tier-1 hero into the focused room.
  - **Shop:** buys one specific unlocked troop or builder for the focused room.
  - **Paths:** turn one unit into one of its kind's variants (below).
- **Bundles:** a roll draws from `sim.bundles()`: every pack bundle (`bundles` in the pack files, from its `from` round) whose units are all unlocked, plus, for each unlocked kind that none of those holds, a bundle of that kind alone (worth `SOLO_BUNDLE` = 900 chips at its shop price, 1–8 units, weight 6). So a fresh unlock drops at once even before a pack bundle uses it, and a mixed bundle waits until all its kinds are unlocked. Squad-wide effects in a bundle (might, vigor, haste, renew) still lift every room.

## Unlocks

- A new player has the starter roster: guard, archer, flamer, medic and the warden hero (`STARTER` in `sim/squad_defs.gd`). Rolls, the hero gachas and the shop only give unlocked base kinds; a unit's paths are open once its base is unlocked.
- **After every run**, won or lost, the end screen offers 3 locked base kinds (`UNLOCK_OFFER`, drawn with the run's seed) as cards; clicking one unlocks it. A run earns 1 pick plus 1 for every 2 rounds held (`UNLOCK_EVERY`), and each pick draws a fresh offer.
- Unlocks are kept in `user://progress.cfg`, section `unlocks`, key `kinds` (`Levels.unlocks()` and `Levels.unlock()` in `view/levels.gd`).
- **Dev switch:** `UNLOCK_ALL` in `view/app.gd` is true for now, so every run has every unit and the end screen offers nothing. Set it false to play with unlocks.

## Packs

Units come in packs, one JSON file each under `data/squad/packs/` (like Super Auto Pets packs). `sim/squad_defs.gd` reads every file once, in file-name order, into `UNITS` (bases, variants and heroes), `CHAMPIONS`, `BUNDLES` and `SHOP`. No code names a pack; runs gate units one kind at a time through unlocks.

| Pack | Rule | Units | Heroes |
|---|---|---|---|
| Humans (`humans.json`) | placement: melee in front, ranged behind; builders set turrets before the wave; vehicles set a mode in prep and leave it, armored, repairing themselves | guard, archer, flamer, medic, sapper; chemist, welder, mechanic, astronaut, bombardier; howitzer, walker, buggy, rover | warden, sage, iron sergeant (500); war engine (1,000) |
| Beasts (`beasts.json`) | beasts look after themselves: most regenerate, some hurt what bites them, pull enemies or burst when they fall. Bugs and swarm creatures belong here too (designed, not built yet) | wolf, bear, rhino, mammoth, toad, quillback, snapper, croc (burrower), bat | pack alpha, sky eagle (500); dragon, titan (1,000) |

The enemy is only the zombie (`BUGS` in `sim/squad_defs.gd` holds just `basic`); the old fast, tank, spitter and boss bugs are gone.

The plan for each pack, the ideas still to build and the mechanics beasts want are in `docs/units/packs.md`.

A pack file holds:

- `name`, `blurb`, and `icon` (the unit whose emoji stands for the pack on map cards).
- `units`: kind -> stats. `name`, `desc` (one line for tooltips), `emoji` (a key of `art/fluent/index.json`), `color` (hex), optional `faces: "left"` for emoji drawn facing left (the vehicles); `hp`, `dmg`, `rate`, `range`, `speed`, `r`, `role` (melee, ranged, lob, cone, heal), optional `splash`, `cleave`, `air`, `stun` (shells stun); `shop` (chips, if the shop sells it); `tier` (0 or 1, makes it a hero); `ability`, `mode`, `passive` (below); `paths`.
- `variants`: kind -> the fields that differ from `from` (the base kind) plus `cost` in chips. Nested dictionaries merge; `null` removes a field (`"ability": null` takes the Q away); an ability with a new `name` replaces the old one.
- `bundles`: name -> `{from: first round, w: weight, units: {kind: n}, effects: [...]}`. A bundle may mix units from other packs.

## Paths (specialization)

Click a unit, or select units of one kind, and the command card grows a bottom row with that kind's paths: the variant's emoji and its price in chips per unit. Hovering one shows a tooltip with the variant's description (`desc` in its pack file), what changes most (its two biggest stat changes, a new trait or ability) and the price. Clicking one turns every selected unit of that kind into the variant while the chips last (`sim.specialize(id, variant)`). It works in the build phase and during waves. There is no going back, a variant has no further paths, and the unit keeps its share of hit points, rank, room and orders. Armies carry over, so a path lasts the rest of the run.

| Base | Path | Cost | What changes |
|---|---|---|---|
| guard | bulwark | 120 | 420 HP, armor 5, taunts bugs within 2.5 tiles every 7 s; less damage |
| guard | berserker | 120 | 30 damage, faster swings, cleave; less HP, no armor |
| archer | marksman | 120 | range 9, 30 damage, slow shots; no Q |
| archer | skirmisher | 100 | fast feet, quick short shots; keeps volley |
| flamer | incinerator | 150 | hotter, longer flame, bigger fire on death |
| flamer | frostcaller | 150 | its flame slows bugs; no fire on death |
| medic | angel | 150 | faster heal beam, bigger and more frequent mend |
| medic | combat medic | 120 | shoots instead of beaming, regenerates, smaller mend |
| sapper | grenadier | 150 | quick small lobs; no Q |
| sapper | demolisher | 180 | bigger charge on a shorter cooldown, blows up on death |
| chemist | brewer | 150 | fort: one glue turret that lasts the round |
| chemist | herbalist | 120 | no turret; its shots slow |
| welder | forgemaster | 150 | fort: one flame turret that lasts the round |
| welder | strongarm | 120 | no turret; a tough flamer up front (armor 2) |
| mechanic | technician | 150 | fort: one lightning turret that lasts the round |
| mechanic | lineman | 120 | no turret; slow, heavy zaps at range 6 |
| astronaut | lightsmith | 150 | fort: one laser turret that lasts the round |
| astronaut | saucer | 120 | no turret; a steady gun at range 7 |
| bombardier | cadet | 150 | fort: one mortar that lasts the round |
| bombardier | spotter | 150 | no turret; allies within 3.5 tiles deal 25% more |
| howitzer | bastion | 250 | sieged: range 13, bigger splash, 70 damage; more HP |
| howitzer | breaker | 220 | a stronger gun on the move; sieged: shorter range, faster shells that stun |
| walker | thunderer | 300 | gains a Q: a missile barrage that stuns an area |
| walker | aegis | 250 | 900 HP, armor 6, thorns, taunts |
| buggy | torcher | 150 | double HP, armor 2, slower |
| buggy | outrider | 150 | faster, longer flame, regenerates |
| rover | lancer | 200 | range 8.5, heavy slow shots |
| rover | command car | 220 | allies within 3.5 tiles attack 20% faster |
| wolf | hound | 120 | allies within 3 tiles attack 15% faster |
| wolf | fox | 100 | fastest feet, quick bites, regen 8 |
| bear | polar bear | 150 | 620 HP, armor 2, heavier cleaving swipes |
| bear | rot panda | 150 | regen 12; a poison fire where it falls |
| rhino | razorback | 150 | faster; thorns 10 |
| rhino | herd buffalo | 180 | 650 HP, armor 5, taunts bugs within 2.5 tiles every 8 s; less damage |
| mammoth | war elephant | 300 | 1,300 HP, armor 4, taunts; stomp stuns 2.5 s |
| mammoth | tyrant bison | 250 | 60 damage, wider cleave, stomps every 11 s |
| toad | bile hippo | 180 | 420 HP, armor 1, 50-damage globs with a bigger splash |
| toad | iron lobster | 150 | armor 3, faster, smaller lobs |
| quillback | spinehunter | 130 | heavier spines with a small splash |
| quillback | wildquill | 110 | twice the fire rate, quick feet; less HP |
| snapper | stinkback | 130 | its spit slows |
| snapper | igniter | 150 | a fire cone instead of spit |
| croc | spearjaw | 220 | burrowed: range 9.5, one 80-damage spike |
| croc | sand serpent | 220 | burrowed: wider splash that slows |
| bat | night owl | 150 | range 6.5, heavier shots that daze 0.3 s |
| bat | crow | 120 | faster wings and strikes |

## Abilities: active, mode, passive

The rule is about the battle, not the build phase. The build phase can be deep: rolling, buying paths, posting units, sieging, placing turrets can take twenty steps and that is fine. During a wave a room should need only a few presses. There is no fixed number; when adding a unit, ask what it needs pressed mid-wave. So a unit has at most one active ability (Q), many have none, and the rest of the power goes into things set before the wave or that need no input:

- **Active (Q):** aimed or instant, on a cooldown. The command card shows it; Q casts it.
- **Prep active:** used in the build phase and then kept up by the unit (`"rebuild": true`): builders place turrets by hand before the wave and rebuild them on the same spot during it.
- **Mode (E):** set in the build phase and left alone, like a siege tank (the burrower's `burrow` works the same way). A howitzer sieged cannot move, reaches 11 tiles, splashes, and cannot hit bugs within 2 tiles. Switching is instant in the build phase and takes 3 s mid-wave (rooted, not firing, a ring fills). `sim.set_mode(id, on)`; the bot switches on every unit's mode once it reaches its post.
- **Passive:** needs no input. `passive` in the stats: `armor` (flat cut from every bite), `regen` (HP a second, up to `regen_cap` of max), `thorns` (damage back to the biter), `taunt` ({radius, time, every}), `aura` ({radius, dmg, rate} for allies in the room), `death` ({kind: napalm or charge, radius, dps or dmg, time}), `chill` ({slow, time} on its hits). An ability with `"auto": true` is used by the unit itself (it shows on the card with no key).

Per unit:

| Unit | Kind | Why |
|---|---|---|
| guard | passive (armor 2) | was brace (Q). Guards come five at a time; pressing brace on them was busywork. Armor gives the same staying power. |
| archer | active (volley) | the most common unit and the one skill shot worth aiming. |
| flamer | passive (fire on death) | napalm (Q) asked for aim in the thick of a fight; now it burns where the flamer falls. |
| medic | auto (mend) | a heal is a reaction, not a decision: it goes off when an ally nearby drops below 70%. |
| sapper | active (charge) | a big delayed blast is a real choice of where. |
| builders | prep active (build) | where a turret goes is a build-phase decision; mid-wave the builder rebuilds it there by itself, so five builders cost nothing to run in battle. The fort paths build once a round, a turret that lasts the round. |
| warden, sage, dragon | active | heroes are the room's headline moves. |
| titan | auto (quake) | stomps when 3 or more bugs are around it. |
| howitzer | mode (siege) | set in prep and never touched, as in the original. |
| walker | passive (armor, regen to 50%) | a wall that looks after itself. |
| buggy, rover | none | plain bodies and guns. |
| iron sergeant | mode (siege) | a hero tank; sieged in prep like the howitzer. |
| war engine | active (barrage) | the vehicles' great hero; also repairs itself and speeds allies' attacks. |
| beasts | passive | regen on almost all; armor, thorns, taunts, auras and death blasts instead of buttons. |
| mammoth | auto (quake) | stomps by itself when 3 or more bugs crowd it. |
| croc (burrower) | mode (burrow) | burrowed in prep, it is a rooted spine shooter; never touched in the wave. |
| pack alpha, sky eagle | passive | beast heroes with no button: an aura lion and a flying striker. |

Mid-wave, bundles average under one active kind each (volley in most, charge in some, none from builders, beasts or vehicles); none asks for more than two. A room gets two rolls a round plus heroes, and keeps them, so it usually holds 2 to 4 active kinds.

## Adding a unit

1. Add it to a pack file in `data/squad/packs/` (or a new `<pack>.json`), with `name`, `emoji`, `color` and its stats. Check the emoji is a key in `art/fluent/index.json` (copy it from there; some need `U+FE0F`). For a variant, add it under `variants` with `from` and `cost`, and list it in the base's `paths`. A path is the same unit with new gear: different armour, weapon, colours or a small change (knight to dark knight, paladin or spiked knight), never a different creature or a total redesign. Name it and draw it that way, and give it its base's emoji.
2. Put it in a bundle (and give it a `shop` price if the shop should sell it). Until a bundle holds it, an unlocked kind still rolls as a bundle of its own.
3. A new ability name, passive key or role needs code in `sim/squad.gd` (`_use`, `_passives`, `_hurt_squad`, `_attack`) and a label in `ABILITY_KEYS` in `view/squad_view.gd`.
4. Run `tests/squad_check.gd`: `check_packs` checks every emoji is in the set and every path points at a real variant. Add a check for any new rule. See it with `tools/squad_shot.gd -- out.png hive 20 <kind>`.
5. Mark it in the unit tracker under `docs/units/`.

## Controls (StarCraft II style)

- **Selection:**
  - Left-drag box-selects every unit the box touches, not only those whose centre is inside.
  - A click selects one unit. Ctrl+click or a double-click selects every unit of that kind on screen.
  - Shift adds to or toggles the selection.
- **Orders:**
  - Right-click moves, or attacks the bug under the cursor. Right-click on a transport boards it; a transport right-clicking a ground unit picks it up.
  - F then click attack-moves. H holds position. (WASD pans the camera, so attack is off A.) There is no Move or Stop button: right-click moves, attacks the enemy under the pointer, or follows the troop under it (the selection walks after that troop and waits beside it).
  - The command card (bottom right) shows icon buttons for Hold and Attack, then the lead kind's ability (Q), mode (E) and way across rooms (R: Unload, Tunnel or Regrow, see Crossing rooms) only if it has them. The hotkey sits in each button's corner, and hovering a button shows a tooltip saying what it does.
  - Shift with any order queues it. A click leaves a marker that is gone within half a second; there are no path lines.
  - A compact group sent outside its own spread keeps its formation; a spread-out group converges and balls up at the target.
- **Pushing:**
  - Units on Hold can't be pushed by allies or by bugs.
  - Moving units push idle allies aside, so a front-line unit can walk to the back through its own army.
  - Foes never shove each other, as in StarCraft II. A standing or fighting unit is a wall to bugs, however many surround it; they flow around it. A walking unit slides off bugs that are biting, and splits the push with bugs that are walking.
  - Bugs pile up around a target instead of shoving through each other.
  - Separation is soft, as in StarCraft II: overlaps are eased apart over a few ticks (`SEPARATE`), and no body is ever pushed faster than it walks (`PUSH_SPEED`). Bodies pushed into rock or out of their room slide back along the edge; nothing snaps or teleports.
  - An idle unit nudged less than a tile (`SETTLE`) stays where it ends up; only a unit returning from a chase walks back to its post.
- **Attacks and turning:**
  - Units turn almost at once (about 1,000°/s).
  - Each hit has a short wind-up; moving away during it cancels the hit. Moving after it costs nothing, so stutter-stepping works.
- **Abilities:** Q uses the lead kind's ability. An aimed ability is cast by the one ready unit nearest the click. Shift keeps the cast cursor. E switches the lead kind's mode (siege) for every selected unit of that kind.
- **Paths:** with one kind selected, its paths fill the command card's bottom row; a click buys that path for every selected unit you can afford. Hovering a selected unit's tile shows its description.
- **Title page:** Play starts a run (Play, Classic, Create, Quit).
- **Rooms:** Tab cycles the focused room; a click on a room's floor or its coin pill focuses it.
- **HUD:** hit points show over every unit and bug. The selected units sit as tiles at the bottom middle; the command card is separate, at the bottom right.
- **Groups:** Ctrl+1–9 sets a group, Shift+N adds the selection to it, Alt+N steals the selection into it, N recalls it, and a double tap centres the camera on it.
- **Camera and other keys:**
  - F2 selects everything, Space jumps to the busiest room.
  - WASD, the arrow keys or a middle-drag pan; the wheel zooms one pixel-perfect step at a time.
  - P pauses.

## Crossing rooms

Ground units stay in the room they dropped in; flyers go anywhere. Each pack has its own way across the chain (design: `docs/units/crossing.md`). The way the lead unit has sits in the command card's fifth slot (key R); the card is five wide only when it has one. With nothing to cross, R is still Ready.

- **Humans: Airlift.** A unit with `"carry": N` (the Hauler) is a flying transport with N slots that never attacks; a passenger takes 1 slot with body r ≤ 0.55, 2 up to 0.8, else 3. With ground units selected, right-click the transport: they walk to it (only from the room it can reach them in) and board when touching. With a transport selected, right-click a ground unit: it flies over and loads it. Passengers leave the board (not drawn, can't be hit, don't act) and show as pips over the transport and as tiles above the selection card. **Unload (R)** drops everyone around it on the floor of the room below, which becomes their room; over a hall it does nothing. A transport that falls drops its passengers where it was, in the nearest room. Orders `board` / `load`, command `sim.unload(id)`.
- **Beasts: Creep and tunnels.** `sim.creep` is a per-cell layer kept for the run (it carries over when a room is added). A unit with passive `{"name": "creep", "radius": R, "rate": T}` spreads it from where it stands, one ring every T seconds out to R, only on its own room's floor (a flyer: the floor of the room it is over); moving more than a tile starts again from the new spot. The pack JSON writes it `"passive": {"creep": {"name": "creep", "radius": R, "rate": T}}`; the root likewise. Beasts (`pack == "beasts"`) on creep walk `CREEP_SPEED` (30%) faster and heal `CREEP_REGEN` (1% of max HP) a second. **Tunnel (R, then click):** a beast on the ground on creep burrows and surfaces on a creeped cell of another room after distance / `TUNNEL_SPEED` seconds (bodies bigger than `TUNNEL_R` dig slower). Underground it is off the board; a dirt mound shows it moving. `sim.tunnel(id, at)`.
- **Plants: Root network.** A unit with passive `{"name": "root"}` (the Heartwood) roots its room while it lives (roots drawn round it, a leaf on the room's coin pill). **Regrow (R, then click a room):** a plant (`pack == "plants"`, not the Heartwood) in a rooted room withers and sprouts by another rooted room's Heartwood `REGROW_TIME` (4 s) later with half its bark; cooldown `REGROW_CD`. `sim.regrow(id, room)`. **Seed hop** is an ability (`{"name": "hop", "cd": 8, "range": 6}`, Q then click): a blink inside the room or through one hall into the next room, whose unit it then becomes.
- **Bark:** stat `"bark": B` is a shield over HP (Protoss shields): hits take it first, and after `BARK_DELAY` (3 s) without a hit it regrows at `BARK_RATE` (10% of B) a second. A sky-blue bar over the HP bar.

The tunables are in `sim/squad_defs.gd` under "Crossing rooms". Units off the board (underground or regrowing) wait in `sim.away`; passengers in their transport's `cargo`; `sim.all_units()` lists every one. A unit's `room` is always set when it comes back.

## Code

- **Rules:** `sim/squad.gd` (rules: `start`, `pick`, `add_room` build a run), `sim/squad_defs.gd` (numbers, the pack and layout loaders), `data/squad/packs/*.json` (humans, beasts: units, variants, heroes, bundles), `data/squad/rooms/*.json` (layouts), `sim/squad_bot.gd` (the scripted player: takes the first room offered, rolls every room's coins into it, heroes and guards for the thinnest room, 40% of the leftover chips on each kind's first path, builders on plinths, then sieges and readies).
- **View:** `view/squad_view.gd` (view and input).
- **Art:** pixel art, see below. Kinds without a PNG fall back to Fluent Emoji flat (`art/fluent/`, loaded by `view/fluent.gd`): units name their emoji in their pack file; bugs, turrets and the hive are mapped in `view/sprites.gd`.
- **Tests:** `tests/squad_check.gd` checks layouts, the draft, features, unlocks, the rules, the per-room gacha, packs, paths, modes, passives, a full scripted run (`-- full`), the controls, draft and unlock picks through the real view, and pixel art sizing, fallback, zoom steps and flyer picking.
- **Balance:** `godot --headless --path . -s tools/squad_trace.gd -- [seed] [starter]` prints the bot's run round by round.
- **Screenshots:** `godot --path . -s tools/squad_shot.gd -- out.png [draft|unlock|layout,layout,...] [bot_seconds] [kind,kind...] [siege]`.

## Pixel art

- **Files:** `art/pixel/<kind>.png`, named by the exact kind id (`guard`, `basic` for the zombie, `lightning` for the turret, `hive`, `shrine` for the feature), facing right, transparent background. An optional `<kind>_1.png` is the walk frame, swapped in while the unit walks; art without one hops one art pixel instead. Any kind without a file falls back to its emoji, so art can land a kind at a time. `art/pixel` has a `.gdignore`: the PNGs are read as bytes at runtime (`Sprites.pixel`), so an export must pack the folder explicitly.
- **Size:** one art pixel is 3 board units (`Sprites.TEXEL`, TILE / 16) for every sprite, so all art shares one resolution on screen: a 16 px troop covers one tile, a 24 px hero 1.5, a 32 px giant 2, a 48 px ship 3. The canvas size sets drawn size, not the body radius (`Sprites.dims`, `Sprites.pixel_rect`). Sprites only mirror to face left or right; the corner snaps to the art grid; attack poses move by whole art pixels and a tilt becomes a lean of one or two art pixels. Melee art carries its own blade, so only the slash crescent is drawn over it (in art pixels).
- **Camera:** the wheel steps through zooms where an art pixel is a whole number of screen pixels (`zoom = k / (3 × window stretch)`, between 0.3 and 2), around the pointer; the board's position is rounded to screen pixels, so nothing shimmers while panning. The board draws with nearest filtering and pixel textures carry nearest filtering themselves (a `CanvasTexture`), so HUD icons stay crisp too.
- **Board shapes:** `view/pix.gd` draws everything else on the same grid: room floors as a faint 16 px checker with specks, rooms with stepped corners and a hard drop shadow, rock with a darker face over floor, plinths, sandbags, tar, high ground and the shrine circle as pixel tiles, turret and siege plates (a 16 px plate, lighter than the floor), ground shadows, 1 art pixel HP bars in a dark frame, selection rings as flat pixel ellipses at the feet, click markers, and every effect (`fx.pixel`: rings, bursts, sparks, shards, bolts, beams, cones in three flat bands, claws, smoke as flat discs).
- **Flyers:** a unit (or bug) with `air` hovers 10 art pixels above its ground point, bobbing one art pixel slowly. Its shadow stays on the ground, smaller and darker than a walker's, with its selection ring around it, and a thin solid drop line joins the two, so the gap reads as height at a glance in every theme. Flyers and their bars draw after every ground body and bar. Clicks and boxes hit a flyer where it is drawn.
- **HUD:** cards, text, buttons and tooltips stay vector. Unit icons in the HUD (selection tiles, path buttons, shop, unlock picks, draft feature icons) use the pixel art at a whole number of screen pixels per art pixel.
- **Check it:** `tools/squad_shot.gd -- out.png hall,shrine 40 bat,guard,dragon theme=0 zoom=2` (themes 0 Light .. 3 Night; `art=DIR` reads PNGs from another folder).
