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
- **Whoever hides** is looked for only by those near it (`_spots` in `sim/mission.gd`).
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

## Rounds: the first ten seconds of a late fight

Asked on 2026-12-28, with a full board of round 10 (111 units, a Canopy Ark, many flyers) against a big town of that round (137 units): why it stutters at the start and gets smooth as units die. Milliseconds of the scripts alone, without the renderer, while 160 or more are alive, on one core of a 2.1 GHz server (an M3 Pro or a usual desktop is about 2.2 times as fast), the least of several runs:

| | A tick | A frame without its ticks | Of it: bodies, bars and the rest of the board | Particles, dust, footfalls |
|---|---|---|---|---|
| Before the five tiers (b096a83) | 25.3 | 37.1 | 25.6 | 10.0 |
| With them (a739df0) | 25.9 | 37.6 | 25.9 | 10.1 |
| Now | 18.8 | 34.3 | 23.3 | 9.3 |
| Now, the fight run by `rust/`, as in the game (docs/rust.md) | 1.7 | 34.3 | | |

- **It is the number of units, and drawing them more than the fight.** A frame without its ticks takes 34 ms with 200 alive, 23 with 95, 14 with 60. A frame that is late by a little waits for the next refresh, so on a 60 Hz screen it is 30 fps, and then 60 all at once. By the estimate of 2.2 that is once some 75 units are left as it was, 90 with the scripts, and some 130 with the library.
- **The five tiers made nothing slower**: the same towns take the same time before and after. Auras `for` some kinds cost 0.2 ms, hiding the neighbours of an Ark 0.1. A shipped town of round 10 has 83 units (median), 82 before; the board above is one third over that.
- **The Canopy Ark did**, since it came into the pool on 2026-12-27: for each unit it hides, everybody of the other side was asked three times a tick whether he sees it. That was 7 ms of the 26, and more the better the Ark was used. Whom a hidden unit is near is now looked up in a list sorted along the land (`_spots` in `sim/mission.gd`).
- **At x2 and more** the sim may take 24 ms of a frame (`SIM_BUDGET`), so frames are late by design there and the game slower than asked.
- Loading pictures at the start of a fight is no part of it: 45 ms over the first eight seconds.

`tools/rounds_perf.gd` measures it, phase by phase, on this board or any two shipped towns; with `view` it draws, `view scripts` leaves out the renderer, `rust` has the library run the fight, and `shot=` keeps the last picture. Two versions that draw the same give the same PNG, to the byte.

## Units drawn by the library

`RustPaint` (`rust/gd/src/paint.rs`) draws the shadows, bodies, bars and drop lines of all units, and the glow of Blood Scent: the same canvas commands as the scripts give, in the same order, in the same canvas item, so nothing else had to change. On the server above, the fight of the two biggest towns of round 12: the board from 16 to 5 ms on a desktop, from 20 to 8 in a browser.

- `view/painter.gd` feeds it: what a kind is and wears, once; who is there, after every tick, straight from the fight in the library (`RustClash.show`), or from the dictionaries for a town; and in every frame what only the scripts know (who is thrown, lifted, charged, selected).
- **Whoever is special is a stop.** `next()` gives his id, `_go_on` in `view/mission_view.gd` has the script draw him, and the library goes on behind him. A stop costs what it always did, so special may be few, never all.
- **The scripts draw all of it** where there is no library, in the old style, in a fight they play themselves, and with `-- draw=scripts`. So a change to `_draw_unit`, `_draw_unit_floor`, `_draw_bars_of`, `Anim.clip` or `Anim.pose` has to be made in both.
- Blows go through `begin`, `stop` and `_wince` in `view/anim.gd`, which tell it. Nobody else may write to `_act` and `_hurt`.
- **`tools/paint_check.gd` holds the two against each other**: it plays fights of shipped towns, draws every moment by both, and names those where one pixel differs, with the towns, a house in the hand, and any setting. It needs a screen (`xvfb-run`).

## What is left

Past about 400 bodies drawing costs most: every body is some ten calls from script. Next would be one mesh for all bodies of a kind, or the inner loops in a native extension, which would need a build for each platform.

For rounds, in the order of what they give (measured on the same board and machine):

- **Dust moved and drawn by the library**, handed to the engine as one mesh: particles are 7 ms of a frame, up to 1200 a side, each a dictionary. Or by a shader that works out where each is from when and how it was thrown; then nothing is left of them but their birth. They lie between bodies and flyers in one canvas item, so the board has to be split in three first.

## In a browser

Everything takes about 1.4 times as long as on the same machine without one, and copying from the library after a tick five times. Right after loading it is slower still, until the browser has compiled what is used most (docs/web.md).

- **Most units only walk, stand or aim**: three in four go through `_draw_plain` in `view/squad_view.gd`, which does not ask for all that they are not doing. A new thing that changes how a unit is drawn has to be a condition in `_plain`, or those never show it.
- **What a kind never has is asked once** and kept per kind (`_has_floor`, `_stirs` in `view/kits.gd`, `_own_colour` in `view/extras/late.gd`, `_may` in `finishers.gd`, `_way` in `view/flair.gd`). A new trait drawn there has to be named there.
- **Fewer particles where a frame takes too long**: `Attacks.fit` goes by the work of the last frame, between `FEW` and `CAP`.
- A change that should only be faster is held against pictures: `tools/rounds_perf.gd -- view rust shot=a.png` gives the same bytes for the same drawing.
