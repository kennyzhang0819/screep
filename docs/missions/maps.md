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
