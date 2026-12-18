# Squad defense

Screep's own take on gacha squad defense, scaled to feel like the Zealot Defense arcade map: bugs march down one lane through a chain of identical rooms toward your hive, and every room is defended by troops you roll at random. Names, units and rules are Screep's own; the numbers follow the teardown in `docs/zealot-defense/numbers.md`. Controls follow `docs/sc2-controls.md`.

## The run

- **Campaign:** Play opens a list of squad maps from `data/squad/campaign.json`, each with a drawn thumbnail and stars (kept as `squad:<id>` in `user://progress.cfg`). A map opens once the one before is beaten.
  - First Choke (1 room, 3 rounds), Twin Gates (2 rooms, 4), Three Halls (3 rooms, 5), Hive Run (5 rooms, 6).
  - Each map lists the unit packs it draws from (`"packs"` in its JSON), shown as small emoji tiles on its card. First Choke and Twin Gates: humans. Three Halls: + machines. Hive Run: + beasts. A map without `"packs"` uses them all.
  - The smaller maps take the original's wave sizes scaled by rooms ÷ 5.
- **Map:** each `data/squad/<id>.json`, drawn in text.
  - `#` is rock and `.` is hall floor.
  - Digits `0`–`9` are room cells; the digit says which room the cell belongs to.
  - `N` is the nest and `H` is the hive.
  - The waves are listed after the rows.
  - Identical rooms sit on one lane, joined by 3-wide halls that meet the middle of each room's side.
- **Rooms:** stand in for the original's players.
  - Every gacha drops its troops into every room at once.
  - A unit can never leave its room. Flyers (the dragon, the sky eagle, bats and their paths) can.
  - Turrets come only from builders (humans) (chemist: glue, welder: flame, mechanic: lightning, astronaut: laser, bombardier: mortar). In the build phase a builder's Q sets one down on a free cell of its own room near where you aim, every 20 s (mortar 22 s). A turret set in the build phase waits; once the wave is on it stands for 15 s, with a bar under it counting down, and the builder rebuilds it on the same spot by itself whenever its cooldown is up. Q still works mid-wave, but it is never needed. It hits harder from a higher-rank builder. A builder's "fort" path (brewer, forgemaster, technician, lightsmith, cadet) builds once a round instead, and that turret stands until the round ends: set it in the build phase and forget it.
- **Rounds:** 6.
  - **Build phase:** up to 60 s to roll and place. Press Ready (R) to start early.
  - **Wave:** packs of bugs (30 in rounds 1–2, then 40) come every 6.4 s, until the round's count is spent: 420, 480, 760, 840, 1,000, then 1,040.
  - **Alive cap:** spawning waits while 380 bugs are alive.
  - **Charge:** from round 5, bugs run faster and lunge at the first unit they meet.
- **Clearing a round:** as in the original, every unit and turret is gone when a round ends (`ARMY_RESETS`). Each round is a fresh army. Coins and chips carry over.
- **Losing:** the hive has 3,000 hit points, shown on a bar over it. Bugs that reach it stop and bite it like any body. At 0 the run is lost; holding all 6 rounds wins.
- **Hive cannon:** the hive shells the nearest bug within 7 tiles, 2 shots a second for 45 each with a 1.2-tile splash (`HIVE_GUN`). Alone it kills a pack of 30 basic bugs for about a third of its hit points: it stalls a leak, it does not hold a round.
- **Waves:** each pack within a round is one wave; the top-left card shows the round and the wave within it.

## Gacha

- **Coins:** 2 a round, starting with 2. A coin either:
  - **Rolls** the basic gacha: one random bundle of about 10 troops (sometimes builders or a squad-wide effect) lands in every room. Nothing is shown before it lands.
  - **Exchanges** for 500–1,500 chips.
- **Chips:**
  - **Hero (500):** a random hero from the map's packs (warden, sage, pack alpha, sky eagle, iron sergeant) in every room.
  - **Great hero (1,000):** a random great hero from the map's packs (dragon, titan, war engine) in every room. Humans have none yet, so a humans-only map rolls no great hero.
  - **Shop:** buys one specific troop or builder for the room you are looking at. Use it to patch a weak room.
  - **Paths:** turn one unit into one of its kind's variants (below).
- Rolls, heroes and the shop only draw from the map's packs. A bundle can be rolled only when every unit in it belongs to one of them, so a mixed bundle waits for its last pack.
- Bundles live in the pack files (`data/squad/packs/*.json`); later rounds unlock bigger ones.

## Packs

Units come in packs, one JSON file each under `data/squad/packs/`, so the roster grows a pack at a time and players meet it a pack at a time (like Super Auto Pets packs). `sim/squad_defs.gd` reads every file once, in file-name order, into `UNITS` (bases, variants and heroes), `CHAMPIONS`, `BUNDLES` and `SHOP`.

| Pack | Rule | Units | Heroes |
|---|---|---|---|
| Humans (`humans.json`) | placement: melee in front, ranged behind; builders set turrets before the wave | guard, archer, flamer, medic, sapper; chemist, welder, mechanic, astronaut, bombardier | warden, sage (500) |
| Beasts (`beasts.json`) | beasts look after themselves: most regenerate, some hurt what bites them, pull bugs or burst when they fall | wolf, bear, rhino, mammoth, toad, quillback, snapper, croc (burrower), bat | pack alpha, sky eagle (500); dragon, titan (1,000) |
| Machines (`machines.json`) | set a mode in prep and leave it; armored, they repair themselves | howitzer, walker, buggy, rover | iron sergeant (500); war engine (1,000) |

The plan for each pack, the ideas still to build and the mechanics beasts want are in `docs/units/packs.md`.

A pack file holds:

- `name`, `blurb`, and `icon` (the unit whose emoji stands for the pack on map cards).
- `units`: kind -> stats. `name`, `desc` (one line for tooltips), `emoji` (a key of `art/fluent/index.json`), `color` (hex), optional `faces: "left"` for emoji drawn facing left (the vehicles); `hp`, `dmg`, `rate`, `range`, `speed`, `r`, `role` (melee, ranged, lob, cone, heal), optional `splash`, `cleave`, `air`, `stun` (shells stun); `shop` (chips, if the shop sells it); `tier` (0 or 1, makes it a hero); `ability`, `mode`, `passive` (below); `paths`.
- `variants`: kind -> the fields that differ from `from` (the base kind) plus `cost` in chips. Nested dictionaries merge; `null` removes a field (`"ability": null` takes the Q away); an ability with a new `name` replaces the old one.
- `bundles`: name -> `{from: first round, w: weight, units: {kind: n}, effects: [...]}`. A bundle may mix units from other packs.

## Paths (specialization)

Click a unit, or select units of one kind, and the command card grows a bottom row with that kind's paths: the variant's emoji and its price in chips per unit. Hovering one shows a tooltip with the variant's description (`desc` in its pack file), what changes most (its two biggest stat changes, a new trait or ability) and the price. Clicking one turns every selected unit of that kind into the variant while the chips last (`sim.specialize(id, variant)`). It works in the build phase and during waves. There is no going back, a variant has no further paths, and the unit keeps its share of hit points, rank, room and orders. Armies still reset each round, so a path lasts that round.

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
| war engine | active (barrage) | the machines' great hero; also repairs itself and speeds allies' attacks. |
| beasts | passive | regen on almost all; armor, thorns, taunts, auras and death blasts instead of buttons. |
| mammoth | auto (quake) | stomps by itself when 3 or more bugs crowd it. |
| croc (burrower) | mode (burrow) | burrowed in prep, it is a rooted spine shooter; never touched in the wave. |
| pack alpha, sky eagle | passive | beast heroes with no button: an aura lion and a flying striker. |

Mid-wave, bundles average under one active kind each (volley in most, charge in some, none from builders, beasts or machines); none asks for more than two. A room gets two rolls a round plus heroes, so it usually holds 2 or 3 active kinds.

## Adding a unit

1. Add it to a pack file in `data/squad/packs/` (or a new `<pack>.json`), with `name`, `emoji`, `color` and its stats. Check the emoji is a key in `art/fluent/index.json` (copy it from there; some need `U+FE0F`). For a variant, add it under `variants` with `from` and `cost`, and list it in the base's `paths`.
2. Put it in a bundle (and give it a `shop` price if the shop should sell it). Add the pack to the maps that should draw it (`"packs"` in `data/squad/<map>.json`).
3. A new ability name, passive key or role needs code in `sim/squad.gd` (`_use`, `_passives`, `_hurt_squad`, `_attack`) and a label in `ABILITY_KEYS` in `view/squad_view.gd`.
4. Run `tests/squad_check.gd`: `check_packs` checks every emoji is in the set and every path points at a real variant. Add a check for any new rule. See it with `tools/squad_shot.gd -- out.png hive 20 <kind>`.
5. Mark it in the unit tracker under `docs/units/`.

## Controls (StarCraft II style)

- **Selection:**
  - Left-drag box-selects every unit the box touches, not only those whose centre is inside.
  - A click selects one unit. Ctrl+click or a double-click selects every unit of that kind on screen.
  - Shift adds to or toggles the selection.
- **Orders:**
  - Right-click moves, or attacks the bug under the cursor.
  - F then click attack-moves. X stops. H holds position. (WASD pans the camera, so attack and stop are off A and S.)
  - M then click moves. The command card (bottom right) shows icon buttons for Move, Stop, Hold and Attack, then the lead kind's ability (Q) and mode (E) only if it has them. The hotkey sits in each button's corner, and hovering a button shows a tooltip saying what it does.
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
- **Title page:** Play starts free play on Hive Run with every pack (`FREE_ALL` in `view/app.gd`; set it false to offer only the packs of campaign maps the player has opened). Campaign is the map list, which teaches one pack per map and names the new pack as the map opens.
- **HUD:** hit points show over every unit and bug. The selected units sit as tiles at the bottom middle; the command card is separate, at the bottom right.
- **Groups:** Ctrl+1–9 sets a group, Shift+N adds the selection to it, Alt+N steals the selection into it, N recalls it, and a double tap centres the camera on it.
- **Camera and other keys:**
  - F2 selects everything, Space jumps to the busiest room.
  - WASD, the arrow keys or a middle-drag pan; the wheel zooms.
  - P pauses.

## Code

- **Rules:** `sim/squad.gd` (rules), `sim/squad_defs.gd` (numbers and the pack loader), `data/squad/packs/*.json` (humans, beasts, machines: units, variants, heroes, bundles), `sim/squad_bot.gd` (the scripted player: rolls, heroes, 40% of the leftover chips on each kind's first path, guards, then sieges and readies).
- **View:** `view/squad_view.gd` (view and input).
- **Art:** units and bugs are Fluent Emoji flat (`art/fluent/`, loaded by `view/fluent.gd`). Units name their emoji in their pack file; bugs, turrets and the hive are mapped in `view/sprites.gd`.
- **Tests:** `tests/squad_check.gd` checks the rules, the gacha, packs, paths, modes, passives, rooms, a full scripted run, and the controls through the real view.
- **Screenshots:** `godot --path . -s tools/squad_shot.gd -- out.png [map|list] [bot_seconds] [kind,kind...] [siege]`.
