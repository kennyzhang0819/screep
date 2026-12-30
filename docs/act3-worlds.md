# Three worlds for act 3, turned down

Drawn as stills and never in the game. The owner liked none of them, and why is a hard rule for whatever comes next: **units never face the screen, they face to the side.** These are seen from the front, symmetrical, and emblems (masks, crowns, eyes, a cube) instead of bodies; several of the snow ones are also badly drawn.

Each world has three bosses (a pair, one whose parts must go first, one of three forms) and four small ones (curses, flies, stops shots from the front, a structure that shields).

| World | Pair | Parts | Three forms | Small ones |
|---|---|---|---|---|
| [Snow](images/later/act3-world-snow.png) | the Long Night and the Northern Light | the Empty Crown, five spires | the Sleeper | Cantor, Drift, Floe, Toll |
| [Inferno](images/later/act3-world-inferno.png) | the Taper and the Snuffer | the Carillon, four bells | the Coal | Wick, Flare, Damper, Brazier |
| [The void](images/later/act3-world-void.png), for either floor | the Shape and the Hole it left | the Watcher, four hands | the Cube | Beckon, Fold, Shutter, Needle |

The scripts are in `tools/pixel/rich/later/worlds/`: one per world, `brush.py` for what they are made of, and `python -I tools/pixel/rich/later/worlds/sheets.py snow inferno void` draws the sheets.
