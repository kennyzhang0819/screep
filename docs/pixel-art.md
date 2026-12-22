# Pixel art

This is the first art set, now the "old style" (`-- style=old`, or F10 in a run). The game draws the set in `art/rich/` by default: see [rich-style.md](rich-style.md).

Squad defense draws its units, bugs, turrets, the stone wall and the hive from small hand-drawn PNGs
in `art/pixel/`, one per kind. Every sprite is drawn by one script, `tools/pixel/roster.py`; never edit
the PNGs by hand.

## Rules

- **One pixel size.** The game draws every art pixel at the same screen size: 16 art pixels = 1 floor
  tile. A sprite's canvas size is how big it looks, so bigger units get bigger canvases, never scaled-up
  art.
- **Canvas from body radius** `r` (tiles, from the pack JSON; a path without `r` uses its base's):
  `r <= 0.55` → 16×16, `<= 0.8` → 24×24, `<= 1.1` → 32×32, bigger → 48×48. The figure fills about
  `16 * 2r` pixels of width. Turrets and stone are 16×16 (they sit on a plate the game draws); the hive
  is 24×24. The script warns when a sprite's size doesn't match its `r`.
- **Facing right.** The game mirrors sprites to face left. Side or 3/4-front view.
- **Outline.** A 1-px dark outline (`k`, `#1b1626`) around every sprite. `outline()` adds it to any
  transparent pixel touching a coloured pixel, so new art can be drawn fill-only.
- Light from the top-left (lighter left/top edges, darker right/bottom), no anti-aliasing, transparent
  background.
- **Colour language.** Allies wear clean team-ish colours (blues, steel, greens, warm skin). Enemies use
  green skin with purple clothes or purple shells, so they never read as allies.
- **Paths are the same unit.** A path variant keeps its base's silhouette, pose, body and face, and
  changes gear: armour colour and shape, helmet, weapon, trim, cape, spikes, a glow, a pack on the back.
  Never a different creature. Heroes and base units are distinct designs.

## Palette

| key | colour | use | key | colour | use |
|---|---|---|---|---|---|
| `k` | #1b1626 | outline, ink | `h` | #2c2438 | darkest fill, visors |
| `w` | #f4f0e8 | white | `l` | #c9d1dc | light steel |
| `g` | #aab6c6 | steel | `G` | #5f6a7e | steel shade |
| `x` | #6b6f78 | iron | `X` | #3e414a | iron shade |
| `s` | #f2c29b | skin | `S` | #c8835c | skin shade |
| `r` | #e0453f | red | `R` | #8c2438 | red shade |
| `b` | #3f78e0 | team blue | `B` | #253f8e | blue shade |
| `y` | #f5c84c | gold | `Y` | #b37a25 | gold shade |
| `f` | #ffe07a | hot yellow | `q` | #d9a05a | tan |
| `n` | #9a6440 | brown | `N` | #5a3824 | brown shade |
| `e` | #62c46a | green | `E` | #2e6e3c | green shade |
| `z` | #8ccf96 | zombie skin, bile | `Z` | #4b8158 | its shade |
| `p` | #8a55c8 | enemy purple | `P` | #50307e | its shade |
| `o` | #f29038 | orange | `O` | #a8501e | orange shade |
| `c` | #7fe0f0 | glow cyan | `C` | #2f8aa8 | teal |
| `m` | #e96fa0 | pink | `u` | #bfe8ff | ice |
| `v` | #c9a2f2 | magic lavender | `T` | #ead7a4 | sand |
| `H` | #433857 | dusk purple (enemy dark) | | | |

Extend it sparingly; add the key to `P` in the script and to this table.

## Files and names

- `art/pixel/<kind>.png`: the kind id exactly as in the pack JSON or `view/sprites.gd` (`guard.png`,
  `combat_medic.png`, `basic.png`, `lightning.png`, `hive.png`).
- `art/pixel/<kind>_1.png`: an optional second walk frame (the front leg steps forward and lifts, the
  back leg steps back). The game alternates the two when present. Humanoids, the zombie and the walking plants (their roots step) have one.
- `art/pixel/_sheet.png` and `_sheet_dark.png`: every sprite at 4× on white and on dark, grouped by
  pack, with walk frames beside their kind. Look at both after any change.
- `art/pixel/<kind>_atk.png`: the attack pose (the blow, the shot, the heal), and optionally
  `<kind>_atk1.png`, the wind-up before it. Drawn by `tools/pixel/poses.py`; see below.
- `art/pixel/_poses.png`: idle, wind-up and attack side by side for every kind, white half and dark half.

## Attack poses

Every unit holds a pose while it attacks, so a hit reads on the sprite itself: swords raised then
thrust, bows drawn, guns shouldered with a hot muzzle, nozzles braced with a jet of flame, kits raised,
bombs hoisted to throw, wolves lunging with open jaws, bears reared up, rhinos head down, toads and crocs
gaping, bats in the downstroke, vehicles with the barrel kicked back and a puff of smoke.

- Same canvas, palette, outline and facing as the kind's sprite; no new colours. A path's pose is its
  base's pose with its own gear.
- `<kind>_atk.png` is the blow. `<kind>_atk1.png` (optional) is the wind-up: the sword up, the hammer or
  wrench raised, the bomb drawn back behind the head. Melee and throwing units have one; without it the
  wind-up shows the attack pose.
- The game (`Anim.attack_pose`, `Sprites.frame_tex`) shows the wind-up while the sim's `wind` builds,
  the attack pose from the hit until halfway through the recovery, and the attack pose all along while
  a unit streams (cone), heals, or stands holding aim between shots on a target (ranged, lob). Frames
  change only on that state, never on a timer. A kind without the PNGs keeps its standing sprite
  (the transports, hauler / skiff / freighter, have none on purpose).
- To add a pose on top of a finished roster sprite (heroes, single-image kinds), `over(R.SPR[kind])`
  gives a Pen over it.
- Draw them in `tools/pixel/poses.py`, which loads `roster.py` and reuses its palette, helpers and body
  functions. `patched(name=fn)` swaps a roster helper or grid (`sword`, `bow`, `medkit`, `torch`, `WOLF`,
  `howitzer`...) while the roster's own path functions run, so every path's gear lands on the new pose;
  where a pose moves the gear, copy the path function into `poses.py` with the gear moved. Register with
  `put(kind, attack, windup=None)`.
- Run `python -I tools/pixel/poses.py` after `roster.py` (roster keeps the `*_atk*` files but its sprites
  are what the poses are drawn from). It rewrites every `*_atk*.png` and `_poses.png` and warns about
  kinds with no pose. Read `_poses.png` at zoom: each pose should read at 16 px next to its idle sprite.

## Adding or redrawing a unit

1. Open `tools/pixel/roster.py` and find its pack's section.
2. Draw it one of two ways:
   - an ASCII grid (one letter per pixel from the palette, `.` transparent) passed to `grid(rows, n)`;
   - shapes on a `Pen(n)`: `r` rectangle, `p` points, `poly`, `e` ellipse, `l` line, `g` an ASCII
     patch (space keeps, `.` clears).
   Finish with `.done()` (adds the outline) and `add("<kind>", image)`.
3. A path variant starts from its base: `grid(recolor(BASE, {...}))` or the base's drawing function with
   other colours, then `g`/`r`/`p` for the new gear.
4. Every sprite is side-on, facing right (the game only mirrors it). For a walking human, write the
   base as `fn(f)` drawing frame `f` (0 standing, 1 mid-stride, using the `legs`, `face`, `torso`,
   `arm` and `base` helpers) and register it with `human(kind, fn)`, which writes both frames; its
   paths call the base's function and add their gear.
5. Run `python -I tools/pixel/roster.py`. It rewrites every unit PNG in `art/pixel/` (old ones are deleted; the HUD icons and feature PNGs from `icons.py` and the `*_atk*` / `_poses` files from `poses.py` are kept),
   the two sheets, and warns about any kind missing or at the wrong size.

## HUD icons

Commands (`icon_move`, `icon_stop`, `icon_hold`, `icon_attack`), abilities (`icon_<ability name>`, e.g. `icon_siege`), the coin and chip (`icon_coin`, `icon_chip`, 10 px, drawn inline with text) and room features (`plinth`, `shrine`, `high`, `sandbag`, `tar`) are drawn by `tools/pixel/icons.py` in the same palette and outline as the units. Run `python -I tools/pixel/icons.py`; it rewrites them and the contact sheets `_icons.png` / `_icons_dark.png`. A new ability needs an `icon_<name>` there, or its button falls back to its emoji.

## Study sprites

`art/pixel_study/` holds seven example redraws (guard, zombie, sporecaller, bear, howitzer, lightning turret, hive) in a richer style learned from Terraria: outlines tinted per material, six tones per material, each part shaded on its own, texture in 1–3 px clusters. The game does not use them. `tools/pixel/study.py` draws them; to see them in play, write a full art folder and point the screenshot tool at it:

    python -I tools/pixel/study.py --merge <dir>
    godot --path . -s tools/squad_shot.gd -- out.png hall 14 guard,bear art=<dir>

Downloaded reference sprites live in `refs/`, which git ignores. They belong to their makers: study them, never ship or trace them.
