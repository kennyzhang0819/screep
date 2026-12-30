# The rich style

The game's art, in `art/rich/`: far-future, techno-gothic soldiers, war-beasts and living plants with full walk cycles, attack animations, aimed weapons and sprite effects, on the decks of a fortress-ship. Everything is drawn by scripts in `tools/pixel/rich/`; never edit the PNGs. The first art set (`art/pixel/`, [pixel-art.md](pixel-art.md)) is still there as the old style.

- The game starts in this style. `godot --path . -- style=old` starts it in the old one, and F10 flips between them during a run.
- `godot --path . -s tools/pack_demo.gd -- pack=humans|beasts|plants` shows a pack squad by squad (left and right change squad, space pauses, F10 flips, Escape quits). `scene=NAME out=DIR secs=6 skip=2 fps=30` saves frames instead of opening for play; a beast or plant scene is named by its base unit's id.
- `tools/squad_shot.gd -- out.png hall 10 guard` for a screenshot; `style=old` for the old art.

## Hard rules

The owner's, and no design is shown or built that breaks one of them. [good-art.png](images/good-art.png) has units that are right; look at it at full size before drawing anything, and put every new drawing beside it.

1. **Everybody is seen from the side and faces right,** toward the enemy: head, chest, arms and feet. Nobody faces the screen, no small one, no boss, no spirit, no mask, no eye. The test: mirrored, it must look like another picture. What is the same on its left and its right is an emblem and not a creature. Only buildings may stand square.
2. **A body, not a symbol.** It has weight, stands or flies on something, leans toward the enemy, and one sees how it walks and with what it hits. No floating icons, robes without a body, plain cubes, stars, rings or eyes.
3. **Small units as in Terraria:** few pixels, each one placed; a big clear head, one weapon or feature one can name, three or four materials of five or six tones, a dark outline in the material's own colour, one bright spot. No lines one pixel thin that lead nowhere.
4. **Large units are rich all over:** the body goes through sections that change (hide, plate, bone, moss, cloth, wounds), each part a thing of its own that overlaps the next, texture in clusters of 1 to 3 pixels. No large area of one colour, no plain tubes, balls or triangles, no joints of circles. The Titan, the Dragon, the Mammoth and the Crawler are the measure.
5. **Small mouths, few teeth** (see Faces), and **nothing built on anybody's back**.
6. **One finished thing before many:** a new family begins with one small unit and one large, finished and beside the units there are. The rest comes once the owner likes these.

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

## Sizes

The scale is StarCraft II's, pushed a little further apart: a Cruiser fills the picture of about 25 Archers, a Howitzer 8, a Mammoth 17 wolves. `tools/pixel/rich/sizes.py` says how big every kind is made, as a multiple of the size its drawing was written at; change a number there and rebuild its module.

- A drawing is resized by drawing it again, not by stretching the picture (`resize.py`): limbs, bodies, plates and leaves (functions marked `@brush`) are redone at the new size, rows of letters are stretched with smoothed corners. An art pixel is the same size on every unit.
- **Small things stay small:** outlines, eyes, rivets, windows and sparks keep their pixels. That is what makes the body round them look huge. Loose spots of up to three pixels count as such.
- A head that has to be right at its final size is drawn at that size, with the brushes of `kit.py`, and joined on with `native(fn, grip)` (`beasts.py`): the Mammoths' and the Pack Alpha's. The resizer leaves it alone, but it turns and moves with the body. Brow, deep-set eye, cheek, furrowed snout, jaw; no layer hung under the face.
- Giants have small heads (`PART`). Mark a head that is drawn straight on the figure with `f.part("head", joint)`; one with an eye of its own is known by it.
- Big plates get seams and rivets, big skins folds and warts, big tracks thick links, by themselves.
- A light unit's canvas is at most 25 pixels, a heavy one's at least 23, heroes aside. `tests/squad_check.gd` checks that, and the scale.
- `r` in the pack JSON is the body and has to follow: about 0.35 for a soldier, 0.8 for a tank, 1.2 to 1.5 for the giants. Feet stand on the ground the body holds (`rise` in `view/squad_view.gd`), nearer bodies are drawn over farther ones, and big ones take longer strides, shake the floor and fall like houses (`view/flair.gd`).

## Faces

A face that is slightly wrong is the first thing anyone sees. The rules are learned from how Terraria draws its creatures. A face has to make sense within its own class; the classes do not share one.

- **Humans** are one people, so they share one face: a nose, one small eye, no mouth. Hats, hair and beards tell them apart. `rig.face` draws the head, `rig.look` puts the eye on last. Hoods are hollow with one small light in them, helms have one slit under the brow.
- **Beasts are different animals, and each family has the face of its animal.** Do not make them alike. What ties them together is colour: amber or red light, bone teeth. So far:
  - one eye with a pupil under a brow: wolves, bears, rhinos, mammoths, quillbacks, snappers (a hooked beak), bats (tall ears, a snub nose, needles), the lion (its mane right round to the chin), eagle, dragon, Devourer
  - a bank of eyes over tusks: toads
  - a round lamp of an eye and no pupil: bees, wasps, moths, the Flesh Tailor's lens
  - embers with no pupil, under a shell or a brow: burrowers, nests (three over a long snout), the Sporecap, the Brood Matron, the Titan (a boar-ape under a lintel of stone)
  - a coal in a bare skull: the Plague Grub
- **Plants have no face.** Each has one light instead: a seam of sap, the heart of a flower, a lantern.
- **Zombies** are one family and share one face; see below.
- **Specials and machines** have a gem, a lens, a slit or a lamp. The scapegoat is an animal and keeps its eye.

For all of them:

1. **Nobody looks at the screen.** Every head is a profile that faces right, toward the enemy, with one eye; mouths open forward. Two eyes in a side view look like a mistake. A great eyeball has its pupil at the front edge. Only the toads are turned a little toward us, and flowers have no face to turn.
2. **Use the eyes in `EYES`** (`core.py`) where one fits: `f.eye(x, y, name)`, or `eye=(x, y, name)` on a head that turns, so that it never smears. `beast_big/red` is the same eye with another iris, for hides amber would be lost on.
3. **Small mouths, few teeth.** A mouth is shut or nearly so, one or two tusks at most; no rows of long teeth, no gaping jaw, no light in it. Big teeth look odd, not frightening: the menace is in arms, weapons, eyes and size. Where older beasts show teeth, they stand apart, with lip or gum between: a row of single black and white pixels reads as noise.
4. **No heavy yellow lid over a sideways slit**, and no black box round a lone eye.
5. **No faces as ornaments** on gear: no skull badges, no grinning grates. A trophy skull is drawn side on, with one socket.

### The zombies' face

One can tell a zombie by its face alone, whatever its body is ([zombie-faces.png](images/zombie-faces.png)). The model is the plain Zombie:

- **Eye:** one, white, upright, large: about a quarter of the head's height, in its front half, just above the middle. The pupil is red and at the front edge. `zombie` on heads up to 10 pixels, then `zombie_3`, `zombie_4`, `zombie_5` in `EYES`.
- **Brow:** one dark line right over the eye, a dark ring round the rest of it.
- **Skull:** round, high behind the brow, a stub of a nose, hollow cheeks, an underjaw that comes a little forward.
- **Skin:** the ramp `rot`, on the head, whatever the body has: lighter than the bodies of the big ones, so that in a crowd each head is one light spot.
- **Mouth:** short, shut, a dark line with one tooth over the lip.

`zombie_head` in `zombie_brush.py` draws it for heads from 11 pixels up. Hat, hair, scar, strap, cowl, body and tool make each himself, and one feature may be his own: the Seer's one great eye, the Ghoul's bald bone of a scalp, the Lurker's hood, the Crawler's long tan head with two more eyes and a sewn mouth (of the family it has eye and brow, not skull and skin), the Brute's low crown.

### The orcs' face

The forest's people ([orcs.png](images/orcs.png)), drawn by `orcs.py`, share one face from the Grunt to the Warlord: a low skull that runs flat into a heavy brow, a small yellow eye deep under it, a pug nose, a long ear swept back, an underjaw that stands out past the lip with one tusk, red paint across the cheek. Skin is the ramp `o_skin`, an earthy olive, away from the zombies' green; with it black iron, raw hide, fur, bone and rope, and one accent, red. `face()` draws it for the small ones, `orc_head` for the big. Hair, hat and beard tell them apart.

### The hunters under the ice

The people of the snow share wet blue-black hide, pale fur, bone, ice that is nearly grey, and one light from magenta to amber; no head is like another. The Picker has a long skull with a crest swept back, the Lampling is all jaw with two teeth standing up, the Lancer's face is a wall of bone with ice packed on it, the Ice Ray's a flat wedge, the Lamp Hunter wears a cracked mask over the brow and hangs his lamp before it. The ramps are `s_hide`, `s_belly`, `s_fur`, `s_bone`, `s_ice` and `s_lamp`; what the lamp falls on turns warm (`lit`).

### The dragons' face

The inferno's brood ([dragons.png](images/dragons.png)) shares a mask of pale bone over brow and nose, ringed horns, an ember eye deep under the brow and small shut jaws with one tooth; behind the mask is hide, along the throat plates with heat between them. Hides are obsidian (`wyrm_ob`) or smoke (`wyrm_smoke`), with cooled crust (`wyrm_crust`) that cracks into heat; the one strange colour is the teal of their wings (`wyrm_web`), which nobody else wears. Horns, build and hide tell them apart: Slag is low, dark and under crust, Cinder tall, pale and long in the neck. `skull()` in `dragon_brush.py` draws it for all but the Whelp and Slag, who have theirs written out.

## How it should move

- **A part keeps its size, number and colours in every frame; only the pose changes.** Draw each part once, for the plain form and the other one (`s_`), and move, turn or bend it. What goes underground is hidden by the ground (`Fig.ground`), not made smaller.
- Walk: 6 to 8 frames. Legs carry the motion; the trunk keeps one pose and rises a pixel as the legs pass. Tails, capes, leaves and feelers lag behind.
- Attack: a wind-up that pulls back, a blow that overshoots, a recovery. Big shapes move many pixels between frames.
- Things fade by shrinking or breaking up (`dither` in `fx.py`), not by turning see-through.

## Drawing it

`python -I tools/pixel/rich/build.py [module ...]` writes a module's PNGs and its own manifest, so modules can be built apart. `python -I tools/pixel/rich/preview.py MODULE out.png [kind,kind]` makes contact sheets without building; `fx:MODULE` shows its effect sheets.

`python -I tools/pixel/rich/steady.py [kind,...]` lists the built kinds whose frames differ most from their idle ones in colours and area. It only says where to look: flashes, explosions and thrown-up earth count as well.

| File in `tools/pixel/rich/` | Holds |
| --- | --- |
| `core.py` | `RAMPS`; `Fig` (a figure that may reach outside its canvas: `g` ASCII patches, `limb`, `ball`, `box`, `dot`); `Tool` (a thing turned to any angle about its grip); `PACK.add(kind, n, cell, anims, tip, ...)` |
| `rig.py` | the jointed person: legs, arms, bob, and the fighting styles `swing`, `gun`, `stream`, `throw`, `cast`, `bow` |
| `humans.py` | soldiers as gear on the rig: `armor` (heavy plate on the big body), `soldier` (light, in cloth), `adept` (robed) |
| `machines.py` | tanks, dreadnoughts, trikes, hover guns, the war engine, dropships |
| `structures.py` | turrets, stone, the hive (a living crystal) and its shot, the three zombie looks |
| `beasts.py`, `plants.py` | their packs |
| `beast_dragon.py`, `beast_dragon_forms.py` | the Dragon, drawn at its final size: the wings spread and fold at their joints, trunk and plates are drawn once and moved |
| `beast_rhino.py`, `beast_rhino_relief.py` | the Rhino, drawn at its final size: back, skull, club and locks are drawn once and only moved, the legs are one relief with the trunk |
| `beast_titan.py` | the Titan, drawn at the size he has in the game: parts drawn once and stamped, so that only the pose changes. Its brushes for angular pieces (slabs, tufts, cracks) are in `beast_titan_brush.py` |
| `zombie_brush.py` | what the big zombies are made of, on top of the Titan's brushes: `flesh` (one relief of several forms), `patch`, `meat`, `ribs`, `stitch`, and what is nailed into it: `tomb`, `board`, `plate`, `chain`, `shelf` |
| `orcs.py`, `orc_sketches.py` | the orcs, at their final size, and the black shapes they were chosen from. The small ones are pixels in letters, swung as they are (`swung`); the Warlord's parts are drawn turned about their joints (`Here`), arms and legs of two bones. `build` refuses to run if the first frame of `idle` is not the approved still, and notes where the eye is in every frame (`eyes`) |
| `ice_hunter.py`, `ice.py`, `ice_sheet.py`, `later/snow_shapes.py` | the hunters from under the ice, at their final size ([snow-family.png](images/snow-family.png), [snow-clips.png](images/snow-clips.png)): the Lamp Hunter, his kin with the effects of Frost, the sheets to look at, and the black shapes they were chosen from. The boss is drawn from the same points in every pose, moved by `Here`: his trunk turns about the hind end and an arm bends as one piece of space. The small ones are letters cut into parts (`cut`), each with what it needs behind the next (`under`). `build` refuses as with the orcs. `eyes` are their lamps, for sparks and threads (`view/extras/ice.gd`) |
| `dragons.py`, `dragon_rig.py` | all the dragons do, their fire and their face for the HUD. Each is drawn once as a still (`dragon_whelp.py`, `dragon_drake.py`, `dragon_wyvern.py`, `dragon_nest.py`, `dragon_bull.py`: Slag, `dragon_lean.py`: Cinder; brushes in `dragon_brush.py`), and `cut` names its parts as it is drawn. The rig takes those pixels and only moves, turns or bends them: legs of two bones that find their knee, necks and tails along a line, wings whose skin is stretched between their fingers. `build` refuses to run if the first frame of `idle` is not the approved still. `dragons_sheet.py` makes the picture for the owner, `dragon_shapes.py` has the black shapes they were chosen from |
| `later/` | designs that are kept for later and built into nothing ([zombie-designs.md](zombie-designs.md)) |
| `zombie_hulk.py`, `zombie_crawler.py`, `zombie_brute.py`, `zombie_small.py` | the Hulk with his bell, the Crawler (torsos strung on a line that each pose bends), the Brute, the Bloater and the Gravecaller, and the horde's face for the HUD, all drawn at their final size: parts drawn once and stamped, only the pose changes |
| `unit_ambulance.py`, `unit_bomber.py`, `unit_flyer_plates.py` | two flyers drawn at their final size, and their plates, jets and muzzle fire. What turns (wings, jets, the great gun) is drawn from its corners at a few fixed tilts |
| `unit_bear.py` | the Brute Bear, drawn at its final size with the brushes of the Rhino |
| `unit_seed_gate.py` | the Seed Gate, drawn at its final size: husks, door and wings are the same parts shut and open |
| `unit_rover.py`, `unit_battle_bus.py`, `unit_thunderer.py` | machines drawn at their final size out of cut plates, with the brushes of `unit_ground_brush.py`: every part is drawn once and stamped, only arms, legs and wheels turn. The Battle Bus has a `rail` (the battlement), which is laid over its riders |
| `icons.py` | HUD icons, artifacts, room features, the nest, floor and wall pieces |
| `missions.py` | what only missions need: bases, the Lantern, beacons, pods and the Bell |
| `missions_more.py` | three of the great halls, the icons of rolls, and the lamps by the stairs |
| `annexes.py` | nine more buildings of the commanders; the halls among them are drawn small and made bigger by `sizes.py` |
| `town_marshal.py`, `town_shepherd.py`, `town_fence.py` | what else each of them builds: miners, pumps, houses. They stand wall to wall, so nothing leaves its ground sideways and little rises over it |
| `commands.py` | the icons of orders (move, hold, patrol, ...): one bone-grey tone for all, big plain shapes, no second colour. Abilities keep their colours |
| `fx.py` | the shared effect sheets, and `sheet(name, cell, rows, ...)` for a module's own |

ASCII patches: each ramp passed to `g` owns a block of six letters in turn, `012345`, `Aabcde`, `Ffghij`, `Kklmno`, `Ppqrst`, `Uuvwxy` (line, deep, shade, mid, light, glint). `#` is ink, `W` white, space and `.` nothing.

`n` is the base canvas: how big the kind stands on the board (16 art pixels to a tile), feet on its bottom row. `cell` is the frame, larger, with the base canvas in its middle, so horns, wings and swings have room. Both must be even.

## Files

- `<kind>.png`: a square cut of the first frame, for icons. `<kind>_sheet.png`: every frame in a row.
- `<module>.json`: per kind the canvas, the cell, where each animation starts and how long it is, and where shots leave (`tip`; `aims`, one per gun angle; `s_tip` in its second mode), from the canvas centre. `up` is how far a kind stands out over its canvas, `s_up` in its second mode: bars go above that. `eyes`: the eye in every cell of the sheet, for what burns there (`Rich.eye`, `view/extras/orcs.gd`).
- Animations: `idle`, `walk`, `run` (a charge, for who has one: the Rhino), `wind` (the wind-up), `hit` (blow or shot, 3 frames), `rest`, `hold` (aiming between shots), `loop` (streaming, healing). `set` is the change from the plain form to the other one (sieging, digging in, unfolding), played backwards on the way back; nothing round a unit counts it down. `call` is a gate that opens, lets somebody out and shuts (`_calling` in `view/squad_view.gd` starts it before they are there). A slow gun (two seconds a shot or more) shows its reload with `wind`, if that has four frames; a melee kind with a clip `lift` raises its weapon with it while it rests between blows. `cast` is played once at an ability (its fifth frame, the foot on the ground, 0.14 s after the event), and `call` also at an orc's war cry, and over and over while a Lampling holds somebody (`Anim.play`). `fall` and `rise` are the pair of dragons going down, lying there (its last frame) and getting up, `broke` what is left of their nest (`view/extras/dragons.gd`). A name ending `@0`..`@4` is aimed at -60, -30, 0, 30 or 60 degrees. `s_idle`, `s_wind`, `s_hit` are its second mode (sieged, burrowed). A missing one falls back to `idle`.
- `fx/*.png` with `fx/<module>.json`: rows are materials or nine directions (straight up to straight down), columns are frames. A module's sheet names must be its own (`shot_beasts`, not `shot`).

## In the game

Commanders dress whole armies in one look: `army_*.py`, `Rich.army` and [missions/commanders.md](missions/commanders.md).

- `view/rich.gd` loads and draws; `Rich.has(kind)` is false while the style is off.
- `Anim.clip` picks the animation and frame from the unit's state, the sim's wind-up and the time since its last blow. `Anim.gait` paces the walk, and footstep dust keeps to it.
- A `cast` clip reaches its fifth frame, the blow, after 0.14 s (`Anim.LANDS`), or after `lands` seconds if the `cast` event has that field, as the Lamp Hunter's smash: its first four frames then last as long as that, and dust, cracks and shake come with the fifth.
- **Dust has the colour of the land.** Whatever feet, wheels, blows and burrows stir up is `"earth"`, and the stones they throw `"grit"`: never a material by name. `DUST` in `view/arena.gd` says which rows of the sheets of dust and puffs those are in each arena (snow, sand, ash, brown earth), and `Rich.land` holds the one that is on. The library is told the same rows by `view/painter.gd`. A look's own `dust` is what flies off whoever is hit, and keeps its colour.
- **The one light of a body does not fade.** A kind with `lights` in its manifest (boxes in each cell, made by `boxes` in `tools/pixel/rich/ice.py`) shows those pixels at full strength while it is undetected and its body is see-through: `Rich.draw_lights`, and `body` in `paint.rs`.
- **What holds a body is drawn straight after it, in the order of bodies**, so that whoever stands in front of him is in front of it too: `on_bug` of an extra, called on the kits of the side that laid it on him, for whom its `gripped` names.
- `view/flair.gd` extends `view/attacks.gd` and replaces its effects. `view/looks/<pack>.gd` says what each kind fires, how it cuts and what colour it lands in; the fields are listed in `view/looks/humans.gd`. Kinds without an entry keep the old effect.
- Portraits (shop, card, army) show the whole unit, scaled so that all have the same padding (`face` in `view/mission_hud.gd`). They are the one thing not drawn at whole-number scales, so they are averaged down to screen pixels once and kept.
- `view/kits.gd` shows what single units do: circles, traps, fields, beams that lift, drones, burrowed bodies. Ability icons for these are in `icons_new.py`.
- `view/rich_floor.gd` paints the ground (deck plates, wall faces, hull, pads) once per change of room, from the colours in `view/ui.gd`.
- `view/title_fight.gd` is the fight behind the title page, the giants of two packs (`CAST`) on one of the arenas, other ones every time; it is drawn from the same art and runs no sim.
- Nothing here touches the sim. `tests/squad_check.gd` fails when a unit, turret, feature, artifact or icon has no rich art, or a unit has no attack look: add both with any new kind.
