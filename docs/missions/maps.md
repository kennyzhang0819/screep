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

`tools/maps/arenas.py` paints four pictures of one ground of 46 by 15 cells, and writes that ground (`data/missions/maps/arena.json`). A round takes the next one (`view/arena.gd`), which also draws what drifts through it. They are only looks: nothing in the sim knows which it is.

```
python3 -I tools/maps/arenas.py [name...]     # four seconds each; needs numpy, scipy and Pillow
```

| Arena | Back wall | Floor | Outside |
|---|---|---|---|
| `nave` | stained glass and red banners | a worn red runner | the hull of a squad run |
| `cloister` | open arches under ivy | lawns and moss | a garden at night |
| `foundry` | furnaces, pipes and gauges | grates over embers | slag |
| `observatory` | blue glass and star banners | a brass chart of the sky, rime, ice | stars |

The floor is a squad run's plates, seals and marks, recoloured by the tones of each theme (`THEMES`). To keep to: units must stand out, so floors are dark and pale of colour; the same from both sides, so everything is laid with its mirror image; no prop where somebody can walk. **A new one** is an entry in `THEMES`, a method for its floor and one for its surroundings, and its name, colour and motes in `view/arena.gd`.
