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

`RustPaint` (`rust/gd/src/paint.rs`) draws the shadows, bodies, bars and drop lines of all units, and the glow of Blood Scent: the same canvas commands as the scripts give, in the same order, in the same canvas item, so nothing else had to change. On the server above, the fight of the two biggest towns of round 12, with what is below: the board from 16 to 2.5 ms on a desktop and from 20 to 4.5 in a browser, all that moves from 5.5 to 1.4 and from 6.6 to 3.

- `view/painter.gd` feeds it: what a kind is and wears, once; who is there, after every tick, straight from the fight in the library (`RustClash.show`), or from the dictionaries for a town; and in every frame what only the scripts know (who is thrown, lifted, charged, selected).
- **Whoever is special is a stop.** `next()` gives his id, `_go_on` in `view/mission_view.gd` has the script draw him, and the library goes on behind him. A stop costs what it always did, so special may be few, never all.
- **The scripts draw all of it** where there is no library, in the old style, in a fight they play themselves, and with `-- draw=scripts`. So a change to `_draw_unit`, `_draw_unit_floor`, `_draw_bars_of`, `Anim.clip` or `Anim.pose` has to be made in both.
- Blows go through `begin`, `stop` and `_wince` in `view/anim.gd`, which tell it. Nobody else may write to `_act` and `_hurt`.
- **One sheet for a fight** (`view/atlas.gd`): in its first frame all that both armies wear and the particles go on one texture, with a white spot for plain rectangles. Every change of texture is a draw call of its own, and there were 340 of them, now 80 to 190. Whoever joins later comes with his own sheet. Where the border of two art pixels falls on the middle of a pixel of the screen, another sheet may round to the other of the two.
- **Particles** are `RustSwarm` (`rust/gd/src/swarm.rs`), one for each side: `_part`, `dust` and `puffs` hand them over, and it moves and draws them. Its chances are its own. What units raise as they go (`_moving` in `view/flair.gd`) is `stir` in `paint.rs`: a change goes into both. A new kind of particle is a line in `KINDS` of `view/attacks.gd` and in `swarm.rs`; one that it does not know the scripts keep.
- **Lines, polygons, arcs and ellipses** of `view/pix.gd` are drawn by `RustBrush` (`brush.rs`) wherever a script asks for them.
- **Loops over all units, only for some of them**: what in `view/kits.gd` and `view/extras/` looks through the units in every frame asks `v.special()`. Those are the units of whom `Kits.special` says that such a loop may have something for them; the library says the same after a tick. A new kind, trait or field that such a loop looks for has to be named there (`NAMED`, `TRAITS`, `MARKS`), or it never shows.
- **What only the rules read is not written** into the dictionaries after a tick, nor how long ago a time ran out (`FOR_RULES`, `RUN_OUT` in `rust/gd/src/lib.rs`). `settle` writes it when the scripts take over a fight. If the view is to read one of these fields, take it out of the list.
- The HUD of a fight is drawn every other frame where a frame takes more than 8 ms of work (`_ui_may_wait`).
- **`tools/paint_check.gd` holds the two against each other**: it plays fights of shipped towns, draws every moment by both, and names those where one pixel differs, with the towns, a house in the hand, every kind of particle, and any setting, and names units that `special()` would leave out. It needs a screen (`xvfb-run`). With `one_sheet` it draws as the game does, and counts pixels that show their neighbour as ties.

## What is left

In rounds, of a frame of the heaviest fight in a browser (some 15 ms with a tick on the server above): 4.5 for the board, 3.5 for the renderer, 3 for what moves, 2 for a tick, most of that writing into the dictionaries, 2 for the HUD. The board is now effects, shots and zones that the scripts draw.

In a match and in the squad's code the scripts draw everybody: every body is some ten calls. `RustPaint` could do it there too, once `able()` in `view/painter.gd` knows enough of a fight that the scripts play.

## In a browser

Everything takes about 1.4 times as long as on the same machine without one, and copying from the library after a tick five times. Right after loading it is slower still, until the browser has compiled what is used most (docs/web.md).

- **Most units only walk, stand or aim**: three in four go through `_draw_plain` in `view/squad_view.gd`, which does not ask for all that they are not doing. A new thing that changes how a unit is drawn has to be a condition in `_plain`, or those never show it.
- **What a kind never has is asked once** and kept per kind (`_has_floor`, `_stirs` in `view/kits.gd`, `_own_colour` in `view/extras/late.gd`, `_may` in `finishers.gd`, `_way` in `view/flair.gd`). A new trait drawn there has to be named there.
- **Fewer particles where a frame takes too long**: `Attacks.fit` goes by the work of the last frame, between `FEW` and `CAP`.
- A change that should only be faster is held against pictures: `tools/rounds_perf.gd -- view rust shot=a.png` gives the same bytes for the same drawing.
