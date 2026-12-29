# The game in a browser

Open the link on a phone and play what is on `main`. The page is made of plain files, built by one script and put on GitHub Pages by a workflow.

```
python3 tools/web/build.py      # makes build/web/site; the first time it fetches Godot, the template and emscripten
python3 tools/web/serve.py      # and serves it, also to a phone in the same network
node tools/web/try.js out=a.png # opens it in Chromium as a phone; its header lists the rest
```

## Once, by the owner

In the repository on GitHub: Settings, Pages, Source: **GitHub Actions**. From then on every push to `main` is on the page some minutes later, and the title page says which commit is on. To try a branch: Actions, Web, Run workflow (from `main`), and write its name into "Branch". It is then at `preview/<branch>/` beside the game, until the next build.

On an iPhone, Share, Add to Home Screen gives it an icon and the whole screen.

## What is behind the `?`

| | |
|---|---|
| `?perf=12` | plays the two biggest shipped towns of round 12 for ten seconds, then says what a frame took. Any round; `&army=120` picks the towns whose armies are nearest to that, `&at=5` begins in the fifth second |
| `?perf=shop` | the same for the shop; `&round=4` for another arena, and any setting, as `&living_maps=0` |
| `?fight=scripts` | the scripts play the fights, not the library |
| `?sharp=3` | draws every pixel of the screen; without it at most two to a point |
| `?prints=12` | plays twelve fights and writes a word for each into the console, to compare machines |

They work on a desktop as well: `godot --path . -- perf=12`.

## How it is made

- `tools/web/build.py` copies what the game needs to `build/web/project` and exports that, so nothing in the repository is touched. The art, which Godot does not know of, is packed by `addons/art/`: any export needs it.
- **The fights are played by the library**, `rust/` built for WebAssembly. It is not in the repository: the script builds it, and it is only used if `rust/` is what the desktop's libraries were built from and held against (docs/rust.md). godot-rust 0.5.6 needs one line changed for it (`patched` in the script).
- Emscripten has to be the version Godot was built with, and the compiler a nightly; both are named at the top of the script. A new Godot needs a look at both.
- It runs in one thread, so it needs no special headers. That is why the library has to be built without threads too.
- `tools/web/shell.html` is the page: the loading bar, the picture that asks to turn the phone, no scrolling or zooming by the browser, and what the notch and the home bar cover. The game keeps buttons and text off that (`view/web.gd`) and draws the land under it.
- The files are in a folder named after what is in them, so a browser never mixes two builds.
- Saves are in the browser, for each address (`user://` is kept in IndexedDB). Branches share them with the game. Safari may delete them if the page is not opened for a week, but not those of a page on the home screen.
- No texture may be wider than 8192 pixels. Longer strips of frames are folded into rows (`_folded` in `view/rich.gd`).
- The big files are packed with gzip by the script and unpacked by the page, since GitHub Pages does not pack them all. With `pip install pyoxipng` the pictures are 4 MB smaller, pixel for pixel the same.

## The same fights?

In the browser the scripts and the library agree to the last bit. Against Linux they are not the same: of 24 fights of shipped towns (`?prints=24`) twelve end alike and twelve do not, one of them with another winner and one still undecided after 3000 ticks. Scripts and library went the same way in the browser in the four of those that were looked at, so it is not the port: sines and angles come from the system, and they are not rounded alike everywhere (docs/rust.md). Until a server compares fights this does not matter; before one does, both have to use sines of our own.
