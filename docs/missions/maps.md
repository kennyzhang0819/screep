# Mission maps

A mission's land is one continuous landscape, as in StarCraft II's co-op: open ground, plateaus standing on it with cliffs between, ramps up, crags that split the paths, a river with a bridge and a ford, woods past the edge. It is drawn by a script, never by hand: `tools/maps/lantern_road.py` for the Lantern Road, on the engine in `tools/maps/terrain.py`.

```
python3 -I tools/maps/lantern_road.py [PICTURE.png]     # about 15 s; needs numpy, scipy, opencv and Pillow
```

It writes, and nothing here is edited by hand:

| File | Holds |
|---|---|
| `data/missions/maps/lantern_road.json` | the cells (`#` for what nobody walks on, else the height in quarters of a level: `0`, `4`, `8` are low, middle and high ground, the digits between are slopes), the rails as a line of points, and the decorations the game draws |
| `art/rich/maps/lantern_road.png` | the ground, with every decoration nobody can stand behind painted in |
| `..._mini.png` | the small map |
| `..._moves.png` | what moves: water, falls, the veins that glow at night (`view/shimmer.gd`) |

## How it works

1. **A height field**, one number per art pixel (16 to a tile). `lay()` raises it from shapes: `area` (walkable, at a level), `wild` (not walkable), `crag`, `ramp` (paved with kerbs, or bare earth), `span` (a bridge). Later shapes lie over earlier ones, so the open ground comes first and the plateaus stand on it.
2. **Everything visible follows from the heights** (`settle`): a step down toward us shows a face as tall as the drop, a step away only a lit rim, high ground throws a shadow to the right.
3. **So do the rules** (`cells`): a cell can be walked on when nearly all of it is level ground, no face covers it and no decoration stands on it; two cells with a step between them never both can. The picture and the rules cannot disagree.
4. **Materials** (`soil`): earth, dead grass, cinders, moss, rock, flagstones, blight. The colours are the ramps in `tools/pixel/rich/land.py`, shared with the decorations. Light and shade move a pixel along its ramp, half a step at a time.
5. **Paint** (`dress`): patches with ragged edges, strokes and marks, split rock on the cliffs, courses of stone where people built, stairs, rails, water.
6. **Decorations** (`furnish`): set pieces by hand, then trees, stones and grass by rule, kept off the rails, seams, gates and the base. `STANDS` says which cells each kind takes up. Their sheets are in `decor_land.py`, `decor_ruins.py` and `decor_works.py` ([../rich-style.md](../rich-style.md)).

The game side is `view/land.gd` (the picture, the decorations among the troops, the lamps that shine at night) and `_lay` in `sim/mission.gd`.

## High ground

`sim.height(p)` is the level at a point. Shooters and guns reach a tile farther (`UPHILL` in `sim/mission_defs.gd`) at whoever stands lower. Cliffs stop walkers, not shots or flyers.

## Changing the map

- Seams, beacons, docks, camps, gates and the base are in `data/missions/lantern_road.json`; the script reads them, so the ground under them fits. The rails and the shapes are at the top of the script.
- Run it, then `tests/mission_check.gd -- part=data`: every camp, gate, bonus and seam has to be reachable, the rails clear, and no two neighbouring cells more than a slope apart.
- `MISSION`'s own terms still hold: about 30 tiles of rail to the first beacon, 30 to the second, 55 to the third and 45 to the Wound, at 0.55 tiles a second.
