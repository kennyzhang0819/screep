# Big battles

Measured in the game's own loop on an M3 Pro, everyone fighting on one open field, with casters casting:

| Troops and zombies | Before | Now |
|---|---|---|
| 50 and 100 | 64 fps | 101 fps |
| 100 and 200 | 21 fps, at 86% speed | 55 fps |
| 150 and 300 | 16 fps, at 53% speed | 35 fps |
| 200 and 400 | 17 fps, at 28% speed | 22 fps, at full speed |

## Measuring

- `tools/perf.gd -- [troops] [zombies] [seconds]` times a tick phase by phase; with `view` (not headless) it times frames.
- It ends with a hash of where everybody is. A change that should only be faster must leave it the same, on several sizes.

## What keeps it fast

- **The rules run 30 times a second** (`TICK_HZ` in `sim/squad_defs.gd`), StarCraft II's about 22. The view draws bodies and shots between two ticks (`lag`, `stands()`), so nothing looks slower. Anything done every so many ticks is counted in ticks of a thirtieth.
- **Pushing and solid bodies** (`_collide`, `_solid`) work on flat arrays, not on the bodies' dictionaries, and look only at the cells around.
- **Walls** are only thought of near walls: `_tight` marks cells beside rock, `_no_rock` says at once whether the ground between two points is open, `_shut_by` remembers the closed cells round each.
- **Zombies looking for prey** go through `_prey_at`, and only those near enough to see anybody (`_prey_box`). Unseen troops are in `_unseen`.
- **Kits** tick only for the units they are for (docs/units/kits.md). `_born` keeps the traits asked most.
- **Drawing:** while a frame is drawn nothing moves, so places are worked out once (`_hold_still`). Shapes from `view/pix.gd` drawn often go on one sheet. Dust goes straight to the canvas. A zombie that only walks skips poses. Bodies out of sight are not drawn.

## Missions

A mission runs on a map of 96 by 96 cells, with about 230 sleepers standing on it. Measured in the game's loop on the same machine: 80 to 118 fps in the heaviest nights (118 units and 65 zombies; or 92 units and 209 zombies on the map). With the formation armies are twice as big: 56 fps with 182 troops and 134 zombies, a tick of 12 ms. That is why an army stops at 180 (`ARMY` in `sim/mission_defs.gd`). The fog is worked out five times a second, 1.1 ms each.

- The ground is one picture, painted beforehand. Only the lamps are drawn by the game, sorted among the troops.
- Bodies find their way with the engine's own A* (`AStarGrid2D`, 0.05 ms a path) and keep it (`lead` in `sim/mission.gd`); a flow field in script would take 75 ms for this map.
- Sleepers are left out of the pushing: they wake before anybody can touch them.
- `_collide` adds up only the rows of the map somebody is in.

## What is left

Past about 400 bodies drawing costs most: every body is some ten calls from script. Next would be one mesh for all bodies of a kind, or the inner loops in a native extension, which would need a build for each platform.
