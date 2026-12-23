# The rich style

The game's art, in `art/rich/`: far-future, techno-gothic soldiers, war-beasts and living plants with full walk cycles, attack animations, aimed weapons and sprite effects, on the decks of a fortress-ship. Everything is drawn by scripts in `tools/pixel/rich/`; never edit the PNGs. The first art set (`art/pixel/`, [pixel-art.md](pixel-art.md)) is still there as the old style.

- The game starts in this style. `godot --path . -- style=old` starts it in the old one, and F10 flips between them during a run.
- `godot --path . -s tools/pack_demo.gd -- pack=humans|beasts|plants` shows a pack squad by squad (left and right change squad, space pauses, F10 flips, Escape quits). `scene=NAME out=DIR secs=6 skip=2 fps=30` saves frames instead of opening for play; a beast or plant scene is named by its base unit's id.
- `tools/squad_shot.gd -- out.png hall 10 guard` for a screenshot; `style=old` for the old art.

## How it should look

1. **Six steps per material** (outline, deep, shade, mid, light, glint) from `RAMPS` in `core.py`. Lights lean yellow or cyan. Each part is outlined in its own material's darkest step, which `Fig` does by itself; plain ink is only for eyes, mouths and slits.
2. **Every body part is its own small object**, shaded on its own, with a dark line where one covers another (`rim=True`).
3. **Texture in clusters of 1 to 3 pixels** that say what the material is: fur tufts, plates, bark, scales. Smooth things stay smooth, with the detail in one place.
4. **One brightest spot per sprite**: an eye, a visor, a glowing sac, a rune, a muzzle.
5. **Read at a glance.** Big clear head, a silhouette you can name, weapon or jaws clear of the face. Check it at 2x, not only at 5x. Things that come in crowds get fewer tones.
6. **Not real life.** Nothing should look like a plain animal, plant or vehicle. Think StarCraft II and Warhammer 40,000 for mood: war gear, bone, glow, scars, relics, banners. The designs, emblems and names are our own; never copy a unit from those games or trace a sprite.
7. **Allies are never green skin with purple**: that is the enemy.
8. **Light or heavy shows.** Light units: small or medium (canvas 24 or less), cloth, leather, skin, hide or leaf, faces bare, no metal plate. Heavy units: medium or big (24 or more), plate, shell, stone or thick bark, the head small in the shoulders.
9. **A path is the same creature** as its base with other colours, armour, horns and gear, told apart at a glance.
10. **Each faction has its own colours**, so a glance says whose a unit is:
    - **Humans:** gunmetal plate and grey cloth, nothing else on large areas. Colour comes in small parts: gold trim, red cloth, and one light per unit (cyan, fire, red or purple) that says what its weapon does. Ramps `mech`, `mech_dark`, `mech_pale`, `cloth`, `cloth_dark`, `cloth_drab`.
    - **Beasts:** brown, rust and red hides, warm grey shell (`beast_shell`, `beast_coal`), bone, and amber or red light. Hides may differ; the shell, bone and light tie them together. No teal or mint.
    - **Plants:** bark, moss and leaf, one flower colour each, sap-gold or rune-blue light. Green is theirs alone: `tests/squad_check.gd` fails a Human or Beast that wears it.
    - A module sets `PACK.dress` in `build()` so shared metals (`steel`, `iron`, `stone`) come out in the faction's own greys.
11. Faces right. The game mirrors it. Nothing is turned at run time; turned things are drawn turned.

## How it should move

- Walk: 6 to 8 frames. Legs carry the motion; the trunk keeps one pose and rises a pixel as the legs pass. Tails, capes, leaves and feelers lag behind.
- Attack: a wind-up that pulls back, a blow that overshoots, a recovery. Big shapes move many pixels between frames.
- Things fade by shrinking or breaking up (`dither` in `fx.py`), not by turning see-through.

## Drawing it

`python -I tools/pixel/rich/build.py [module ...]` writes a module's PNGs and its own manifest, so modules can be built apart. `python -I tools/pixel/rich/preview.py MODULE out.png [kind,kind]` makes contact sheets without building; `fx:MODULE` shows its effect sheets.

| File in `tools/pixel/rich/` | Holds |
| --- | --- |
| `core.py` | `RAMPS`; `Fig` (a figure that may reach outside its canvas: `g` ASCII patches, `limb`, `ball`, `box`, `dot`); `Tool` (a thing turned to any angle about its grip); `PACK.add(kind, n, cell, anims, tip, ...)` |
| `rig.py` | the jointed person: legs, arms, bob, and the fighting styles `swing`, `gun`, `stream`, `throw`, `cast`, `bow` |
| `humans.py` | soldiers as gear on the rig: `armor` (heavy plate on the big body), `soldier` (light, in cloth), `adept` (robed) |
| `machines.py` | tanks, dreadnoughts, trikes, hover guns, the war engine, dropships |
| `structures.py` | turrets, stone, the hive (a living crystal) and its shot, the three zombie looks, the brute |
| `beasts.py`, `plants.py` | their packs |
| `icons.py` | HUD icons, artifacts, room features, the nest, floor and wall pieces |
| `fx.py` | the shared effect sheets, and `sheet(name, cell, rows, ...)` for a module's own |

ASCII patches: each ramp passed to `g` owns a block of six letters in turn, `012345`, `Aabcde`, `Ffghij`, `Kklmno`, `Ppqrst`, `Uuvwxy` (line, deep, shade, mid, light, glint). `#` is ink, `W` white, space and `.` nothing.

`n` is the base canvas: how big the kind stands on the board (16 art pixels to a tile), feet on its bottom row. `cell` is the frame, larger, with the base canvas in its middle, so horns, wings and swings have room. Both must be even.

## Files

- `<kind>.png`: a square cut of the first frame, for icons. `<kind>_sheet.png`: every frame in a row.
- `<module>.json`: per kind the canvas, the cell, where each animation starts and how long it is, and where shots leave (`tip`; `aims`, one per gun angle; `s_tip` in its second mode), from the canvas centre.
- Animations: `idle`, `walk`, `wind` (the wind-up), `hit` (blow or shot, 3 frames), `rest`, `hold` (aiming between shots), `loop` (streaming, healing). A name ending `@0`..`@4` is aimed at -60, -30, 0, 30 or 60 degrees. `s_idle`, `s_wind`, `s_hit` are its second mode (sieged, burrowed). A missing one falls back to `idle`.
- `fx/*.png` with `fx/<module>.json`: rows are materials or nine directions (straight up to straight down), columns are frames. A module's sheet names must be its own (`shot_beasts`, not `shot`).

## In the game

- `view/rich.gd` loads and draws; `Rich.has(kind)` is false while the style is off.
- `Anim.clip` picks the animation and frame from the unit's state, the sim's wind-up and the time since its last blow. `Anim.gait` paces the walk, and footstep dust keeps to it.
- `view/flair.gd` extends `view/attacks.gd` and replaces its effects. `view/looks/<pack>.gd` says what each kind fires, how it cuts and what colour it lands in; the fields are listed in `view/looks/humans.gd`. Kinds without an entry keep the old effect.
- `view/kits.gd` shows what single units do: circles, traps, fields, beams that lift, drones, burrowed bodies. Ability icons for these are in `icons_new.py`.
- `view/rich_floor.gd` paints the ground (deck plates, wall faces, hull, pads, creep) once per change of room, from the colours in `view/ui.gd`.
- `view/title_fight.gd` is the fight behind the title page, drawn from the same art; it runs no sim.
- Nothing here touches the sim. `tests/squad_check.gd` fails when a unit, turret, feature, artifact or icon has no rich art, or a unit has no attack look: add both with any new kind.
