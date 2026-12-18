"""
Second step after make_icons.py: trim each icon to its drawing, then centre it
on a square with the same small margin, so every icon fills its HUD tile or
currency pill by the same amount.

    python fit_icons.py [folder]        (needs Pillow; rewrites the PNGs in place)
"""
import os, sys
from PIL import Image

NAMES = ("play", "party", "warp", "quests", "coin", "gem", "ticket")
SIZE, MARGIN = 512, 0.04  # final size; empty border on each side, as a share of SIZE

folder = sys.argv[1] if len(sys.argv) > 1 else os.path.dirname(os.path.abspath(__file__))
for name in NAMES:
    path = os.path.join(folder, name + ".png")
    im = Image.open(path).convert("RGBA")
    im = im.crop(im.getbbox())
    side = max(im.size)
    square = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    square.paste(im, ((side - im.width) // 2, (side - im.height) // 2))
    inner = round(SIZE * (1 - 2 * MARGIN))
    out = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    out.paste(square.resize((inner, inner), Image.LANCZOS), ((SIZE - inner) // 2,) * 2)
    out.save(path)
    print("fitted", path)
