# StarCraft II controls and movement: an implementer's spec

For the squad mode (`sim/squad*.gd`, `view/squad_view.gd`): a fixed 60 Hz deterministic sim where units are circles. Each item gives SC2's behaviour, numbers where known, and an **Implement as** line.

How sure each part is:
- **[data]**: read from Blizzard's exported balance data (s2protocol `BalanceData` JSON, build 95248), e.g. [Marine.json](https://docs.rs/crate/s2protocol/3.5.3/source/assets/BalanceData/95248/Marine.json).
- **[guide]**: Blizzard's official game guides: [Basic Unit Controls](https://news.blizzard.com/en-us/article/4552956/game-guide-basic-unit-controls), [Special Control](https://news.blizzard.com/en-us/article/4552955/game-guide-special-control), [Unit Control](https://news.blizzard.com/en-us/article/4552957/game-guide-unit-control).
- **[community]**: forum or wiki posts.
- **[play]**: observed in-game behaviour that is widely known but has no primary source I could fetch. Liquipedia and TeamLiquid returned 403 to the fetcher, so their pages are cited by URL only. Treat [play] numbers as approximate.

## 0. Units of measure and time

- SC2 distances are in **cells** (1 cell = 1 map grid square). A Marine's radius is 0.375 and a Zealot's is 0.5 **[data]**.
- Times and speeds in the data and editor are at **Normal** speed, at 16 game loops per second. Ladder games run at **Faster**, 22.4 loops per second, which is ×1.4. Liquipedia infoboxes quote Faster values ([Game Speed](https://liquipedia.net/starcraft2/Game_Speed)). For example, the Marine has speed 2.25 in the data, which is 3.15 cells/s at Faster.
- **Implement as:** pick a cell size in pixels (≈ 32 px per cell works for emoji at 24 px). Store stats in cells and cells/s at Faster, then convert to the 60 Hz tick: `per_tick = per_sec / 60`.

## 1. Selection

### 1.1 Box selection rule
- SC2 selects a unit if the drag rectangle **overlaps the unit's selection shape** (its selection circle, which is about the size of the unit's radius). The box does not have to contain the unit's centre. Brushing the edge of a Marine's circle selects it **[play]**. The test runs in screen space against the unit's on-screen selection circle (projected ellipse), so tall air units are hit where they are drawn.
- A drag shorter than a few pixels counts as a click.
- When you release the box, everything in it is selected at once ([S2 editor: selection events](https://s2editor-guides.readthedocs.io/New_Tutorials/03_Trigger_Editor/048_Unit_Selection_Events/)).
- Filters, applied in order **[play]** ([Liquipedia Micro](https://liquipedia.net/starcraft2/Micro_(StarCraft))):
  1. Only your own units. Enemy and neutral units are box-selected only if nothing of yours is in the box, and then only one of them.
  2. If any non-structure unit is in the box, structures are dropped. Buildings are not box-added. Workers do count as units, so a box over army and workers takes both.
  3. Optional settings can drop workers and drop units already in a control group; these are off by default.
- **Implement as:** `circle_intersects_rect(unit.pos, unit.sel_radius, box)`, with `sel_radius ≈ radius * 1.0–1.2`. Keep own units only. Drop structures if any mobile unit hits. Treat a drag under 4 px as a click.

### 1.2 Click selection
- A click picks the unit whose selection shape is under the cursor.
- With overlaps, the unit drawn on top wins: air above ground, then the closest centre **[play]**.
- A click on empty ground keeps the current selection; a click alone never deselects.
- **Implement as:** among circles containing the point, pick the one with the highest draw layer, then the smallest `dist / radius`.

### 1.3 Modifiers [guide] [play]
| Input | Effect |
|---|---|
| Shift+click unit | Toggle that unit in or out of the selection |
| Shift+drag | Add the boxed units. Never removes |
| Ctrl+click, or double-click | Select all of your units of that type **visible on screen** |
| Ctrl+Shift+click | Add all of that type on screen to the selection |
| Click a portrait in the selection panel | Select only that unit |
| Shift+click portrait | Remove that unit |
| Ctrl+click portrait | Keep only that type |
| Ctrl+Shift+click portrait | Remove that type |
- "Same type" means the same unit type, so a sieged and an unsieged tank count as different types.
- **Max selection:** 500 units in Legacy of the Void (Wings of Liberty and Heart of the Swarm allowed 255). The wireframe shows 24 per page, 8×3, with page tabs **[play]**.
- **Implement as:** "type" is `def id`. "On screen" is the camera rect inflated by each unit's radius.

### 1.4 Subgroups (Tab)
- The selection is sorted by a per-type subgroup priority, with heroes and casters first.
- One subgroup is **active**: the command card shows its abilities and Tab cycles to the next one. Move, attack, stop, hold and patrol still go to every selected unit. Ability hotkeys go only to the active subgroup.
- **Implement as:** keep `selection` sorted by `(priority, type)` and store `active_type`.

### 1.5 Control groups [guide] [play]
- 10 groups, 1–0.
- **Ctrl+N** sets the group to the current selection.
- **Shift+N** adds the selection to the group.
- **N** recalls the group as the selection.
- Pressing **N twice within about 0.3–0.5 s** centres the camera on the group.
- **Alt+N** (Ctrl+Alt+N, or Shift+Alt+N to add) "steals": it removes the units from every other group first.
- A unit can be in several groups at once. Dead units drop out of every group.
- **F2** selects the whole army: all mobile non-worker units, with an option to skip units that are in a control group or on hold. **F1** cycles idle workers.
- **Implement as:** `groups: Array[Array[int]]` of unit ids, pruned on death. Recall builds the selection; a double tap pans the camera to the group's centroid.

## 2. Commands

### 2.1 Core orders [guide]
- **Move** (M, or right-click on ground): walks to the point and **ignores enemies even when attacked**. Stops only on arrival, on a blocking obstacle, or on a new order.
- **Smart** (right-click):
  - On an enemy: attack that unit.
  - On an ally or own unit: **follow** it, keeping about 1 cell behind and never attacking.
  - On ground: move.
  - Missing the enemy and clicking ground gives a plain Move. That is a classic misclick.
- **Attack unit** (A then click a unit, or right-click an enemy): chase and attack that target until it dies or a new order comes. When the target dies, **the unit stops and goes idle**; it does not keep fighting.
- **Attack-move** (A then click ground): walk to the point and engage anything it can attack along the way. After a kill it takes the next nearest target and does not chase a single fleeing unit forever. It ignores enemies it cannot hit. When it arrives it goes idle.
- **Stop** (S): clear the whole queue and go idle. An idle unit auto-acquires targets in range and **chases things that attack it**.
- **Hold Position** (H): never move to engage. It fires only at targets inside its own weapon range and never chases. It is also not pushed (see 4.3).
- **Patrol** (P): loop between where the unit stood when ordered and the point, attack-moving on both legs. After a fight it returns to the route. It autocasts active autocast abilities.
- **Implement as:** each unit has `order_queue: Array[Order]`, where an Order is `{kind: MOVE|ATTACK_MOVE|ATTACK_UNIT|FOLLOW|HOLD|PATROL|STOP|CAST, pos, target_id, ability}`. A new order without Shift clears the queue first.

### 2.2 Shift-queue [guide]
- Holding Shift **appends** an order instead of replacing the queue.
- Most orders queue: move, attack, attack-move, patrol, hold, stop, abilities, load and unload. Queueing Hold or Stop makes the unit settle there after the earlier legs.
- The queue has a hard limit, and the game shows "command queue full" when it is reached. I believe the limit is 32 **[play]**.
- Shift+A-click on enemy units queues focus fire. The unit attacks the first target, then the next, and skips any target already dead.
- **Waypoint display:** only while the unit is selected. Lines are drawn from the unit to each queued point, with a small marker at each point. The colour shows the command: green for move, red for attack or attack-move, yellow for patrol, and blue or teal for abilities **[play]**. Release Shift and the lines stay visible as long as the unit is selected.
- Click feedback: a short green (move) or red (attack) marker animates at the clicked point for about 0.5 s. When you click a unit, its selection circle flashes instead.
- **Implement as:** append to the queue. Draw solid lines per the colour table. Pop a leg when it finishes. The repo uses solid lines only, so no dashes.

### 2.3 Spells and smart-cast [play]
- **Smart-cast:** when several selected units have the ability, pressing it and clicking a target makes **one** caster cast it. That caster is the closest able unit with enough energy and the ability off cooldown. Press it again for the next caster.
- **Rapid fire:** hold the hotkey and keep clicking, and each click uses another caster.
- **Shift-queued casts** are each given to a different caster (for example, several Storms from several Templar).
- **Instant self-abilities** such as Stim, Siege Mode, Burrow and Cloak apply to **all** selected units of that type at once.
- **Quick cast** (an option): the spell fires at the cursor when the key is pressed, with no click needed. **Normal cast** shows a targeting cursor and then needs a click. **Self-cast** abilities fire straight away in both modes.
- **Ctrl:** with abilities flagged "all units cast", Ctrl+ability makes every unit cast it. Blink is all-units by default.
- **Implement as:** `cast(ability, target)` picks the selected unit with the lowest `dist(target)` among those that can cast it. Self-buffs go to all of them.

## 3. Movement

### 3.1 Speed, acceleration, turning [data]
| Unit | Speed (Normal) | Accel | Turn rate (°/s) | Radius |
|---|---|---|---|---|
| Marine | 2.25 | 1000 | 999.84 | 0.375 |
| Zealot | 2.25 | 1000 | 999.84 | 0.5 |
| Zergling | 2.95 | 1000 | 999.84 | 0.375 |
| Siege Tank | 2.25 | 1000 | 360 | 0.875 |
| Thor | 1.875 | 1000 | 360 | 1.0 |
| Probe | 2.81 | **2.5** | 999.84 | 0.375 |
| Medivac (air) | 2.5 | **2.25** | 999.84 | 0.75 |
| Mutalisk (air) | 4.0 | **3.5** | 1499.94 | 0.5 |

Sources: s2protocol BalanceData [Marine](https://docs.rs/crate/s2protocol/3.5.3/source/assets/BalanceData/95248/Marine.json), [Zealot](https://docs.rs/crate/s2protocol/3.5.3/source/assets/BalanceData/95248/Zealot.json), [Zergling](https://docs.rs/crate/s2protocol/3.5.3/source/assets/BalanceData/95248/Zergling.json), [SiegeTank](https://docs.rs/crate/s2protocol/3.5.3/source/assets/BalanceData/95248/SiegeTank.json), [Thor](https://docs.rs/crate/s2protocol/3.5.3/source/assets/BalanceData/95248/Thor.json), [Probe](https://docs.rs/crate/s2protocol/3.5.3/source/assets/BalanceData/95248/Probe.json), [Medivac](https://docs.rs/crate/s2protocol/3.5.3/source/assets/BalanceData/95248/Medivac.json), [Mutalisk](https://docs.rs/crate/s2protocol/3.5.3/source/assets/BalanceData/95248/Mutalisk.json). Hive Workshop's [Data Editor Theory](https://wiki.hiveworkshop.com/index.php/Data_Editor_Theory) also says 1000 is the stock acceleration.

- **Acceleration 1000 means instant.** Ground combat units reach full speed in one game loop and stop dead on arrival. This is a big part of SC2's snappy feel compared with Brood War.
- **Slow acceleration** is kept for workers (2.5 cells/s²: the "worker acceleration" behind mineral boosting) and air units (2.25–3.5). Air units glide in and overshoot a little.
- **Deceleration** is exported as 0, which means the field is unset. Ground units stop instantly, and air units ease to a stop over roughly speed/accel seconds **[play]**.
- **Turn rate 999.84°/s means effectively instant.** That is about 62.5° per loop at Normal, so a 180° turn takes about 3 loops (≈0.13 s real at Faster).
  - Units can start moving before they finish turning. Movement direction and facing are separate: the unit moves along its path at once while the model swings round.
  - So "front-line units turning to retreat" has no real delay for Marines, Zealots or Zerglings. The micro delay comes from weapon cooldown and damage point (5.3), not from turning.
  - Tanks and Thors turn at 360°/s, so a full about-face takes 0.5 s at Normal (≈0.36 s real).
- **Lateral acceleration** (an editor field) sets the turning arc at full speed: higher values give tighter arcs ([Hive: unit turning mechanics](https://www.hiveworkshop.com/threads/unit-turning-mechanics.300224)). Stock melee units effectively turn on the spot.
- **Implement as:**
  - Each unit has `speed`, `accel` (default "instant"), `turn_rate` in deg/s (default 1000, 360 for heavy units), and a `facing` angle separate from its velocity.
  - Velocity is steered toward `desired_dir * speed`. Ground units jump straight to it; air and workers lerp with `accel`.
  - Facing rotates toward the velocity (or toward the target while attacking) at `turn_rate`.

### 3.2 Weapon facing arc [play]
- A unit must face within its weapon's **Arc** of the target before the attack starts. Most weapons use an arc of a few to about 15 degrees.
- With 1000°/s turning this check almost never shows. It does show on slow turners: the Thor, and the Tank body (the tank's turret turns on its own). Its Siege Mode turret aims independently.
- Very few units can fire while moving: the Phoenix, the Thor's air weapon, and some campaign heroes. They have the "allow movement" weapon flag. The Mutalisk only seems to fire while moving because its damage point is 0.
- **Implement as:** `can_fire = abs(angle_diff(facing, dir_to_target)) <= arc`, with `arc = 15°`. Units without a turret must stop to attack, unless flagged `fires_on_move`.

### 3.3 Group movement ("magic box", formation) [community] [play]
- When a group gets a move or attack-move order, SC2 decides per group:
  - **Target outside the group's bounding area:** units keep their **relative offsets**. Each unit goes to `click + (unit.pos - group_center)` and the formation is preserved.
  - **Target inside the bounding area**, or units too spread out: everyone goes to the **same point** and they **clump** into a ball, with collision spreading them. ([Liquipedia Magic Boxes (BW)](https://liquipedia.net/starcraft/Magic_Boxes); SC2 exposes the size as Gameplay Data "Mixed Formation Diameter" ([sc2mapster](https://www.sc2mapster.com/forums/development/data/161890-make-units-not-clump-up)).)
  - Players use this to "pre-split": click inside the box to clump, or far away to keep spacing. Even so, an A-move into a fight clumps units again as they converge on targets.
- **Outlier rule:** units far from the main cluster do not get an offset. They path straight to the click point.
- **Speed matching:** SC2 has **no** formation speed-matching. Each unit moves at its own speed, so Zerglings run ahead of Ultralisks. This "deathball arriving in waves" feel is part of SC2.
- **Clumping on arrival:** units with a shared destination treat it as reached once they touch an arrived ally near the point (an arrival radius that grows with the group). They stop there instead of shoving forever, which settles the ball fast.
- **Implement as:**
  1. Compute `center` and bounds of the selected units, after dropping outliers more than about 8 cells from the median.
  2. If the target is outside the bounds inflated by 1 cell and the bounds' diameter is ≤ about 10 cells, give each unit `target + offset`.
  3. Otherwise give all of them `target`.
  4. A unit counts as arrived when it is within `radius` of its goal, or touching an arrived ally whose goal is within about 2 cells of its own.

## 4. Collision and separation

### 4.1 Shapes
- Every unit is a circle of radius `r` **[data]**: 0.375 small, 0.5 Zealot, 0.75 Stalker or Medivac, 0.875 Tank, 1.0 Thor.
- Ground collides with ground. Air collides only with air, using a soft separation (air units drift apart rather than hard-collide). Ground ignores air.
- Structures are footprint grids that block ground pathing completely.
- **Implement as:** resolve circle–circle overlap per tick within the same layer, and treat structures and walls as static.

### 4.2 Pushing (who moves whom) [play] ([Liquipedia Micro](https://liquipedia.net/starcraft2/Micro_(StarCraft)), [Liquipedia bugs](https://liquipedia.net/starcraft/Bugs))
- A **moving** unit **pushes idle or stopped allied units** out of its way. The idle ally is displaced sideways and stays where it was pushed; it does not walk back.
- This lets a unit at the front of an army walk to the back **through** its own clump. The idle units shuffle aside along its path and it barely slows down.
- Two **moving** allies resolve overlap symmetrically, sliding past each other with slight jostling. There is no hard stop. Where a moving unit is truly blocked, it waits briefly and then re-paths. In SC2 a jammed unit sometimes stalls a moment ([sc2mapster thread](https://www.sc2mapster.com/forums/development/data/187903-unit-bumps-into-oncoming-unit-making-it-stop)).
- **Push priority:** each unit has a push weight. A unit with lower priority yields to a unit with higher priority.
  - Workers yield to everything and ghost through each other while mining.
  - Massive units such as the Thor and Ultralisk push small units and are hard to push.
  - Attacking units are pushed less readily than idle ones. They resist pushes while in their attack swing.
- **Enemies never push each other.** An enemy is a solid wall: a unit blocked by enemies stops or paths around them. This is why a ball of Zerglings can **surround** and trap a unit, and why a body-blocked ramp holds.
- **Implement as:** for each overlapping pair in the same layer:
  - Compute the overlap depth.
  - Share the correction by mobility weight: `hold`, `siege` and `burrowed` have weight 0 (immovable); an enemy pair also has weight 0, so neither gives; otherwise idle 1.0, attacking 0.3, moving 0.15, and massive units ×0.3.
  - Split the correction in inverse proportion to the weights, so a unit with weight 0 never moves.
  - If both weights are 0, nobody moves and the movers' steering goes around.

### 4.3 Hold Position and other immovable states
- Units on **Hold Position cannot be pushed by allies** **[play]**. Allies path around them, which is the basis of the hold-position wall at a choke. A Medic that cannot be pushed is a known Brood War case ([SDA glitches](https://kb.speeddemosarchive.com/StarCraft/Game_Mechanics_and_Glitches)).
- Enemies cannot push them either, because enemies never push anyone.
- Sieged Tanks, burrowed units and stasis targets are also immovable.
- A **Stop** order does **not** grant this: stopped units are idle and get pushed.
- **Implement as:** weight 0 for `HOLD`. The view should show held units clearly, for example with a small hold icon in their ring.

### 4.4 Melee surround [play]
- A melee unit with range 0.1 (Zealot, Zergling [data]) attacking a target paths to the target's edge. When its approach is blocked by allies already in contact, it **slides around the ring** of allies toward a free arc until it touches the target.
- A-moving Zerglings into a lone unit therefore wrap around it. A Zerg player will "surround" by moving past the enemy first and then A-clicking.
- Units that cannot reach any free spot wait behind the ring. They are then pushed along by later arrivals, because they are idle or attack-moving allies.
- **Implement as:** the melee target point is the point on the ring of radius `target.r + self.r + range` nearest to self that is not occupied by an ally. Re-pick it every 6–10 ticks. Use the separation weights above so latecomers spread out along the ring.

## 5. Combat feel

### 5.1 Acquisition and chasing [guide] [play]
- Idle, attack-move and patrol units auto-acquire enemies inside their **scan range**. Scan range is about the weapon range or a little more, with a floor of roughly 5 cells for short-range units, so melee units notice enemies about 5 cells out.
- They also acquire **any unit that hits them**, even from outside that range.
- **Idle and Stop:** the unit engages, chases attackers, and does **not** walk back afterwards. There is no creep-style leash; it stays where the fight ended.
- **Hold:** acquires only within weapon range and never moves.
- **Move:** acquires nothing.
- **Attack-move:** after each target dies, it re-acquires from where it stands, then resumes the leg toward the point.
- **Implement as:** `scan = max(range + 0.5, 5.0)` cells. Hold uses `range`. A retaliation target is set on damage taken.

### 5.2 Target priority [play]
- Each target has a **priority**. Units pick the highest priority among valid targets in scan range, then the closest.
- Typical values: combat units and workers 20; harmless units such as Overlords, Observers, larva and eggs 10 or lower; structures 11, or 19–20 for defensive structures.
- A threat that can hit back is preferred over a harmless one with the same priority.
- The unit keeps its current target while that target stays valid and in range, so it does not flicker between targets.
- **Implement as:** `score = priority*1000 - dist`, keeping the target until it dies or leaves `scan + 1`.

### 5.3 Attack timing: damage point, cooldown, backswing [community] [data]
- An attack has three parts:
  1. **Damage point:** the windup before the shot fires or the blow lands.
  2. **Cooldown:** the "period": Marine 0.861, Zealot 1.2 (2 hits), Zergling 0.696, Tank 1.04, at Normal speed **[data]**.
  3. **Backswing:** animation only.
- The unit can accept a move order **after the damage point**. Moving during the rest of the cooldown costs no DPS. That is **stutter step** ([sc2mapster](https://www.sc2mapster.com/forums/development/data/156974-how-does-stutter-step-work)).
- Damage points are small. The Mutalisk is 0 and the Ultralisk is the largest at 0.3332; most units sit between 0 and 0.2 ([TL: damage point](https://tl.net/forum/starcraft-2/481523-the-effects-of-damage-point-on-unit-interaction)). A move order during the damage point **cancels the attack**, and the cooldown does not start.
- The cooldown keeps ticking while the unit moves. Its next attack is ready the moment it is back in range if the cooldown has expired.
- Instant-hit weapons: Marine, Tank, Zealot and other melee. Projectile weapons (Stalker, Mutalisk, Hydralisk spines) do their damage on impact, and the projectile **keeps homing** even if the shooter dies or moves.
- **Implement as:**
  - A `cooldown` that counts down always.
  - An `attack_phase` that starts when the unit is in range, facing, and its cooldown is 0, and lasts `damage_point` ticks.
  - At the end of that phase, deal damage or spawn a projectile and set `cooldown = period`.
  - Any player move order during the phase aborts it. Any move order after it is free.

### 5.4 Stopping to fire
- Ground units without "allow movement" **stop to shoot**. In an attack-move they halt when in range and resume once there is no target.
- With 1000 acceleration they stop and start instantly, so stutter step and kiting are crisp.
- **Implement as:** a unit with a target in range sets its velocity to 0, unless it is flagged `fires_on_move`.

## 6. Camera and UI essentials

- **Edge pan:** the camera scrolls when the cursor is within a few pixels of the window edge. Scroll speed is an option.
- **Pan:** middle-mouse drag pans, and so do arrow keys.
- **Minimap:** click it to jump the camera there. Right-click it to issue a smart order to that spot. The selection keeps its orders.
- **Camera hotkeys:**
  - F5–F8 recall saved camera spots (Ctrl+F5–F8 saves them).
  - Backspace cycles bases.
  - Space jumps to the last alert, and repeated presses go back through up to 8 alerts [guide].
  - Double-tapping a control group centres the camera on it.
- **Alerts:** "your units are under attack" pings on the minimap and plays a sound. It is throttled to about once per 15–20 s per area.
- **Health bars:** shown when units are damaged or always, by option. Alt shows them all [guide].
- **Implement as:** this repo already has WASD, drag panning and wheel zoom. Add edge pan (≤ 8 px margin), control-group double-tap centring, a small minimap and alert pings. Keep it minimal per CLAUDE.md.

## 7. Feel checklist (top 12, most impact first)

1. **Instant acceleration and near-instant turning for ground units** (accel = instant, turn ≈ 1000°/s), with facing decoupled from velocity. Only heavy units turn slowly (360°/s).
2. **Pushing by state:** movers push idle allies aside, Hold Position and sieged units are immovable, and **enemies never push**. This one rule produces walls, surrounds, and walking through your own army.
3. **Attack-move semantics:** acquire within scan range, fight, re-acquire, then continue to the point. Move ignores everything. Attacking a unit stops the attacker when the target dies.
4. **Damage point plus a cooldown that ticks while moving**, with move orders free after the damage point. This is what makes stutter step and kiting work.
5. **Box selection by circle-overlap** (touching selects), own units only, structures dropped. Shift toggles or adds; Ctrl or double-click selects that type on screen.
6. **Shift-queue** for move, attack-move, patrol, hold and casts, with waypoint lines coloured by command, drawn while selected.
7. **Magic box:** keep offsets when the click is outside the group's bounds; converge and clump when it is inside. No speed matching.
8. **Melee surround:** melee units pick a free point on the contact ring and slide around allies.
9. **Arrival settling:** a unit is done when it touches an arrived ally near the shared goal, so balls settle instead of jittering.
10. **Control groups:** Ctrl/Shift/N, double-tap to centre, steal with Alt, plus F2 for the whole army.
11. **Smart-cast:** one caster per press (the closest able unit), rapid fire on repeated clicks, and self-buffs on all selected units.
12. **Click and command feedback:** a green or red ground marker for about 0.5 s, a target-circle flash, and an attack ping. That is cheap to add and important for responsiveness.

Other sources consulted: [Blizzard forum: Reposition command proposal](https://us.forums.blizzard.com/en/sc2/t/new-move-command-reposition/16303) (confirms movement always re-clumps); [Blizzard: Unit Positioning guide](https://news.blizzard.com/en-us/article/6640646/game-guide-unit-positioning) (concave, ball and surround); [gamedev.net on SC2 pathing](https://www.gamedev.net/topic/624135-does-starcraft2-use-navmesh-a-or-grid-a-for-pathfinding/) (navmesh, A* with funnel, flocking-style steering; unverified); James Anhalt's GDC 2011 SC2 tech talk (slides on GDC Vault, not retrievable).
