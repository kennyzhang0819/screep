# Banners: the zombie run without a grid

An experiment on the branch `claude/banners`, to be played beside the game, which goes on with its grid. Start is [the zombie run](zombie-run.md) in which one drags groups of units about freely, each under a banner, after Warhammer. No grid, no merging, no levels. Versus is as it was, with the grid.

## How it goes

- **A group** is twice as many units as a house of the grid sends, in ranks and files, for the same 3 copper. Over it hangs a banner in the colour of its tier with who stands there; the enemy's are red. They are carried along and furled once the armies have met.
- **Dragging:** the banner or anybody of the group takes all of it along; the units trot after the pointer. It is held where it was taken. A thin line shows the field while one drags. Nobody gets over the middle or off the land.
- **Out of the shop** a group stands on the land while it is still in the hand, where it will stand. Ctrl or Shift and a click finds it a spot by what it does: walls in front, guns behind. A tap in the shop and one on the land does it too.
- **Groups push each other apart softly.** The one in the hand gives way, never those that stand: it slides round them to the nearest spot. Only where that would be a long way round, or the field is full, do they stand partly among each other. What one sees while dragging is what one gets.
- **Nine groups** at most, counted at the top. With nine, somebody from the shop who is dropped on a group takes its place and the old one is sold, in one go.
- **The fight** starts from just there, with the rules of rounds: all march straight ahead in step until the first of them meet somebody, then each goes for whoever is nearest. So who stands at the rim comes round the flank, and who stands at the back comes later.
- **The enemy** has the armies of the grid, each column of them as groups in a line. Where the line would be longer than the field, two groups of a kind are one.

## What an army grows by

Nine groups are bought by round 3 or 4, and from then on it is by better tiers in place of weak groups, ranks, and growth. So an army stays much smaller than one that merges: the enemies have some half of their numbers from round 7 on (`strength` in `data/rounds/banners.json`).

**The other way**, `swells` in `sim/banners.gd`: buying a kind one has can make its group larger, three times at most; three marks on the banner count it. Drop it on the group, or Ctrl click. To play it: `godot --path . -- swells=1`, or `?swells=1` in a browser.

## Instead of grid and merging

| With the grid | Here |
|---|---|
| next to (Tinkerer, Conscript, Sergeant) | near: at most 1.5 tiles between two groups. Thin lines to them while one drags |
| The Architect: full rows and columns | three groups in line, abreast or behind each other, give or take 0.8 tiles. Lines show it |
| Duplicator: two make a level | two groups of a kind have 25% more health and damage |
| Night Agent: two of a kind until it is level 3 | one unit of another faction after each fight |
| a unit offered for a new level | gone |
| Sergeant: two at level 2, three at 3 | one |

The other five heroes are the same.

## How hard it is

`python3 tools/lab/banners.py` plays whole runs by scripted players who shop by tier and a taste, place by what a unit does, and in each round have three armies to choose from, in half a minute; `--tune` finds the strengths. `--grid` has the same kind of player in the run with a grid.

## Code

| | |
|---|---|
| `sim/banners.gd` | the run: `sim/zombies.gd` with places for plots |
| `data/rounds/banners.json` | what heroes do here instead, and the strengths |
| `at`, `lines`, `bulk` of a house | in a town: where it stands (tiles), in how many lines, how much stronger. `sim/clash_side.gd` and `rust/` know them, so the library plays these fights |
| `view/banners_view.gd`, `banners_hud.gd` | the screen, on top of that of rounds |
| `tests/banners_check.gd` | `-- part=rules`, `view` |
| `tools/rounds_shot.gd` | `mode=banners`; `tools/motion_shot.gd` has the scene `banners` |

`-- grid=1`, or `?grid=1`, puts the run with the grid of this branch behind Start. The game is called Pixel Bonk Banners here, so that it has saves of its own, and in a browser a database of its own.
