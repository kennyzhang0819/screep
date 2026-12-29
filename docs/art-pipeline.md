# Art pipeline: AI pixel-art sprites for Pixel Bonk

Research note, Dec 2026. Prices and licence terms come from third-party summaries and change often; re-check each vendor page before paying. Facts I could not confirm are marked "unverified".

## 1. Legal and IP reality

The idea was: feed StarCraft II unit art into an image generator, get pixel art, snap it to a grid. Do not do this for anything beyond a private throwaway.

- StarCraft II art, models and unit designs are Blizzard's copyrighted work, and the names and logos are trademarks. Blizzard's trademark guidelines allow its marks only for activities its policies expressly grant, such as fan sites and custom maps ([Blizzard trademark guidelines](https://www.blizzard.com/legal/38fd0408-8431-469a-99bc-2cd9eb9462c8)).
- Image-to-image from an SC2 render keeps the silhouette, pose and design of the source. Pixelating it does not change that. It is a derivative work, and the output carries the source's rights problem.
- Blizzard's custom-game terms have historically claimed ownership of content made with its tools. Coverage of the SC2 EULA says maps belong to Blizzard ([PC Gamer on Blizzard's ownership claims](https://pcgamer.com/blizzards-claim-that-it-owns-warcraft-3-mods-isnt-just-the-standard-fine-print)). Blizzard has also said that derivative games reusing its name, art or characters would belong to it ([Slashdot summary](https://games.slashdot.org/story/20/01/29/2231200/blizzard-now-claims-full-copyright-for-player-mode-custom-game-mods)). Treat that as a signal, not a legal reading.
- Enforcement has happened. A fan SC2 MMO video was taken down in 2011 ([The Register](https://www.theregister.co.uk/2011/01/20/world_of_starcraft_mmo/)).
- I did not find a current Blizzard fan-content policy that covers a standalone game. Blizzard's competition licence says that if a right isn't granted in another Blizzard policy, it doesn't exist ([Community Competition License](https://eu.blizzard.com/en-gb/company/legal/community-competition-license.html)). Assume no permission.
- Many generator terms also forbid uploading content you don't have rights to.

What is tolerable:
- A private prototype that is never shared, posted, streamed or committed to a public repo. Even then, delete the files.

Safe path:
1. Write a text description for each Pixel Bonk unit: role, silhouette, palette, a few distinguishing features. Make the units original, with their own names and shapes.
2. Generate from text only. Never feed in SC2 renders, screenshots or sprites.
3. If you need a pose reference, use generic ones: a stick-figure pose, your own rough sketch, or a plain 3D mannequin. Do not use a game's model.
4. Keep a `docs/art-prompts.md` log of prompt and seed per unit, so provenance is clear.
5. Do not name Blizzard characters or units in prompts. Prompting "Marine style" invites a lookalike.

The existing Fluent Emoji set (MIT-licensed) stays as the placeholder until the pipeline below is ready.

## 2. Tools (2026)

| Tool | Top-down / directions | Animation | Style control | Licence of output | Price |
|---|---|---|---|---|---|
| [Retro Diffusion](https://astropulse.itch.io/retrodiffusion) (Aseprite extension plus web/API) | Reported 8-direction rotations; top-down support unverified | Walk cycles and similar, API only per a [commenter](https://itch.io/post/10805770), about $0.07 per clip per [TechBloat](https://www.techbloat.com/software/retro-diffusion/) | Low-res grids, deliberate palettes, single-pixel outlines (vendor claim; palette consistency across a batch unverified) | Commercial use stated by the maker; licence file ships in the extension, read it | Aseprite extension is a one-time purchase, listed at $65 or more. Images about $0.03 to $0.06 each |
| [PixelLab](https://pixellab.ai/pixellab-api) | 4 and 8 direction characters, 48 and 64 px sizes | Per-direction animation | Reference-based "pro" mode | Check the terms (unverified) | API about $0.01 per 4-direction character at 48 px, about $0.013 for 8-direction; pro mode $0.08 to $0.15. Subscriptions reported at about $9 to $50 a month, with conflicting figures |
| [Scenario](https://scenario.com/pricing) | Whatever you train it on | Not core | Train a custom model on your own art; strongest consistency tool here | Commercial rights only on paid plans; free-plan assets are not covered per [Scenario help](https://help.scenario.com/en/articles/pricing-plans/) | Starter about $15 a month; custom training reported at a higher tier |
| [Leonardo](https://leonardo.ai/pricing/) | Pixel preset, no real grid | No | Weak consistency | Paid plans keep ownership and commercial rights; free tier is non-commercial | About $10 to $12 a month and up |
| Stable Diffusion / Flux plus pixel-art LoRA (local) | You prompt for it | Via ControlNet/img2img, fiddly | Fixed seed plus LoRA plus palette quantization | Depends on the base model and LoRA licence; read each | Free, needs a GPU |
| Aseprite (editor) | Manual | Manual | Palette, tiles, CLI export | Yours | One-time purchase |

My pick: PixelLab or Retro Diffusion for the base sprites because they output at pixel scale, then your own post-processing (section 3) so that every unit passes through the same gate. Use Scenario only if you want a trained house style and have 10+ hand-made reference sprites of your own.

Always check the current terms for "can I ship this commercially" and "is the AI output copyrightable". Copyright for purely AI-generated images is uncertain in many jurisdictions. Hand cleanup in Aseprite helps your position and quality both.

## 3. Forcing a true grid

AI "pixel art" is usually a high-res image with fuzzy pixels of uneven size. Fix it in this order:

1. Detect the pixel scale, or skip detection if the tool outputs at native size.
2. Downscale with nearest or mode sampling to the target size (32x32 for infantry, 48x48 for heavies).
3. Quantize to a fixed palette (Resurrect 64 or Endesga 32, both on [Lospec](https://lospec.com/palette-list)).
4. Binarize alpha (no semi-transparent pixels).
5. Remove isolated noise pixels.
6. Add a 1 px outline.
7. Snap the sprite to the same foot anchor in every frame.

Existing tools:
- [unfake.js](https://ai-tldr.dev/tools/unfake-js/) (MIT): detects scale, offers several downscale methods, fixed palette from a hex list, alpha binarization, noise and jaggy cleanup. A Python/Rust port is [`unfake` on PyPI](https://pypi.org/project/unfake/).
- [proper-pixel-art](https://pypi.org/project/proper-pixel-art/): `pixelate(image, num_colors=16)`.
- [perfectPixel](https://github.com/harjeb/perfectPixel): refines messy AI pixel art.
- Aseprite CLI (`aseprite -b in.png --palette pal.png --color-mode indexed --save-as out.png`; check flags for your version).

Pillow sketch, which assumes the input is already roughly the right art and you just need to force it. Untested; run with `python -I` on untrusted inputs.

```python
from PIL import Image, ImageFilter
import numpy as np

SIZE = 32
def load_palette(path):            # one hex colour per line, e.g. from Lospec
    return [tuple(int(l.strip()[i:i+2], 16) for i in (0, 2, 4))
            for l in open(path) if l.strip()]

def snap(src, dst, pal):
    im = Image.open(src).convert("RGBA")
    im = im.crop(im.getbbox())                      # trim empty border
    s = SIZE / max(im.size)
    im = im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))),
                   Image.BOX)                       # average, then hard-quantize below
    canvas = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    canvas.paste(im, ((SIZE - im.width) // 2, SIZE - im.height - 1))  # feet anchored
    a = np.array(canvas)
    alpha = a[..., 3] >= 128                        # binarize alpha
    pa = np.array(pal, dtype=np.int32)
    d = ((a[..., None, :3].astype(np.int32) - pa) ** 2).sum(-1)
    a[..., :3] = pa[d.argmin(-1)]                   # nearest palette colour
    a[..., 3] = np.where(alpha, 255, 0)
    # drop pixels with no opaque neighbour (noise)
    op = alpha.astype(np.uint8)
    nb = sum(np.roll(np.roll(op, dy, 0), dx, 1)
             for dy in (-1, 0, 1) for dx in (-1, 0, 1)) - op
    a[(nb == 0) & alpha] = 0
    out = Image.fromarray(a)
    # 1px outline in the darkest palette colour
    dark = min(pal, key=sum)
    m = np.array(out)[..., 3] > 0
    ring = (np.roll(m, 1, 0) | np.roll(m, -1, 0) | np.roll(m, 1, 1) | np.roll(m, -1, 1)) & ~m
    o = np.array(out); o[ring] = (*dark, 255)
    Image.fromarray(o).save(dst)
```

Known gaps: `np.roll` wraps at the edges (keep a 1 px margin, which the foot offset does). For art generated at 512 px or more, run unfake first so the fuzzy pixels collapse correctly, then this script. Quantizing each frame independently can flicker; share one palette and compare frames visually.

## 4. Godot 4 integration

- Project Settings: Rendering > Textures > Default Texture Filter = Nearest. Enable "Snap 2D Transforms to Pixel" and leave "Snap 2D Vertices to Pixel" off ([forum thread on the difference](https://forum.godotengine.org/t/difference-between-snap-2d-vertices-to-pixel-and-snap-2d-transforms-to-pixel/78642)). Import PNGs with Filter off, Mipmaps off, and compress Lossless.
- Pixel Bonk draws in code (`view/squad_view.gd`, `view/ui.gd`), so skip Sprite2D nodes. Load a sheet into an `AtlasTexture` or call `draw_texture_rect_region()` with a source rectangle. `view/sprites.gd` already exists for sprite drawing and is the place to extend.
- Frame layout per unit: a single row of 4 frames, `idle`, `walk_a`, `walk_b`, `attack`. Alternate `walk_a` and `walk_b` by distance travelled, not time, so units stop sliding.
- Facing: for top-down, draw one side-facing sprite and flip horizontally for left or right. That is the cheap version, and it is enough for 25 units. Add an 8-direction sheet only for a few heroes or turreted vehicles. 4-direction costs 4x generations and 8-direction 8x. A turret on a vehicle can be a separate rotating sprite.
- Draw positions: round to whole pixels in the view only. Sim coordinates stay untouched, which keeps the determinism rule in CLAUDE.md.
- Team colour: author the sprite with a magenta mask region (or a designated palette slot), then use a shader with a `sampler2D palette : filter_nearest`. Write `filter_nearest` on every sampler, because shader samplers ignore the project default ([forum](https://forum.godotengine.org/t/my-shader-is-making-my-pixel-art-blurry/113763)). A ready-made starting point is [Advanced Palette (Godot 4)](https://godotshaders.com/shader/advanced-palette-godot-4/). Allies use blue, enemies red. One shader and one material serves every unit.
- Display scale: render at integer zoom only. The current free zoom blurs pixel art, so snap zoom to 1x, 2x, 3x or draw the world into a low-res viewport and scale it up.
- Selection rings, hit flashes and projectiles stay as code-drawn shapes in `view/fx.gd`. Do not mix anti-aliased vectors with 32 px sprites without checking how they look together.

## 5. Recommended plan: about 25 units and 5 enemy kinds (30 sprites)

Rough numbers; they assume 2 to 4 attempts per usable sprite.

| Phase | Work | Time | Cost |
|---|---|---|---|
| 0. Spec | One-page style guide: 32x32 (48x48 for heavies), palette (Endesga 32 or Resurrect 64), light from top-left, 1 px dark outline, magenta team mask. Write one text description per unit | 3 to 4 h | $0 |
| 1. Style test | 5 units in PixelLab and Retro Diffusion, compare, pick one. Check output licence text | 3 h | under $10 |
| 2. Base sprites | 30 sprites, side-facing, 3 to 4 candidates each | 6 to 8 h | about $5 to $20 on API pricing, or one month of subscription |
| 3. Pipeline | Script from section 3, plus a batch folder runner and a contact-sheet preview PNG | 3 h | $0 |
| 4. Frames | 3 extra frames per unit (walk_a, walk_b, attack): 90 more sprites. Use the tool's animation feature where it exists, otherwise hand-edit by shifting limbs by 1 px in Aseprite | 8 to 12 h | about $10 to $30 |
| 5. Godot | `sprites.gd` atlas loader, palette shader, integer zoom, replace emoji draws, update the squad checks | 4 to 6 h | $0 |
| 6. Polish | Hand cleanup of the worst 20% in Aseprite (about $20 one-time if you don't own it) | 4 to 6 h | $20 |

Total: about 30 to 40 hours of mixed work, $50 to $150 in tools. Most of that is the human eye judging candidates, not generation.

Order of work: do enemies first (one melee kind exists now, so it is a good test), then the 6 most-drawn general units, then heroes. Keep emoji as the fallback for any unit without a sprite, so the game stays playable throughout.

Risks:
- Style drift across batches. Fix with one seed or reference image plus one palette, and re-run the whole set through the gate.
- Animation quality. Cut it to 2 frames if needed.
- Licence terms change. Archive a copy of the terms page on the day you generate.
- Copyrightability of pure AI output. Hand-edit the final sprites and keep your prompt log.

## Sources

- [Blizzard trademark guidelines](https://www.blizzard.com/legal/38fd0408-8431-469a-99bc-2cd9eb9462c8)
- [Blizzard community competition licence](https://eu.blizzard.com/en-gb/company/legal/community-competition-license.html)
- [PC Gamer on Warcraft 3 mod ownership](https://pcgamer.com/blizzards-claim-that-it-owns-warcraft-3-mods-isnt-just-the-standard-fine-print)
- [Slashdot on Blizzard custom game copyright](https://games.slashdot.org/story/20/01/29/2231200/blizzard-now-claims-full-copyright-for-player-mode-custom-game-mods)
- [The Register on the SC2 MMO takedown](https://www.theregister.co.uk/2011/01/20/world_of_starcraft_mmo/)
- [Retro Diffusion on itch.io](https://astropulse.itch.io/retrodiffusion), [TechBloat summary](https://www.techbloat.com/software/retro-diffusion/)
- [PixelLab API](https://pixellab.ai/pixellab-api)
- [Scenario pricing](https://scenario.com/pricing), [Scenario help](https://help.scenario.com/en/articles/pricing-plans/)
- [Leonardo pricing](https://leonardo.ai/pricing/)
- [unfake.js](https://ai-tldr.dev/tools/unfake-js/), [unfake on PyPI](https://pypi.org/project/unfake/), [proper-pixel-art](https://pypi.org/project/proper-pixel-art/), [perfectPixel](https://github.com/harjeb/perfectPixel)
- [Godot forum: snap transforms vs vertices](https://forum.godotengine.org/t/difference-between-snap-2d-vertices-to-pixel-and-snap-2d-transforms-to-pixel/78642), [Godot forum: blurry shader](https://forum.godotengine.org/t/my-shader-is-making-my-pixel-art-blurry/113763), [Advanced Palette shader](https://godotshaders.com/shader/advanced-palette-godot-4/)
