# Squad defense

Screep's own take on gacha squad defense, scaled to feel like the Zealot Defense arcade map: bugs march down one lane through a chain of identical rooms toward your hive, and every room is defended by troops you roll at random. Names, units and rules are Screep's own; the numbers follow the teardown in `docs/zealot-defense/numbers.md`. Controls follow `docs/sc2-controls.md`.

## The run

- **Campaign:** Play opens a list of squad maps from `data/squad/campaign.json`, each with a drawn thumbnail and stars (kept as `squad:<id>` in `user://progress.cfg`). A map opens once the one before is beaten.
  - First Choke (1 room, 3 rounds), Twin Gates (2 rooms, 4), Three Halls (3 rooms, 5), Hive Run (5 rooms, 6).
  - The smaller maps take the original's wave sizes scaled by rooms ÷ 5.
- **Map:** each `data/squad/<id>.json`, drawn in text.
  - `#` is rock and `.` is hall floor.
  - Digits `0`–`9` are room cells; the digit says which room the cell belongs to.
  - `N` is the nest and `H` is the hive.
  - The waves are listed after the rows.
  - Identical rooms sit on one lane, joined by 3-wide halls that meet the middle of each room's side.
- **Rooms:** stand in for the original's players.
  - Every gacha drops its troops into every room at once.
  - A unit can never leave its room. Flyers (the dragon) can.
  - Turrets come only from builders (chemist: glue, welder: flame, mechanic: lightning, astronaut: laser, bombardier: mortar). A builder's Q sets one down on a free cell of its own room near where you aim, every 20 s (mortar 22 s), and it stands for 15 s, with a bar under it counting down. It hits harder from a higher-rank builder.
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
  - **Hero (500):** a random hero (warden or sage) in every room.
  - **Great hero (1,000):** a random dragon or titan in every room.
  - **Shop:** buys one specific troop or builder for the room you are looking at. Use it to patch a weak room.
- Bundles are listed in `BUNDLES` in `sim/squad_defs.gd`; later rounds unlock bigger ones.

## Controls (StarCraft II style)

- **Selection:**
  - Left-drag box-selects every unit the box touches, not only those whose centre is inside.
  - A click selects one unit. Ctrl+click or a double-click selects every unit of that kind on screen.
  - Shift adds to or toggles the selection.
- **Orders:**
  - Right-click moves, or attacks the bug under the cursor.
  - A then click attack-moves. S stops. H holds position.
  - M then click moves. The command card (bottom right) has Move, Stop, Hold, Attack and the lead kind's ability.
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
- **Abilities:** Q uses the lead kind's ability. An aimed ability is cast by the one ready unit nearest the click. Shift keeps the cast cursor.
- **HUD:** hit points show over every unit and bug. The selected units sit as tiles at the bottom middle; the command card is separate, at the bottom right.
- **Groups:** Ctrl+1–9 sets a group, Shift+N adds the selection to it, Alt+N steals the selection into it, N recalls it, and a double tap centres the camera on it.
- **Camera and other keys:**
  - F2 selects everything, Space jumps to the busiest room.
  - The arrow keys, middle-drag or wheel pan and zoom.
  - P pauses.

## Code

- **Rules:** `sim/squad.gd` (rules), `sim/squad_defs.gd` (numbers), `sim/squad_bot.gd` (the scripted player).
- **View:** `view/squad_view.gd` (view and input).
- **Art:** units and bugs are Fluent Emoji flat (`art/fluent/`, loaded by `view/fluent.gd`, mapped in `view/sprites.gd`).
- **Tests:** `tests/squad_check.gd` checks the rules, the gacha, rooms, a full scripted run, and the controls through the real view.
