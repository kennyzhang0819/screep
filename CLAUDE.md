# Screep

Top-down 2D tower defense (bedroom, toy towers, nightmares from the closet). Godot 4.8 + GDScript, GL Compatibility renderer. Levels are JSON in `data/`, unit stats in `sim/defs.gd`.

- Original take, not a copy: no names, characters, art, sounds or level layouts from The Creeps!. Same genre and core idea; balance may follow docs/teardown.md.
- Godot on this machine: `$LOCALAPPDATA/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_*/Godot_v4.8-stable_win64_console.exe` (no `godot` alias).
- No `class_name`: scripts reach each other with `const X := preload("res://...")`. A fresh clone has no `.godot/` class cache, so `class_name` types fail to parse when the game is run directly instead of opened in the editor first.
- On every change: `godot --headless --path . -s tests/check.gd` (room sanity, idle and lazy builds lose, scripted bot wins, determinism) and `-s tests/input_check.gd` (taps through the real scene). Exit code 1 on failure.
- Balance: `-s tools/trace.gd` prints the bot's run wave by wave (money, lives, leaks, towers). `sim/bot.gd` holds the scripted plan; if a balance change breaks it, say so rather than quietly re-tuning the plan.
- To see the game: `godot --path . -s tools/shot.gd -- <out.png> [bot_seconds] [x,y]` lets the bot play, optionally selects a cell/tower, and saves a screenshot; read it. Headless windows are 64×64, so map test input through `root.get_final_transform()`.
- `sim/` is the whole game state and a fixed 60 Hz tick. Plain `RefCounted` only: no Node, scene, Input or rendering, deterministic (the sim's seeded `rng`, no `randf()` or wall-clock time).
- `view/main.gd` draws the room from sprites and handles taps; `view/hud.gd` is the floating UI and only emits signals. `view/` only reads sim state; input becomes sim commands (`build`, `upgrade`, `sell`, `target`). Never mutate sim state from the view.
- Art: cartoon sprites with bold ink outlines and cel shading, drawn in code by `art/make_art.py` (Python + `pip install skia-python`) into `assets/sprites/` at 2x game size (one tile = 180 px; the game tile is 90 px). The room background is rendered from the room JSON. Change art there and re-run it; commit the PNGs. `view/art.gd` loads the PNGs at runtime (no import step), so web/desktop exports must include `assets/sprites/*.png` as non-resource files.
- UI: no fixed bars or side panels. The HUD floats over the room (`view/hud.gd` draws it and hit-tests taps). Tapping open ground opens a ring of tower thumbnails with prices around that tile (never names; unaffordable ones are just greyed); a selected tower gets upgrade/sell bubbles.
- Rooms: `data/rooms/*.json`, listed in `ROOMS` in `view/main.gd` (M or "Next map" cycles them). A room's `theme` picks `room_<theme>` ground and `path_<theme>` trail textures from `art/grove.py` (`THEMES`); its props are drawn in `art/cutouts.py` and baked by `art/bake.gd`. `tests/check.gd` sanity-checks every room; only Lantern Grove has a bot plan.
- Keep `.tscn` files minimal and build node trees in code so scenes stay diffable. Use static typing in GDScript.
- Feel/balance tunables live in `sim/defs.gd` (towers, enemies, props, HP growth) and the room JSON (money, lives, waves). The user judges feel by playing; don't change the numbers unasked.
- Must feel like a game, not an app window: no OS cursor tricks needed on desktop, but web export must disable page scroll, context menu, selection and pinch zoom.
- Comments: only where a dev would otherwise break something; one short plain line. Explanations go in docs/.
