# Banners: the zombie run without a grid

An experiment on the branch `claude/banners`, to be played beside the game, which goes on with its grid. Start is [the zombie run](zombie-run.md) in which one drags groups of units about freely, each under a banner, after Warhammer. No grid, no merging, no levels. Versus is as it was, with the grid.

## How it goes

- **A group** is twice as many units as a house of the grid sends, in ranks and files, for the same 3 copper. Over it hangs a banner in the colour of its tier with who stands there; the enemy's are red. While one prepares, a banner that would lie on another, on other units or on the land's name hangs beside or under its group instead. They are carried along and furled once the armies have met.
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

On 2 January 2027, with bosses whom nothing stops, the best of three armies in each round: 58% of 48 runs without merging and 56% of 32 with groups that grow (seed 7). By a player who takes the first army that comes to his mind it was some 15% before those bosses, and with the grid, by its own scripted player, 21% with the best of three (seed 5), since he knows less than those of `answers.py`.

**How much the place matters:** the armies of 48 players in six rounds from 4 to 14, 288 fights, each in six orders (as the player puts them, turned round, in a corner, spread wide, all at the back, in two wings): a quarter of them hang on the order, the rest are won or lost in every one. No order is the best: each won 38 to 44%. So a place matters against this army here, not as a rule to learn.

**Speed:** a fight of 84 units takes the library 0.16 ms a tick and the scripts 4 ms, of the 33 there are.

![Preparation](images/banners-preparation.png)
![Dragging](images/banners-dragging.png)
![The start of a fight](images/banners-fight.png)
![Later in it](images/banners-clash.png)
![Groups that grow, with three marks](images/banners-swells.png)

## A proposal: flanking and holding

Not in the game, and not tried. A place decides too little, as everybody marches straight ahead and then goes for the nearest. Two rules in their plainest form:

- **Flanking:** a unit that is hit from behind or from the side by somebody on the ground takes 30% more damage. The sides are all that lies more than 90 degrees off the way it faces, so whoever fights two at once has one of them there. Flyers and shells do not count, or everything would be a flank. On screen: the hit in amber, nothing else. It pays to have a group at the rim, and a second one at the back against theirs.
- **Holding:** a tap on a banner plants it. That group stays where it stands until an enemy comes as near as its units can see (5 tiles) or reach, or until nobody of ours is between it and the enemy; then it fights as everybody does. On screen: a planted banner has its pole in the ground. Guns keep their distance behind a wall of their own, and a reserve is one.

Holding alone first: it is the one that gives a player something to decide, needs no new number, and a tap is free (it only selects). What could go wrong: both sides wait, so a group without an enemy in sight for 15 seconds marches. Both are rules of the fight, so they have to be ported to `rust/`; where a unit looks is known there already. The level has to be set anew, and the lab should then show more than a quarter of fights that hang on the order, and one order that beats another rather than none.

## Code

| | |
|---|---|
| `sim/banners.gd` | the run: `sim/zombies.gd` with places for plots |
| `data/rounds/banners.json` | what heroes do here instead, and the strengths |
| `at`, `lines`, `bulk` of a house | in a town: where it stands (tiles), in how many lines, how much stronger. `sim/clash_side.gd` and `rust/` know them, so the library plays these fights |
| `view/banners_view.gd`, `banners_hud.gd` | the screen, on top of that of rounds |
| `tests/banners_check.gd` | `-- part=rules`, `view` |
| `tools/rounds_shot.gd` | `mode=banners`; `tools/motion_shot.gd` has the scene `banners` |

`-- grid=1`, or `?grid=1`, puts the run with the grid of this branch behind Start. The game is called Pixel Bonk Banners here inside (`config/name`), so that it has saves of its own; the settings and the hero played last are copied once from those of the game (`view/saves.gd`). The page in a browser has the name, manifest and address of the game.
