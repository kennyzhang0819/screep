# Pixel art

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
  back leg steps back). The game alternates the two when present. Humanoids and the zombie have one.
- `art/pixel/_sheet.png` and `_sheet_dark.png`: every sprite at 4× on white and on dark, grouped by
  pack, with walk frames beside their kind. Look at both after any change.

## Adding or redrawing a unit

1. Open `tools/pixel/roster.py` and find its pack's section.
2. Draw it one of two ways:
   - an ASCII grid (one letter per pixel from the palette, `.` transparent) passed to `grid(rows, n)`;
   - shapes on a `Pen(n)`: `r` rectangle, `p` points, `poly`, `e` ellipse, `l` line, `g` an ASCII
     patch (space keeps, `.` clears).
   Finish with `.done()` (adds the outline) and `add("<kind>", image)`.
3. A path variant starts from its base: `grid(recolor(BASE, {...}))` or the base's drawing function with
   other colours, then `g`/`r`/`p` for the new gear.
4. For a walk frame, add the kind to `WALKERS` with the row where the legs start, the column between
   the legs and the column range to move.
5. Run `python -I tools/pixel/roster.py`. It rewrites every PNG in `art/pixel/` (old ones are deleted),
   the two sheets, and warns about any kind missing or at the wrong size.
