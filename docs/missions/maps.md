# The land of a match

One stone deck over a dark void, straight from base to base. Its floor is laid from the very pieces of a squad run (`art/rich/fx/deck_*`, in the colours of `view/rich_floor.gd`), so both modes look like one game, and it is kept plain so that troops, buildings and fire are the only colour on screen. A script draws it, never a hand: `tools/maps/lane.py`, on the engine in `tools/maps/terrain.py`.

```
python3 -I tools/maps/lane.py [PICTURE.png]     # a second; needs numpy, scipy, opencv and Pillow
```

It writes, and nothing here is edited by hand:

| File | Holds |
|---|---|
| `data/missions/maps/lane.json` | the cells (`#` for what nobody walks on) |
| `art/rich/maps/lane.png` | the ground |
| `..._mini.png` | the small map |

`data/missions/lane.json` is written by hand: where the base, its first miners, its bunkers and the first troops stand, and how far a side builds (`line`), all for the left side. The right side is its mirror (`spot` in `sim/mission.gd`).

## What to keep to

- **The same from both sides.** `check_data` in `tests/mission_check.gd` reads every row backwards.
- **Room to build.** Some four hundred cells a side.
- **Nothing at odd angles, nothing that says nothing.** Edges are straight or at 45 degrees, and there are no props. Gold means a border.

`terrain.py` can also do decks at two heights, stairs, bridges, pits and rails, from the earlier missions. Nothing uses them now, and the sim no longer knows heights.

# The arenas of a round

`tools/maps/arenas.py` paints the pictures of one ground of 54 by 19 cells, and writes that ground (`data/missions/maps/arena.json`). A round takes the next one (`view/arena.gd`), which also draws what drifts through it. They are only looks: nothing in the sim knows which it is.

```
python3 -I tools/maps/arenas.py [name...]     # some five seconds each; needs numpy, scipy and Pillow
```

What is round an arena goes on for ever, for windows of any shape: besides the picture the script writes `arena_<name>_far.png`, which repeats after 1128 by 800 art pixels (`TREES` times `GAP`; `PW`, `PH` in `relief.py`), and paints the outer part of the picture from that very pattern, so its edge cannot be seen (`tests/rounds_check.gd` compares them). `view/land.gd` draws it as one repeating quad under the picture. The camera does not go on: the middle of the free part of the screen stays on the land (`_pan_limits` in `view/rounds_view.gd`), and it zooms out to x0.3.

The two lines on the floor (`FRONT`) are at the front of either side's plots: nobody sets up beyond them. If the plots move (`EDGE`, `COLS`, `PLOT` in `sim/rounds_defs.gd`), change `FRONT` and run the script; `tests/rounds_check.gd` compares them.

| Arena | Behind | Floor | Outside |
|---|---|---|---|
| `grove` | oaks | trodden earth, grass, a ring of old stones; the lines are toadstools | the same wood, on every side |
| `snow` | firs under snow | frozen earth, drifts, a frozen pond; the lines are ice crystals | the same |
| `autumn` | birches in red and orange | earth, fallen leaves, the stump of a giant tree; the lines are pumpkins | the same |
| `basalt` | columns like the pipes of an organ, lava falling between them | cooled lava, hexagons at its edge, a cold vent; the lines are brimstone | columns, down to a glowing lake |
| `strand` | a wrecked man-of-war, a lighthouse | wet sand, dry sand at its edge, tide pools, a sunk anchor; the lines are starfish | the sea, with rocks |
| `geode` | crystals, and bands of agate behind them | cracked dark stone, druse at its edge, a crystal sawn flat; the lines are cubes of fool's gold | rock with smaller geodes in it |

They come in turn, a wood and then one of the others. **Each has a shape of its own, not only colours**: the woods share theirs, no other two do. To keep to: units must stand out, so floors are dark and pale of colour; the same room for both sides; no prop where somebody can walk (only the four corner cells are closed). **A new one** is an entry in `THEMES`, a file `tools/maps/arena_<name>.py` with `paint(a)`, which fills `a.img` (the picture) and `a.far` (the tile), and its name, colour and motes in `view/arena.gd`. Nothing is placed by a fixed number: go by `a.x0` to `a.y1` (the floor), `a.cx`, `a.cy` and `a.front`, so that it holds for land of another size. `a.keep` are colours of small things which the picture's 256 must have. **One viewpoint:** all is seen from above and from the south, as the units are. A tree is a crown over a short piece of trunk, stands on ground that runs on out of the clearing, and hides what is north of it; never a row of trunks from the side. The three clearings share their steps: another one is an entry in `WOODS`, with its colours and the names of what it grows (`tree`), lies in the middle (`heart`), covers the edges (`litter`) and makes the lines (`mark`).

## Ground with heights

`basalt`, `strand` and `geode` are painted on heights (`tools/maps/relief.py`): a `Field` is the ground of one picture, `z` in art pixels, and `look` finds which point of it every art pixel shows, seen from above and from the south as all else is. From that come the steep sides (`face`, and `turn`, toward the light or away from it), the edges (`lip`, `foot`, `edge`) and the shade (`shadow`).

- **`Field.noise` and `cells` are the tile's own**, the same in both pictures, and what is near the land is mixed in by `Field.wild` (0 at the land, 1 from `KEEP` art pixels on). So the edge fits by itself, as long as nothing else depends on the place: a wave must fit 1128 or 800 a whole number of times.
- **South of the floor nothing may stand higher than it is far off** (`Field.clear`), or it hides units.
- What stands on the ground is a `Card`, put there by `stand`, which hides it behind whatever is higher and farther south. `beyond` repeats things with the tile.
