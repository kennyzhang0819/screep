# Screep

Top-down 2D tower defense (bedroom, toy towers, nightmares from the closet). Godot 4.8 + GDScript, GL Compatibility renderer. No image assets to start: levels and unit stats are JSON in `data/`, art is procedural `_draw()`.

- Original take, not a copy: no names, characters, art, sounds or level layouts from The Creeps!. Same genre and core idea; balance may follow docs/teardown.md.
- Godot on this machine: `$LOCALAPPDATA/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_*/Godot_v4.8-stable_win64_console.exe` (no `godot` alias). Run `--import` once after adding a `class_name` script, or headless runs can't find it.
- On every change: `godot --headless --path . -s tests/check.gd` (exit code 1 on failure).
- To see the game: `godot --path . -s tools/shot.gd -- <out.png> [frames]` saves a screenshot; read it.
- `sim/` is the whole game state and a fixed 60 Hz tick. Plain `RefCounted` only: no Node, scene, Input or rendering, deterministic (the sim's seeded `rng`, no `randf()` or wall-clock time).
- `view/` only reads sim state; input becomes sim commands (`build`, `upgrade`, `sell`, `target`). Never mutate sim state from the view.
- Keep `.tscn` files minimal and build node trees in code so scenes stay diffable. Use static typing in GDScript.
- Feel/balance tunables live in one place (`sim/tuning.gd` when it exists). The user judges feel by playing; don't change the numbers unasked.
- Must feel like a game, not an app window: no OS cursor tricks needed on desktop, but web export must disable page scroll, context menu, selection and pinch zoom.
- Comments: only where a dev would otherwise break something; one short plain line. Explanations go in docs/.
