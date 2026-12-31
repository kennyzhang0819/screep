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

`tools/maps/arenas.py` paints the pictures of one ground of 42 by 27 cells, and writes that ground (`data/missions/maps/arena.json`). A round takes the next one (`view/arena.gd`), and `view/ambience.gd` draws it and what lives on it. They are only looks: nothing in the sim knows which it is.

```
python3 -I tools/maps/arenas.py [name...]     # some five seconds each; needs numpy, scipy and Pillow
python3 -I tools/maps/ambience.py             # the noise and the small drifting things, for all of them
```

| File in `art/rich/maps/` | Holds |
|---|---|
| `arena_<name>.png` | the ground, and what is painted on it for good; the beach leaves its sea open |
| `arena_<name>_things.png`, `.json` | trees, bushes, stones: each card once, and where they stand, the farthest north first |
| `arena_strand_sea.png` | how far the shore and the rocks are, how deep it is and how the swell bends |
| `arena_inferno_lava.png` | how far it is to the bank of the lava |
| `noise.png` | the tile of noise that wind, waves and fog go by |
| `drift.png` | leaves, a gull, sand: a line for each, a cell for each frame |

If the plots move (`EDGE`, `COLS`, `PLOT` in `sim/rounds_defs.gd`), change `W` in the script and run it; `tests/rounds_check.gd` holds the two against each other. Nothing on the floor marks where the plots end.

| Arena | Behind | Floor | Outside |
|---|---|---|---|
| `grove` | oaks | trodden earth, grass, a ring of old stones | the same wood, on every side |
| `snow` | firs under snow | frozen earth, drifts, a frozen pond | the same |
| `autumn` | birches in red and orange | earth, fallen leaves, the stump of a giant tree | the same |
| `strand` | a row of sea stones and reed, then a strip of sand and the surf | wet sand, dry sand creeping in, a few tide pools, a sunk anchor | the sea, with rocks |
| `desert` | a row of thorn bushes and pale stones | packed earth, cracked in places, sand creeping in, a dried-up water hole | low dunes |
| `inferno` | a row of short basalt columns, a few embers in their seams | basalt, its joints bare in places, ash creeping in, a cold seal over an old vent | black rock behind and in front, slow lava at the sides and corners |

They come in turn. **The field is a clean rectangle in all of them**: one straight, low row closes it in, as wide as the hedges of the woods, with round stones in the corners. Only what creeps in over the floor from there is irregular, everywhere by the same amount (`clearing` in `arenas.py`, `border` and `creep` in `relief.py`). What stands in the row and what lies beyond it is each arena's own. **And each is calm**: one idea, two or three muted colours, nothing round the floor that is louder than the units. A lava field and a geode were taken out for that (`inferno` keeps its lava to the sides, dark red to dull orange, never yellow: units and fire are lighter); so were a wreck and a lighthouse, which were drawn from the side. To keep to: units must stand out, so floors are dark and pale of colour; the same room for both sides; no prop where somebody can walk (only the four corner cells are closed). **A new one** is an entry in `THEMES`, a file `tools/maps/arena_<name>.py` with `paint(a)`, which fills `a.img` (the picture) and calls `a.plant` for what stands on it, and its name, colours, wind and drifting things in `view/arena.gd`. Nothing is placed by a fixed number: go by `a.x0` to `a.y1` (the floor), `a.cx` and `a.cy`, so that it holds for land of another size. `a.keep` are colours of small things which the picture's 256 must have. **One viewpoint:** all is seen from above and from the south, as the units are. A tree is a crown over a short piece of trunk, stands on ground that runs on out of the clearing, and hides what is north of it; never a row of trunks from the side. The three clearings share their steps: another one is an entry in `WOODS`, with its colours and the names of what it grows (`tree`), lies in the middle (`heart`) and covers the edges (`litter`).

## What moves, and the fog

Round each floor is a belt of scenery, and past it the land goes under a sea of clouds. So an arena is a place, not a tile that repeats, and there is no edge for a window of any shape. The camera stays by the land: the middle of the free part of the screen stays on it (`_pan_limits` in `view/rounds_view.gd`), and it zooms out to x0.3.

| Arena | Moves |
|---|---|
| `strand` | waves that roll in, break, run up the sand and draw back; wet sand that dries; swell and glitter farther out, foam at the rocks, now and then the shadow of a gull; the reed stirs |
| `grove` | gusts through trees and bushes, fireflies, a few leaves |
| `autumn` | the same gusts, and leaves that fall and lie for a while |
| `snow` | firs in the gusts, light snow, a puff of it off a branch |
| `desert` | thorn bushes that tremble, sand blown low, seldom a small dust devil |
| `inferno` | the crust of the lava creeps, its seams glow and fade, a row of it stands aside in the heat; embers rise, seldom |

- **Five shaders** in `view/shaders/` do it: `sea`, `lava`, `things` (what stands and sways), `drift` (what flies) and `fog`. All is put up once, as one mesh or quad each. The script only tells them the time, ten times a second, and where the camera looks. Nothing in GDScript grows with the number of trees.
- **Whole art pixels.** Trees go aside row by row, the top farthest, two or three art pixels in a gust; nothing is turned, stretched or blurred.
- **Outside the floor.** Only thin snow falls over it, under the units. All of it lies under units, bars and shots.
- **The fog** begins `LOW.x` art pixels from the floor and is shut at `SHUT` (`view/ambience.gd`). The picture has to go on that far; `tests/rounds_check.gd` compares them. It is two banks, the upper one with gaps and a little slower than the land when the view moves. Its colours and its wind are each arena's own (`FOG`, `WIND` in `view/arena.gd`): muted, and no lighter than needed.
- **A heavy blow** (`HEAVY`) shakes the nearest trees for a moment, at most once in four seconds.
- **It stands still** with the setting Living maps off, with Interface motion on Reduced and under the pause menu. The fog stays, as a picture.
- To judge it: `tools/ambience_shot.gd` films any arena, window and zoom; with `magenta=1` whatever the fog leaves open at the edge is magenta.

## Ground with heights

`strand` and `desert` are painted on heights (`tools/maps/relief.py`): a `Field` is the ground of one picture, `z` in art pixels, and `look` finds which point of it every art pixel shows, seen from above and from the south as all else is. From that come the steep sides (`face`, and `turn`, toward the light or away from it), the edges (`lip`, `foot`, `edge`) and the shade (`shadow`).

- **`Field.wild`** is 0 at the land and 1 from `KEEP` art pixels on: mix in by it what must not come near the floor.
- **South of the floor nothing may stand higher than it is far off** (`Field.clear`), or it hides units.
- What stands on the ground is a `Card`, put there by `stand`, which hides it behind whatever is higher and farther south; `put` does it for many. What is seen whole goes on the sheet of things, where it can sway, and the rest is painted.
