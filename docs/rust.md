# The fight in Rust

A fight of a round (`sim/clash.gd`) once more in Rust, in `rust/`, the same to the last bit and over a hundred times as fast: 36 fights of shipped towns took the game 150 s and this 1.3 s, on one core each. **The balance lab plays its fights with it; the game itself still runs on the scripts**, and nothing in `sim/`, `view/` or `data/` knows of it.

So is the shop (`sim/rounds.gd`), together with the lab's player who buys there by a plan (`tools/lab/player.gd`): the search for good players is nearly all shopping. The game's own scripted player (`sim/rounds_bot.gd`) is not.

It knows everybody in the pool: all 55 houses, the young they send out, and every commander. No heroes, and no merging into variants, which rounds do not have.

## After a change to the game

```
python3 tools/rust/check.py        # builds it, plays new random fights by both, and compares everything after every tick
```

Two to four minutes on four cores. It needs Rust (rustup.rs), Python 3 and Godot (`--godot PATH` or `$GODOT`, else as the lab finds it).

- **It says all is the same:** it has written so in `rust/checked.json`, and the lab goes on with Rust. Commit that file. It counts the fights of all runs with the same port and scripts: a run plays others each time, and of twenty mistakes planted in rare rules two runs of a hundred fights found eighteen, one run fifteen.
- **It says at which tick, whose and which number differs:** the rules have changed in a way that has to be ported. The function has the same name in Rust.
- **It says that somebody is not ported:** the JSON has a key the port does not know.

What changes need it:

| Change | Then |
|---|---|
| Numbers of units, houses and commanders in the JSON | nothing: they are read each time |
| Numbers of the rules, as `LEVEL_MULT` or `SCAN`: `screep-fight . numbers` lists the 75 there are | nothing: they are read from the scripts each time, so a `whatif` or `sweep` over them is as fast |
| A new key in the JSON of a unit, a house or a commander | whoever has it is refused by name, and the lab plays his fights in Godot, until it is ported |
| Anything else in the scripts of a fight: the code, a constant that is not on that list, a number written as a sum | the lab plays everything in Godot until `check.py` has passed |
| `PRICE`, `INCOME`, `REROLL`, `SHOP`, `TIERS`, `TIER_STEP`, `TIER_ROUND`, `TIER_SCOUT`, `WINS`, `LIVES` | nothing: read each time |
| The code of the shop (`rounds.gd`) or of the lab's player | the lab goes shopping in Godot until `check.py` has passed; the fights stay in Rust |
| The scripted player (`rounds_bot.gd`) | nothing |

So an old port can be slow, but not wrong: the lab only uses a build that was held against these very scripts on this kind of machine (`tools/lab/fast.py`). `lab.py --scripts` plays everything in Godot all the same.

## Other uses

```
rust/target/release/screep-fight . fights JOBS OUT [threads]    # answers fights as tools/lab/worker.gd does, without Godot
godot --headless --path . -s tests/rust_check.gd                # whether the extension hands the game what the scripts would
godot --path . -s tools/rust/shot.gd -- out.png [t=8] [scripts] # the fight screen on a fight run by Rust, or by the scripts
```

## How it is held against the game

1. **`tools/rust/check.py`:** every number of every body, gun, shot, zone and shell after every tick, over towns of random houses and commanders, a quarter of them on lands with rock: strewn about, dense, closed rings, walls with one gap. The arena of the game is open floor, so only these try the ways round; a single map with pillars once passed where others did not. Another quarter on copies with every number of the rules changed at once, so that none is read and then forgotten, or taken for another that happens to be the same. The last quarter on copies in which the units of the pool have been dealt abilities of others, up to three each, since any unit may have any of them (docs/units/kits.md).
   The lab's player goes shopping too, by random plans for every commander, in the game as it is, on the copies with other numbers, and on four with other prices and tiers and with commanders who have the rules of others as well. Every town is compared, with every copper.
2. **`tests/rust_check.gd`:** the constants against those in the scripts, which towns are turned down (`Rounds.fair`), and six fights tick by tick through the extension: what the view reads, every event included.
3. **The picture:** `tools/rust/shot.gd` with and without `scripts` gives the same PNG.
4. **Another session's checks**, the first two with tools of its own (643 fights on open floor the same), then 112 fights about who is `routed`, 240 on its own lands with rock and 80 with other unit numbers. They found what came apart among rocks, data that was read otherwise, and gaps in the lock and in `check.py`, all closed since.

**Not covered:** some ways out that random fights do not reach, as a body caught inside a rock; and machines that round otherwise. Sines and angles come from the system, as they do in Godot, so each kind of machine, and each version of its C library, needs a `check.py` of its own and has its own entry in `checked.json`.

## Code

| | |
|---|---|
| `rust/sim/src/clash.rs`, `side.rs`, `walk.rs`, `auto.rs`, `kits.rs`, `casters.rs` | the tick, function by function under the names of the scripts: bodies and the other side; moving and fighting; what units do by themselves; traits, abilities, shots, zones, guns; the abilities of the casters and which is worth casting |
| `body.rs` | what a body, a stand-in, a shot and a zone have |
| `land.rs` | the ground: walls, straight lines, ways round |
| `v2.rs`, `godot.rs` | what Godot does to numbers: 32-bit vectors, its random numbers, `hash()`, sorting, `AStarGrid2D` |
| `rules.rs`, `data.rs` | the numbers of the rules out of the scripts, and the game's JSON. A new constant that may be tried is a line in the table of `rules.rs` |
| `shop.rs`, `player.rs` | a run's build phases, and the lab's player |
| `fight.rs`, `trace.rs`, `bin/screep-fight.rs` | the lab's answer, the comparison, the program |
| `rust/gd/` | the Godot extension |
| `tools/rust/clash_rust.gd` | a `Clash` run by it, whose state is written into the dictionaries that the view reads. It is not in `sim/`, where any new file makes the lab start its results anew |

Vectors in GDScript have 32 bits and all other numbers 64, so a line is ported with the narrowing where Godot has it (`V2::mul` and the like), and sums in the same order. Which side is `routed` is looked at once a tick, when somebody first asks: who asks, and when, is part of the rules.

## What is next

The game itself, which needs a build for each platform.
