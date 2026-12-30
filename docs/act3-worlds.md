# Three worlds for act 3

Act 3 is snow or an inferno, and its enemies are no zombies. These are stills to choose from; none of it is in the game. Each world has three bosses (a pair, one whose parts must go first, one of three forms) and four small ones (curses, flies, stops shots from the front, a structure that shields).

| World | Pair | Parts | Three forms | Small ones |
|---|---|---|---|---|
| [Snow](images/act3-world-snow.png) | the Long Night and the Northern Light | the Empty Crown, five spires | the Sleeper | Cantor, Drift, Floe, Toll |
| [Inferno](images/act3-world-inferno.png) | the Taper and the Snuffer | the Carillon, four bells | the Coal | Wick, Flare, Damper, Brazier |
| [The void](images/act3-world-void.png), for either floor | the Shape and the Hole it left | the Watcher, four hands | the Cube | Beckon, Fold, Shutter, Needle |

The scripts are in `tools/pixel/rich/worlds/`: one per world, `brush.py` for what they are made of, and `python -I tools/pixel/rich/worlds/sheets.py snow inferno void` draws the sheets. What is dark there has a pale rim and what is pale a dark core, so that both floors carry it; keep that when one is made for the game.
