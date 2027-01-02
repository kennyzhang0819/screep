# The game in a browser

Open the link on a phone and play what was last put up. The page is made of plain files, built by one script and put on GitHub Pages by a workflow.

```
python3 tools/web/build.py      # makes build/web/site; the first time it fetches Godot, the template and emscripten
python3 tools/web/serve.py      # and serves it, also to a phone in the same network
node tools/web/try.js out=a.png # opens it in Chromium as a phone; its header lists the rest
```

## Once, by the owner

In the repository on GitHub: Settings, Pages, Source: **GitHub Actions**. From then on every push to `main` is on the page some minutes later, and the title page says which commit is on. To try a branch: Actions, Web, Run workflow (from `main`), and write its name into "Branch". It is then at `preview/<branch>/` beside the game, until the next build.

**For now the page is the branch `claude/banners`**, the game without a grid, and the one of `main` is not up. Which branch it is stands once, as `GAME` at the top of `.github/workflows/web.yml`; write `main` there to go back. A push to that branch alone puts nothing up: a push to `main` or Run workflow does. If it does not build, the run fails and the page stays as it is.

A page on the home screen of a phone takes a new build by itself the next time it is opened: it asks for `version.json` past every cache and loads anew if that names another build. There is no service worker, and the files of every build are in a folder of their own.

On an iPhone, Share, Add to Home Screen gives it an icon and the whole screen.

## What is behind the `?`

| | |
|---|---|
| `?perf=12` | plays the two biggest shipped towns of round 12 for ten seconds, then says what a frame took. Any round; `&army=120` picks the towns whose armies are nearest to that, `&at=5` begins in the fifth second |
| `?perf=shop` | the same for the shop; `&round=4` for another arena, and any setting, as `&living_maps=0` |
| `?stage=10` | the run with banners before round 10, with a full army of nine groups, to measure it; with `&swells=1` three times as large |
| `?fight=scripts` | the scripts play the fights, not the library |
| `?draw=scripts` | the scripts draw the units, not the library |
| `?sharp=3` | draws every pixel of the screen; without it at most two to a point |
| `?prints=12` | plays twelve fights and writes a word for each into the console, to compare machines |

They work on a desktop as well: `godot --path . -- perf=12`.

## How it is made

- `tools/web/build.py` copies what the game needs to `build/web/project` and exports that, so nothing in the repository is touched. The art, which Godot does not know of, is packed by `addons/art/`: any export needs it.
- **The fights are played by the library**, `rust/` built for WebAssembly. It is not in the repository: the script builds it, and it is only used if `rust/` is what the desktop's libraries were built from and held against (docs/rust.md). godot-rust 0.5.6 needs one line changed for it (`patched` in the script).
- Emscripten has to be the version Godot was built with, and the compiler a nightly; both are named at the top of the script. A new Godot needs a look at both.
- It runs in one thread, so it needs no special headers. That is why the library has to be built without threads too.
- `tools/web/shell.html` is the page: the loading bar, the picture that asks to turn the phone, no scrolling or zooming by the browser, and what the notch and the home bar cover. The game keeps buttons and text off that (`view/web.gd` asks, `view/fit.gd` does it) and draws the land under it. Chrome on an iPhone was seen to leave a strip as wide as the notch on the left. The page now scrolls back to its corner after every turn, and what a browser does not give to it has the colour of the fog round the land (`Web.tint`). Neither could be tried on such a phone here.
- The files are in a folder named after what is in them, so a browser never mixes two builds.
- Saves are in the browser, for each address (`user://` is kept in IndexedDB). The folder there has the name of the game, as on a desktop: what was saved while it was called Screep is copied over once (`view/saves.gd`). Branches share them with the game. Safari may delete them if the page is not opened for a week, but not those of a page on the home screen.
- No texture may be wider than 8192 pixels. Longer strips of frames are folded into rows (`_folded` in `view/rich.gd`).
- The big files are packed with gzip by the script and unpacked by the page, since GitHub Pages does not pack them all. With `pip install pyoxipng` the pictures are 4 MB smaller, pixel for pixel the same.

## The same fights?

In the browser the scripts and the library agree to the last bit. Against Linux they are not the same: of 24 fights of shipped towns (`?prints=24`) twelve end alike and twelve do not, one of them with another winner and one still undecided after 3000 ticks. Scripts and library went the same way in the browser in the four of those that were looked at, so it is not the port: sines and angles come from the system, and they are not rounded alike everywhere (docs/rust.md). Until a server compares fights this does not matter; before one does, both have to use sines of our own.

## How fast it is

Measured on 2026-12-29 in Chromium as a phone, on a server's processor of about 2 GHz and without a graphics chip, in the first ten seconds of a fight. Milliseconds that the scripts and the engine work on a frame; the painting itself is left out, since here the processor has to do that too:

| | At first | Now | Now, processor slowed four times |
|---|---|---|---|
| Shop, 74 units | 23 | 18 | 66 |
| Round 5, 91 against 90 | 47 | 43 | 224 |
| Round 9, 119 against 114 | 71 | 50 | 268 |
| Round 12, 119 against 81 | 71 | 58 | 232 |

The same page twice may differ by a tenth. Fights are heaviest in their first seconds: after five, half of round 9 is down.

**On an iPhone** (Chrome, landscape, 2026-12-29, round 12, 120 against 120): 16.8 frames a second. It worked 48 ms on a frame, of them 28 on the board, which is what this processor takes too. That a phone would be two or three times as fast was wrong: count on the numbers above. The other 12 ms were in none of the parts.

Since then the library draws the units and the particles, from one sheet (docs/performance.md). Here, in ms, without the painting:

| | tick | loop | board | hud | render | draw calls |
|---|---|---|---|---|---|---|
| Round 12, before | 2.4 | 6.6 | 20.1 | 2.2 | 5.3 | 319 |
| Round 12, now | 2.1 | 3.1 | 4.5 | 1.9 | 3.5 | 138 |
| Round 5, before | 2.1 | 4.9 | 12.5 | 2.0 | 4.3 | 212 |
| Round 5, now | 1.8 | 2.3 | 3.1 | 1.5 | 2.8 | 109 |
| Shop, before | | 2.0 | 5.6 | 3.0 | 3.6 | 191 |
| Shop, now | | 1.3 | 2.6 | 1.9 | 3.2 | 147 |

`tick` is one tick here; `?perf` gives all ticks of a frame, and there is one in every second frame at 60 a second. The HUD is drawn every other frame of a fight where time is short, and its line counts those. `?draw=scripts` has the scripts draw everything, to compare.

**What `?perf` says below the parts:** `engine` is what the engine works besides them, and "outside the game" all that comes after: the browser, the graphics chip and waiting for the screen, which shows a frame only every sixtieth of a second. Then how much was drawn, and how the page lies on the screen, in points: `scroll` and the first two numbers of `canvas` are 0 0 where all is well, and `free` is what the notch leaves.

**Living maps** cost the scripts nothing. The sea and the fog are worked out for every pixel, some 25 ms where a processor paints them, which should be one or two for a graphics chip. Switching them off saves little, for they are painted all the same and only stand still; `?sharp=1.5` saves nearly half of all pixels.

Loading takes 3 s from the same machine, and some 10 s over 20 Mbit/s: 16.5 MB arrive, 49 unpacked.
