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

## Matches

A match runs two sims of the squad on a land of 168 by 19 cells, each with the other's bodies as stand-ins. With both armies full (80 against 80, all in view and fighting) a tick takes 10 ms, 25 at worst, and drawing a frame 12 ms. Ordinary matches take 2 to 5 ms a tick. That is why an army stops at 80 (`ARMY` in `sim/mission_defs.gd`).

- The ground is one picture, painted beforehand.
- Bodies find their way with the engine's own A* (`AStarGrid2D`) and keep it (`lead` in `sim/mission.gd`).
- Each side pushes only its own bodies apart; the other's count as resting (`_dozes`).
- The other side's bodies never move here (`bugs_walk` is false), so what stops them is not worked out, and those too far off to touch anybody of ours are left out of pushing (`_span`).
- A long line is looked at in stretches, and one with no tight cell in its box is clear at once (`_clear_line`).
- A change that should only be faster is proved with `tools/lab/lab.py same` (docs/balance-lab.md): it plays a varied set of fights on both versions and compares the state all along.
- Drawing goes from one side to the other for every body where they mix, so all that depends on whose they are is kept for each side (`PART` in `view/mission_view.gd`).

## What is left

Past about 400 bodies drawing costs most: every body is some ten calls from script. Next would be one mesh for all bodies of a kind, or the inner loops in a native extension, which would need a build for each platform.
