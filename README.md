# Screep - Lantern Grove

Defend the lantern shrine for 15 waves. Tap open ground to build a device, then press play. Tap a device to upgrade or sell it. Target rubies, copper urns, gravestones and stone pillars to earn coins and clear new building sites.

The Storm Grimoire fires quick bolts, the Frost Bell slows groups and the Ember Brazier deals splash damage. The Rift Stone ignores armor, the Dawn Altar reveals hidden enemies and the Fortune Jar earns interest. Defeating enemies scores 10 points per bounty coin.

![Lantern Grove](docs/images/grove.png)

## Map editor

Press E or click Edit map. New opens a blank 12 by 8 grid. Drag Path from the portal toward the shrine, or click successive turns. Click an existing path tile to trim back to it. Routes cannot cross themselves or objects. Erase removes objects or cuts the path. The stone pillar needs a free 2 by 2 patch. Z undoes one stroke. Escape cancels and resumes the previous run.

Save & play replaces the single local slot at `user://grove-map.json` and starts a fresh run. On relaunch, use Edit map > Load > Save & play to replay it. Original restores the bundled layout in the editor. Custom shrines occupy one tile. Monsters follow rounded bends with the same timing as the grid route.

Run `python art/make_art.py` to rebuild the seeded meadow, repeating clay texture and UI with skia-python. The shader in `view/trail.gdshader` renders the banks along the editable route. Regenerating terrain leaves the illustrated sprites untouched. Rocks and dead trees pay 45 and 150 coins respectively.

## Sprite pipeline

The 24 cutouts are drawn in code. Edit paths, colors and ink seams in `art/cutouts.py`. Run `python art/cutouts.py` with skia-python to render the three source sheets in `art/masters/`, then run `godot --headless --path . -s art/bake.gd` to rebuild the game textures. No image generation service is needed. The importer maps each used cell to a stable sprite name and reserves a 48-texel margin. Its RGB channels extend the fill beyond the edge for clean mipmaps. Alpha encodes signed distance, so the baked PNGs are shader inputs and will look different from the original art in an image viewer.

Use `Art.inked` on a canvas with `Art.ink_material()` to draw these textures. Tune `Art.BORDER_PX` in `view/art.gd`. The same shader renders the map editor, previews and game. The test below measures expansion of the four silhouette bounds at five sizes, using a real GPU viewport.

```
godot --path . -s tests/ink_check.gd -- outline-check.png
```

## Run it yourself

Needs [Godot 4.8](https://godotengine.org/download) (`winget install GodotEngine.GodotEngine`).

```
godot --path .                            # play
godot --path . -e                         # open the editor
godot --headless --path . -s tests/check.gd        # balance + rules check, plays the room headlessly
godot --headless --path . -s tests/input_check.gd  # taps through the real scene
python art/make_art.py                             # redraw terrain and UI (pip install skia-python)
```
