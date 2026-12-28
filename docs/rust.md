# The fight in Rust

A fight of a round (`sim/clash.gd`) once more in Rust, in `rust/`, the same to the last bit and over a hundred times as fast: 36 fights of shipped towns took the game 150 s and this 1.3 s, on one core each. **The balance lab plays its fights with it; the game itself still runs on the scripts**, and nothing in `sim/`, `view/` or `data/` knows of it.

It knows everybody in the pool: all 55 houses, the young they send out, and every commander. No heroes, and no variants, which are not in rounds.

## After a change to the game

```
python3 tools/rust/check.py        # builds it, plays new random fights by both, and compares everything after every tick
```

A minute or two. It needs Rust (rustup.rs), Python 3 and Godot (`--godot PATH` or `$GODOT`, else as the lab finds it).

- **It says all is the same:** it has written so in `rust/checked.json`, and the lab goes on with Rust. Commit that file.
- **It says at which tick, whose and which number differs:** the rules have changed in a way that has to be ported. The function has the same name in Rust.
- **It says that somebody is not ported:** the JSON has a key the port does not know.

What changes need it:

| Change | Then |
|---|---|
| Numbers of units, houses and commanders in the JSON | nothing: they are read each time |
| A new key in the JSON of a unit, a house or a commander | whoever has it is refused by name, and the lab plays his fights in Godot, until it is ported |
| Anything in the scripts of a fight, constants too | the lab plays everything in Godot until `check.py` has passed. A `whatif` or `sweep` over a number of the rules is such a change |
| The shop and the scripted players (`rounds.gd`, `rounds_bot.gd`) | nothing |

So an old port can be slow, but not wrong: the lab only uses a build that was held against these very scripts on this kind of machine (`tools/lab/fast.py`). `lab.py --scripts` plays everything in Godot all the same.

## Other uses

```
rust/target/release/screep-fight . fights JOBS OUT [threads]    # answers fights as tools/lab/worker.gd does, without Godot
godot --headless --path . -s tests/rust_check.gd                # whether the extension hands the game what the scripts would
godot --path . -s tools/rust/shot.gd -- out.png [t=8] [scripts] # the fight screen on a fight run by Rust, or by the scripts
```

## How it is held against the game

1. **`tools/rust/check.py`:** every number of every body, gun, shot, zone and shell after every tick, over towns of random houses and commanders, a third of them on lands with rock: strewn about, dense, closed rings, walls with one gap. The arena of the game is open floor, so only these try the ways round. A single map with pillars once passed where others did not.
2. **`tests/rust_check.gd`:** the constants against those in the scripts, which towns are turned down (`Rounds.fair`), and six fights tick by tick through the extension: what the view reads, every event included.
3. **The picture:** `tools/rust/shot.gd` with and without `scripts` gives the same PNG.
4. **Another session's check** of the first version, with tools of its own: 643 fights on open floor the same. It found what came apart among rocks, and changes of the data that were read otherwise.

**Not covered:** some ways out that random fights do not reach, as a body caught inside a rock; and machines that round otherwise. Sines and angles come from the system, as they do in Godot, so each kind of machine needs a `check.py` of its own, and has its own entry in `checked.json`.

## Code

| | |
|---|---|
| `rust/sim/src/clash.rs`, `side.rs`, `walk.rs`, `auto.rs`, `kits.rs` | the tick, function by function under the names of the scripts: bodies and the other side; moving and fighting; what units do by themselves; traits, abilities, shots, zones, guns |
| `body.rs` | what a body, a stand-in, a shot and a zone have |
| `land.rs` | the ground: walls, straight lines, ways round |
| `v2.rs`, `godot.rs` | what Godot does to numbers: 32-bit vectors, its random numbers, `hash()`, sorting, `AStarGrid2D` |
| `rules.rs`, `data.rs` | constants, and the game's JSON |
| `fight.rs`, `trace.rs`, `bin/screep-fight.rs` | the lab's answer, the comparison, the program |
| `rust/gd/` | the Godot extension |
| `tools/rust/clash_rust.gd` | a `Clash` run by it, whose state is written into the dictionaries that the view reads. It is not in `sim/`, where any new file makes the lab start its results anew |

Vectors in GDScript have 32 bits and all other numbers 64, so a line is ported with the narrowing where Godot has it (`V2::mul` and the like), and sums in the same order. Which side is `routed` is looked at once a tick, when somebody first asks: who asks, and when, is part of the rules.

## What is next

The constants of the rules could be read from the scripts, so that a `sweep` over them is fast as well. Then the game itself, which needs a build for each platform.
