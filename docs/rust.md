# The fight in Rust

A fight of a round (`sim/clash.gd`) once more in Rust, in `rust/`, the same to the last bit and over a hundred times as fast (120 random fights: 156 s in the game, 1.15 s here, one thread each). **It is a first slice:** the game and the balance lab still run on the scripts, and nothing in `sim/`, `view/` or `data/` knows of it. It is there to show that a port can be exact, how fast it is, and that the game can draw it.

## What it can fight

- **Units:** Guard, Conscript, Quillback, Buggy, Dire Wolf, Bear, Walker, Rover, Sapper, Bat, Storm Lotus: 11 of the 55 houses. That is everybody with nothing but a weapon, armor, bark, regeneration, and shots that pierce, bounce, slow or lock on. `screep-fight . ported` lists them.
- **Commanders:** all but The Marshal and The Stoker. No heroes.
- **Everybody else is refused by name**, never played without what is missing: `rust/sim/src/data.rs` reads a unit key by key, and a key it does not know is a reason. So a unit that gets an ability in the JSON drops out by itself, and one whose numbers change needs nothing.

## Using it

Rust from rustup.rs, then in `rust/`: `cargo build --release --workspace`.

```
rust/target/release/screep-fight . fights JOBS OUT [threads]    # answers fights as tools/lab/worker.gd does, without Godot
godot --headless --path . -s tests/rust_check.gd                # whether it is still the game's own fight; needs the build
godot --path . -s tools/rust/shot.gd -- out.png [t=8] [scripts] # the fight screen on a fight run by Rust, or by the scripts
```

## How it is held against the game

1. **Every number of every body after every tick**, over many fights and without the game knowing:
   ```
   screep-fight . ported | python3 tools/rust/jobs.py 90 SEED > DIR/jobs
   godot --headless --path . -s tools/rust/trace.gd -- DIR/jobs DIR [part] [of]     # some 5 MB a fight
   screep-fight . compare DIR/jobs DIR                                              # says at which tick, whose and what
   ```
2. **The lab's answers** to the same fights, its fingerprint of the whole fight included: `tools/rust/same.py`.
3. **`tests/rust_check.gd`:** the numbers of the rules against the constants in the scripts, who is refused, a few fights tick by tick with bodies, shots and events as the view gets them, and that it is still fast.
4. **The picture:** `tools/rust/shot.gd` with and without `scripts` gives the same PNG.

The arena is open floor, so nobody ever walks round a rock. The way-finding was held against the game on a copy of it with pillars in `data/missions/maps/arena.json`; do that again after changing `land.rs` or `Maze`.

**Not covered by any of it:** what happens to a body that ends up inside a rock (it never does), and other machines. Sines and angles come from the system, as they do in Godot, so Windows, macOS and Linux may differ in the last bit from each other, today with the scripts as well. Before results are shared between machines these must come from one library of our own.

## Code

| | |
|---|---|
| `rust/sim/src/clash.rs`, `side.rs` | the tick, function by function under the names of the scripts |
| `land.rs` | the ground: walls, straight lines, ways round |
| `v2.rs`, `godot.rs` | what Godot does to numbers: 32-bit vectors, its random numbers, `hash()`, `AStarGrid2D` |
| `rules.rs`, `data.rs` | constants, and the game's JSON |
| `fight.rs`, `trace.rs`, `bin/screep-fight.rs` | the lab's answer, the comparison, the program |
| `rust/gd/` | the Godot extension |
| `tools/rust/clash_rust.gd` | a `Clash` run by it, whose state is written into the dictionaries that the view reads. It is not in `sim/`, where any new file makes the lab start its results anew |

Vectors in GDScript have 32 bits and all other numbers 64, so a line is ported with the narrowing where Godot has it (`V2::mul` and the like), and sums in the same order.

## What is next

Abilities, auras, modes, zones and turrets, then heroes and the two commanders; each with a comparison as above. Until the game itself runs on this, a change to the rules has to be made in both.
