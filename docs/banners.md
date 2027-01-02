# Banners: the zombie run without a grid

An experiment on the branch `claude/banners`, to be played beside the game, which goes on with its grid. Start is [the zombie run](zombie-run.md) in which one drags groups of units about freely, each under a banner, after Warhammer. No grid, no merging, no levels. Versus is as it was, with the grid.

## How it goes

- **A group** is twice as many units as a house of the grid sends, in ranks and files, for the same 3 copper. Over it hangs a banner in the colour of its tier with who stands there; the enemy's are red. While one prepares, a banner that would lie on another, on other units or on the land's name hangs beside or under its group instead. They are carried along and furled once the armies have met.
- **Dragging:** the banner or anybody of the group takes hold of it. It stays where it is, and the arrow of the shop points from it to where it would go, with the shapes of its units faintly at the tip. Let go, they walk there on their own feet, each at the speed in its box, as in a fight: a slow group takes longer. They can be sent elsewhere on the way, and nobody waits for them. What cannot walk, as a tower, is there at once. Under a finger the place is a little over the fingertip.
- **Anywhere on our side** is allowed, also on top of others. Only the edge of our side holds: the arrow and the shapes stop there, however far the finger goes.
- **Out of the shop** it is the same arrow and the same shapes. Who is bought, stolen or found a place for by a click comes down where he is dropped, with a short fall and some dust. Ctrl or Shift and a click finds it a spot by what it does: walls in front, guns behind. A tap in the shop and one on the land does it too.
- **Bodies push each other aside,** by weight: who walks through others shoves them, and they step back to their places, nobody ever faster than he walks. Groups on one spot settle into a loose crowd, in which big ones have pushed small ones out. Flyers pass over those on the ground.
- **Where a unit stands is where it fights,** each by itself. Ready while some still walk has them start from where they are at that moment.
- **What a place would do** shows while one drags, and only if something would happen: a thin line from who gives to who gains, and on the banner of who gains a chip with the sign and the number, +15% for a rank, +60% in amber for the lines of The Architect. Who is in the hand has his at the tip of the arrow. A Tinkerer and a Conscript do what they do as they are placed out of the shop, so moving them shows nothing.
- **Only a banner takes what is dropped on it,** and it grows and has a rim in the colour of the arrow: somebody from the shop feeds who eats (+30%), or, with nine groups, takes the place of that group, which is sold: then the banner already shows him, and what the old one brings. Anywhere else one only comes to stand among the others. Selling is on its own button, as ever.
- **Nine groups** at most, counted at the top.
- **The fight** starts from just there, with the rules of rounds: all march straight ahead in step until the first of them meet somebody, then each goes for whoever is nearest. So who stands at the rim comes round the flank, and who stands at the back comes later.
- **The enemy** has the same armies as with the grid, but each is drawn up in its own way (see "How the enemy stands").

## What an army grows by

Nine groups are bought by round 3 or 4, and from then on it is by better tiers in place of weak groups, ranks, and growth. So an army stays much smaller than one that merges: the enemies have some half of their numbers from round 7 on (`strength` in `data/rounds/banners.json`).

**The other way**, `swells` in `sim/banners.gd`: buying a kind one has can make its group larger, three times at most; three marks on the banner count it. Drop it on the group, or Ctrl click. To play it: `godot --path . -- swells=1`, or `?swells=1` in a browser.

## Instead of grid and merging

| With the grid | Here |
|---|---|
| next to (Tinkerer, Conscript, Sergeant) | near: at most 1.5 tiles between two groups. Thin lines to them while one drags |
| The Architect: full rows and columns | three groups in line, abreast or behind each other, give or take 0.8 tiles. Lines show it |
| Duplicator: two make a level | two groups of a kind have 25% more health and damage |
| Night Agent: three units of one kind out of the army he has beaten | one group, twice as large, of the strongest kind in it, free; nothing after a loss, no boss. With nine groups it waits in the shop and takes the place of one on its banner |
| a unit offered for a new level | gone |
| Sergeant: two at level 2, three at 3 | one |

The other five heroes are the same.

## How the enemy stands

Each of the thirty armies of the three lands has places of its own, written by hand in `data/rounds/banners.armies.json`: a list of groups `[who, x, y, shape]`, who as in `zombies.json` (`KIND HOW_MANY LEVEL`), x and y the middle of the group in tiles as the left side has them, a larger x nearer the front. Who is in an army is as on main, and a test holds the two against each other; only the places are new. An army that is added to `zombies.json` needs its places here, or the run stops at it.

- **Orcs** are a wide, ragged horde, and no two of them alike: a hole in the middle with two wings in front, a crescent whose horns reach round the sides, one strong wing of boars, a wedge of boars that runs ahead, two drums behind a mob.
- **Zombies** come in loose packs with the slow in front: bloaters as bait, a brute wall with slingers behind each gap, ten brutes on one wing, hulks on their own with a pack between them.
- **Dragons** are few and far apart: an open jaw, a slant, a ring, and at the end a dragon ahead of his own with the other in the far corner.

![All thirty, the front to the right](images/banners-armies.png)

A shape is where the units of a group stand: `line`, `wedge` (tip in front), `arc` (horns in front), `ragged` (wide, and nobody in line) and `pack`. Who would stand in somebody is moved off, the lighter one further, and nobody leaves `THEIRS`, whose front is where the front of the grid was. How many come grows with `strength`, so a place says where the middle is, not the edge. **The pictures are larger than the bodies:** two dragons or hulks need six tiles between them across or four down, or they are drawn over each other.

![In the game](images/banners-formations.png)

## How hard it is

`python3 tools/lab/banners.py` plays whole runs by scripted players who shop by tier and a taste, place by what a unit does, and in each round have three armies to choose from, in half a minute; `--tune` finds the strengths. `--grid` has the same kind of player in the run with a grid.

On 2 January 2027, with the enemies in formations of their own, the best of three armies in each round: 55% of 128 runs without merging (47% with seed 7, 62% with seed 5) and 50% of 32 with groups that grow (seed 7). Rounds 5, 10 and 15 are the hardest, won 70, 70 and 71% of the times they are fought, the others 83% and more. With the strengths of before the formations it was 67%. `--tune` finds them too low after round 5, as it has half of its players a turn late there, so they were set by whole runs. Of the two armies of round 15 that with the Wyverns is the harder one (52% against 85%, seed 7). With the grid, by its own scripted player, it was 21% with the best of three (seed 5), since he knows less than those of `answers.py`.

**By hero,** 16 runs each (seed 21), percent of runs won, before the Night Agent stole from the army he had beaten and before the armies of nine plots: he won 38% of 8 runs afterwards, The Architect 62%; the others are not measured again with enough runs to say. The middle columns are trials in copies of the game and not in it:

| Hero | Now | Without his rule | Tried | With that |
|---|---|---|---|---|
| The Architect (Plants) | 100 | 25 | 30% more damage a line, not 60 | 75 |
| The Stoker (Beasts) | 81 | 44 | revive with 35% health, not 50 | 75 |
| Duplicator (Plants) | 69 | 12 | 15% for twins, not 25 | 50 |
| Brood Matron (Beasts) | 62 | 56 | | |
| The Marshal (Humans) | 62 | 6 | | |
| Night Agent (Humans) | 12 | 12 | steals from a tier above his shop's | 50 |
| Copy Vine (Plants) | 12 | 31 | the last unit again for nothing | 19 |
| Grease Monk (Humans) | 12 | 6 | 5 more copper, 2 free rerolls | 6 |

With 16 runs a hero may be 25 points off. What is sure all the same: a rule that only saves copper is worth nothing here, for nine groups are bought by round 4 and copper cannot make an army larger after that. And the factions are not even: without any rule Beasts win about half, Plants a quarter, Humans hardly any.

**How much the place matters:** the armies of 48 players in six rounds from 4 to 14 against both armies of each, 576 fights, each in six orders (as the player puts them, turned round, in a corner, spread wide, all at the back, in two wings): 29% of them hang on the order, the rest are won or lost in every one. Against the same armies in lines, as they stood before, it was 27%, so the formations look different but do not make placing decide more. The orders won 40 to 52%, all in one corner the most. Every player used the same six orders whatever he saw: what somebody gains who answers the army in front of him is not measured.

**Speed:** a fight of 84 units takes the library 0.16 ms a tick and the scripts 4 ms, of the 33 there are.

![Preparation](images/banners-preparation.png)
![Dragging](images/banners-dragging.png)
![What a place would do: a Conscript, a Tinkerer, a Sergeant, the lines of The Architect, food, a group that grows, a replacement, and nothing](images/banners-cases.png)
![The start of a fight](images/banners-fight.png)
![Later in it](images/banners-clash.png)
![Groups that grow, with three marks](images/banners-swells.png)

## Whose orcs are whose

A stolen orc looks like the orcs it fights: only the side and the colour of the health bar tell. A mock-up, not in the game: below, what is red and what is dark iron on the stolen ones is violet, the colour of the Night Agent, by a rule over the finished sheets.

![Stolen orcs, as they are and in violet](images/stolen-orcs-mockup.png)

## Is anybody faster than his speed in a fight?

Not on his own feet. Of 418,000 ticks of units in 14 fights, 2% went farther than their speed allows, without a charge: they walked and were shoved on by others at the same time, up to twice as fast, as pushing adds to walking there (`PUSH_SPEED`). 91 ticks went farther than that; throws, pulls and leaps are the likely reasons, but not each was looked at. Nothing was changed.

## A proposal: flanking and holding

Not in the game, and not tried. A place decides too little, as everybody marches straight ahead and then goes for the nearest. Two rules in their plainest form:

- **Flanking:** a unit that is hit from behind or from the side by somebody on the ground takes 30% more damage. The sides are all that lies more than 90 degrees off the way it faces, so whoever fights two at once has one of them there. Flyers and shells do not count, or everything would be a flank. On screen: the hit in amber, nothing else. It pays to have a group at the rim, and a second one at the back against theirs.
- **Holding:** a tap on a banner plants it. That group stays where it stands until an enemy comes as near as its units can see (5 tiles) or reach, or until nobody of ours is between it and the enemy; then it fights as everybody does. On screen: a planted banner has its pole in the ground. Guns keep their distance behind a wall of their own, and a reserve is one.

Holding alone first: it is the one that gives a player something to decide, needs no new number, and a tap is free (it only selects). What could go wrong: both sides wait, so a group without an enemy in sight for 15 seconds marches. Both are rules of the fight, so they have to be ported to `rust/`; where a unit looks is known there already. The level has to be set anew, and the lab should then show more than a quarter of fights that hang on the order, and one order that beats another rather than none.

## Where everybody stands

`sim/banners.gd` has a body for every unit one sees. After each change it works out at once where all of them come to rest (`_arrange`): everybody in the ranks of his group, then pushed out of whoever is in the same place, over and over, until nobody stands in anybody. It starts from the ranks each time and goes only by where the groups were put, so the same groups always stand alike, nothing drifts and nothing jitters. `walk` is a tick of those on their way there; the view calls it, and tools and the lab, where nobody watches, have them there at once. The pushing is its own and not that of the fight, which needs a whole clash and never has to come to rest. A town has the place of each unit as `spots`, and the fight, in scripts and in Rust, sets them down there.

It costs 1 to 7 ms once as a group is let go, 16 with all nine on one spot, and 1 ms a tick while somebody walks (nine groups of 70 units, on the machine here). In the browser build, on the same machine without a graphics chip, a frame with that army before the Crawler takes 14 ms at rest, 15 dragging, 16 walking and 16 to 19 in the fight, his spiral too; with groups three times as large 15, 17, 20 and 22 to 28 (`?stage=10`, `&swells=1`; medians).

## Code

| | |
|---|---|
| `sim/banners.gd` | the run: `sim/zombies.gd` with places for plots |
| `data/rounds/banners.json` | what heroes do here instead, and the strengths |
| `data/rounds/banners.armies.json` | where the groups of each army stand, and in what shape |
| `at`, `spots`, `lines`, `bulk` of a house | in a town: where it was put and each of its units is (tiles), in how many lines, how much stronger. `sim/clash_side.gd` and `rust/` know them, so the library plays these fights |
| `view/banners_view.gd`, `banners_hud.gd` | the screen, on top of that of rounds |
| `tests/banners_check.gd` | `-- part=rules`, `view` |
| `tools/rounds_shot.gd` | `mode=banners`; `tools/motion_shot.gd` has the scene `banners` |

`-- grid=1`, or `?grid=1`, puts the run with the grid of this branch behind Start. The game is called Pixel Bonk Banners here inside (`config/name`), so that it has saves of its own; the settings and the hero played last are copied once from those of the game (`view/saves.gd`). The page in a browser has the name, manifest and address of the game.
