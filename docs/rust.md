# The fight in Rust

A fight of a round (`sim/clash.gd`) once more in Rust, in `rust/`, the same to the last bit and over a hundred times as fast: 36 fights of shipped towns took the game 150 s and this 1.3 s, on one core each. **The game plays its fights with it, and so does the balance lab.** The scripts stay the rules: the port follows them, and whenever it is behind, the scripts play by themselves.

So is the shop (`sim/rounds.gd`), together with the lab's player who buys there by a plan (`tools/lab/player.gd`): the search for good players is nearly all shopping. The game's own scripted player (`sim/rounds_bot.gd`) is not.

It knows everybody in the pool: every house of `data/rounds/houses.json`, those that are only in a pack too, the young they send out, and every commander. No heroes, and no merging into variants, which rounds do not have.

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
| Numbers of the rules, as `LEVEL_MULT` or `SCAN`: `screep-fight . numbers` lists them | nothing: they are read from the scripts each time, so a `whatif` or `sweep` over them is as fast |
| A new key in the JSON of a unit, a house or a commander | whoever has it is refused by name, and the lab plays his fights in Godot, until it is ported. The same goes for a key of a pack in `packs.json` (`pack_of` in `data.rs`), and all its commanders |
| Anything else in the scripts of a fight: the code, a constant that is not on that list, a number written as a sum | the lab plays everything in Godot until `check.py` has passed |
| Whom a hero has in his pack (`shop` in `commanders.json`) | nothing: read each time |
| `PRICE`, `INCOME`, `REROLL`, `SHOP`, `TIERS`, `TIER_OPENS`, `TIER_ROUND`, `TIER_SCOUT`, `WINS`, `LIVES` | nothing: read each time |
| The code of the shop (`rounds.gd`) or of the lab's player | the lab goes shopping in Godot until `check.py` has passed; the fights stay in Rust |
| The scripted player (`rounds_bot.gd`) | nothing |

So an old port can be slow, but not wrong: the lab only uses a build that was held against these very scripts on this kind of machine (`tools/lab/fast.py`). `lab.py --scripts` plays everything in Godot all the same.

## In the game

A fight that is watched is opened by `Native.clash` (`native/native.gd`), the one place that decides who plays it. Nobody has to install anything: the libraries for Windows (x86_64), macOS (both kinds, in one file) and Linux (x86_64) are in `native/bin/`, in the repository.

**After a change to the scripts of a fight or to `rust/`, before a push:**

```
python3 tools/rust/build.py            # holds the port against the scripts if nobody has, then builds what is behind, for all three systems
python3 tools/rust/build.py --check    # builds nothing, says what is behind
```

Whoever does not run it breaks nothing: from the next start the fights are played by the scripts, slower, until somebody does. `tests/rust_check.gd` says so, and `tests/rounds_check.gd` writes a line about it. If only the scripts have changed in a way the port need not follow, the libraries stay as they are and only the small `native/bin/built.json` changes. If `rust/` has changed, three new libraries of 1.6 to 3 MB come into the repository, some 2.7 MB packed: so once before a push, not after every step.

**Never by old rules.** `built.json` has a word for the scripts each library was held against, and its fingerprint. As the game starts it works out the same word from the scripts that are there (`word_of` in `rules.rs`; comments do not count, nor the numbers that are read each time), once, in some 20 ms. If it is another word, or the file another library, the scripts play. The JSON and the numbers of the rules are read at the start too.

The scripts play by themselves as well when there is no library for the system, it does not load, or a town has something the port does not know; and if the library should break in the middle of a fight, they play the rest of it. **Who plays, and why the scripts, is in the admin panel** (Ctrl or Cmd + Shift + S); a click there has the scripts play the next fight, and so does `godot --path . -- fight=scripts`.

- **It is loaded from a copy** in `user://native/`, named after its fingerprint: on Windows nobody could pull a new one while the game runs, and a file that is loaded must not change. That is why there is no `.gdextension` in the project; `native.gd` writes one beside the copy.
- **Sines and angles** are asked from Godot (`lend` in `v2.rs`), so the library has the very ones of the scripts.
- **An exported game** has its scripts not as texts, so the word cannot be worked out there: the export plugin in `addons/native/` packs them as texts, along with the library of that system. Without it an exported game plays by the scripts. A signed game for macOS also needs the entitlement "disable library validation", or its library is refused, with the same end.
- The build phase, where nobody fights, stays with the scripts.

### Something new for the view

The library draws the units as well: see docs/performance.md, "Units drawn by the library".

A field of a unit, a gun, or a body as the other side has it is a line in a table at the top of `rust/gd/src/lib.rs` (`UNIT`, `GUN`, `SHADE`): its name in the scripts and where it is in Rust. `F`, `I`, `B`, `P` are a number, a whole one, a flag, a place; `once` and `Not` are for what the scripts have only once there is something to say. What a zone or a shot has is in `zones` and `shots`. An event needs nothing: `tell!` in the port gives it its names. A status over a unit's head is made of these fields, so it needs nothing either. A list of its own, as `husks`, is a function there and a line in `native/clash.gd`. Whoever is led astray by the other side is in its `taken` and keeps his dictionary there; if the library breaks meanwhile he is let go at once.

`tests/rust_check.gd` compares every field, event and variable of a side after every tick, whether the view reads it or not. What only the rules read is listed there (`INNER`), and that list fails as soon as something in `view/` reads one of them. So a field that is forgotten is a failure with its name.

### Building

`build.py` needs Rust, and [cargo-zigbuild](https://github.com/rust-cross/cargo-zigbuild) with zig, which build for all three from any system:

```
rustup target add x86_64-pc-windows-gnu x86_64-apple-darwin aarch64-apple-darwin x86_64-unknown-linux-gnu
pip install ziglang && cargo install cargo-zigbuild
```

The half of the macOS library for Apple's own chips is signed "ad hoc" by the linker, which is all that a library needs that was not downloaded by a browser.

## Other uses

```
rust/target/release/screep-fight . fights JOBS OUT [threads]    # answers fights as tools/lab/worker.gd does, without Godot
godot --headless --path . -s tests/rust_check.gd                # whether the library hands the game what the scripts would
godot --path . -s tools/rust/shot.gd -- out.png [t=8] [scripts] # the fight screen on a fight run by Rust, or by the scripts
godot --path . -s tools/rounds_perf.gd -- view [rust]           # how long a tick and a frame take in a late fight
```

## How it is held against the game

1. **`tools/rust/check.py`:** every number of every body, gun, shot, zone and shell after every tick, over towns of random houses and commanders, a quarter of them on lands with rock: strewn about, dense, closed rings, walls with one gap. The arena of the game is open floor, so only these try the ways round; a single map with pillars once passed where others did not. Another quarter on copies with every number of the rules changed at once, so that none is read and then forgotten, or taken for another that happens to be the same. The last quarter on copies in which the units of the pool have been dealt abilities of others, up to three each, since any unit may have any of them (docs/units/kits.md).
   The lab's player goes shopping too, by random plans for every commander, in the game as it is, on the copies with other numbers, and on four with other prices and tiers and with commanders who have the rules of others as well. Every town is compared, with every copper.
2. **`tests/rust_check.gd`:** the constants against those in the scripts, which towns are turned down (`Rounds.fair`), that other rules are noticed, that the scripts take over when it breaks, and six fights tick by tick through the library: every field, every event.
3. **The picture:** `tools/rust/shot.gd` with and without `scripts` gives the same PNG.
4. **Another session's checks**, the first two with tools of its own (643 fights on open floor the same), then 112 fights about who is `routed`, 240 on its own lands with rock and 80 with other unit numbers. They found what came apart among rocks, data that was read otherwise, and gaps in the lock and in `check.py`, all closed since.

**Not covered:** some ways out that random fights do not reach, as a body caught inside a rock; and machines that round otherwise. Sines and angles come from the system, as they do in Godot, so each kind of machine, and each version of its C library, needs a `check.py` of its own and has its own entry in `checked.json`. In the game they come from Godot itself, so on Windows and Linux (x86_64) the library and the scripts agree to the last bit; that was tried on Linux, and with Godot for Windows under wine. On Apple's own chips Godot may round some of its vector sums once less, so there the same towns can fight a little differently by the scripts, and `tests/rust_check.gd` may say so. Nobody has tried a Mac yet: the admin panel tells whether the library plays.

## Code

| | |
|---|---|
| `rust/sim/src/clash.rs`, `side.rs`, `walk.rs`, `auto.rs`, `kits.rs`, `casters.rs` | the tick, function by function under the names of the scripts: bodies and the other side; moving and fighting; what units do by themselves; traits, abilities, shots, zones, guns; the abilities of the casters and which is worth casting |
| `wrath.rs` | what bosses do from far off (`sim/kit_wrath.gd`) |
| `plants.rs` | what the later plants do, and who raises the dead or takes a life |
| `body.rs` | what a body, a stand-in, a shot and a zone have |
| `land.rs` | the ground: walls, straight lines, ways round |
| `v2.rs`, `godot.rs` | what Godot does to numbers: 32-bit vectors, its random numbers, `hash()`, sorting, `AStarGrid2D` |
| `rules.rs`, `data.rs` | the numbers of the rules out of the scripts, and the game's JSON. A new constant that may be tried is a line in the table of `rules.rs` |
| `shop.rs`, `player.rs` | a run's build phases, and the lab's player |
| `fight.rs`, `trace.rs`, `bin/screep-fight.rs` | the lab's answer, the comparison, the program |
| `rust/gd/` | the Godot extension: writes what has changed in a tick into the dictionaries that the view reads |
| `native/native.gd`, `native/clash.gd` | who plays a fight; a `Clash` run by the library. They are not in `sim/`, where any new file makes the lab start its results anew |
| `native/bin/`, `tools/rust/build.py` | the libraries, and what builds them |
| `addons/native/` | packs them into an exported game |

Vectors in GDScript have 32 bits and all other numbers 64, so a line is ported with the narrowing where Godot has it (`V2::mul` and the like), and sums in the same order. Which side is `routed` is looked at once a tick, when somebody first asks: who asks, and when, is part of the rules.
