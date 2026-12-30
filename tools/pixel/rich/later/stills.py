"""Pictures of the designs kept for later, for docs/zombie-designs.md. Nothing of this is built into the game.

python -I tools/pixel/rich/later/stills.py
"""
import importlib, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "..", "docs", "images", "later")
NAMES = ("legion", "pale_king", "churchyard", "hulk_railings")

for name in NAMES:
    im = importlib.import_module(name).still().render(460, 170)
    im = im.crop(im.getbbox())
    page = Image.new("RGB", (im.width * 3 + 48, im.height * 3 + 48), (58, 50, 46))
    big = im.resize((im.width * 3, im.height * 3), 0)
    page.paste(big, (24, 24), big)
    page.save(os.path.join(OUT, name + ".png"))
    print(name, im.size)
