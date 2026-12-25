# Mission maps

A mission's land is stone decks at two heights over a dark void, joined by stairs and bridges. Floors and walls are laid from the very pieces of a squad run (`art/rich/fx/deck_*`, in the colours of `view/rich_floor.gd`), so both modes look like one game, and the floor is kept plain so that troops, buildings and fire are the only colour on screen. A script draws it, never a hand: `tools/maps/lantern_road.py` for the Lantern Road, on the engine in `tools/maps/terrain.py`.

```
python3 -I tools/maps/lantern_road.py [PICTURE.png]     # about 4 s; needs numpy, scipy, opencv and Pillow
```

It writes, and nothing here is edited by hand:

| File | Holds |
|---|---|
| `data/missions/maps/lantern_road.json` | the cells (`#` for what nobody walks on, else the height in quarters of a level: `0` is low ground, `4` high, the digits between are stairs), the rails as a line of points, the lamps, and the torches on the walls |
| `art/rich/maps/lantern_road.png` | the ground |
| `..._mini.png` | the small map |

## What to keep to

- **Room to build.** Only level floor in the light takes a building, never stairs or the 1.7 tiles beside the rails. Home has to hold some thirty miners, ten houses and four halls (about 130 cells) with ways through.
- **One way up.** Every stairs is the same flight (`stairs`): one level, five tiles long, facing us, a low wall down each side with a post at both ends and a lamp at the foot. Only the width differs. Where a map needs another way up, move the deck, not the stairs: a deck is entered from its south side.
- **Nothing at odd angles.** Rails run at 0, 30, 45, 60 or 90 degrees, the slopes pixels draw cleanly (`TURNS`), and turn a corner the same way every time (`rails_through`). Decks have corners on whole tiles and sides that run straight or at 45 degrees (`poly` refuses any other). Stops have eight sides.
- **What is dark cannot be walked on.** Everything else can. No rocks, trees or props to walk round.
- **Gold edges** stand over lower ground: a shooter there reaches a tile farther at whoever is below (`UPHILL` in `sim/mission_defs.gd`). Edges over the void are grey.
- **Purple plates** are where the dead come up, thicker toward the Wound.
- **New detail** has to earn its place by telling the player something. An earlier map had grass, cliffs, water and 70 kinds of scenery, and looked cheap and uneven for it. The one after it had stairs in four directions and five sizes, and rails that curved freely, and looked no better.

## How it works

1. **A height field**, one number per art pixel (16 to a tile). `lay()` puts `deck`, `pit`, `stairs` and `span` (a bridge) on it; later shapes lie over earlier ones.
2. **Everything visible follows from the heights** (`settle`): a step down toward us shows a wall as tall as the drop, lost in the dark over the void; high ground throws a shadow to the right.
3. **So do the rules** (`cells`): a cell can be walked on when most of it is deck or stairs and no wall covers it; two cells with a step between them never both can. The picture and the rules cannot disagree.
4. **Paint** lays plates, kerbs, walls, stairs, light, stops and rails (`Pieces` reads the squad run's sheets).

The game side is `view/land.gd` (the picture, the lamps among the troops, and what shines at night), `view/night.gd` (the dark, five flat steps round every light) and `_lay` in `sim/mission.gd`.

## Changing the map

- Beacons, docks, camps, gates, the base and its first miners are in `data/missions/lantern_road.json`. The rails' corners and the shapes are at the top of the script.
- Run it, then `tests/mission_check.gd -- part=data`: every camp, gate and bonus has to be reachable, the rails clear and snapped, and no two neighbouring cells more than a step apart.
- The mission's own terms still hold: about 30 tiles of rail to the first beacon, 30 to the second, 60 to the third and 35 to the Wound, at 0.55 tiles a second.
