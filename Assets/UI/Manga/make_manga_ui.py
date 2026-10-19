"""
Manga Action UI kit  ->  transparent PNGs for Roblox

    python make_manga_ui.py            (writes the PNGs next to this file)

Every image is WHITE (+ black ink where it has an outline) so Roblox can recolour
it with ImageColor3: white takes the tint, black ink stays black.

  halftone.png       128x128 tileable dot screentone           (ScaleType Tile)
  halftone_fade.png  512x512 dots shrinking away from a corner (Stretch)
  speedlines.png     1024x1024 radial speed lines, clear centre
  sunburst.png       1024x1024 alternating rays (spin it behind art)
  burst.png          1024x620 action burst, white fill + ink outline
  pow.png            256x256 small impact star, white fill + ink outline
  inkframe.png       128x128 hand-inked border, 9-slice  SliceCenter 36,36,92,92
  cardframe.png      192x192 card outline + corner tag, 9-slice SliceCenter 64,64,128,128
                     (white tag takes the rarity colour, the ink border stays black)
  paper.png          256x256 tileable paper grain (very subtle)
"""
import math, os, random
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
SS = 4                      # supersampling for smooth edges
INK = (17, 17, 17, 255)
WHITE = (255, 255, 255, 255)
random.seed(3)

def canvas(w, h):
    return Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))

def save(img, name, w, h):
    img.resize((w, h), Image.LANCZOS).save(os.path.join(HERE, name))
    print("wrote", name)

# ------------------------------------------------------------------ halftone tile
def halftone():
    w = h = 128
    im = canvas(w, h); d = ImageDraw.Draw(im)
    step, r = 16, 3.4
    for row in range(-1, h // step + 2):
        for col in range(-1, w // step + 2):
            # square grid with every other row shifted half a step: repeats every 128px
            x = col * step + (step / 2 if row % 2 else 0)
            y = row * step
            d.ellipse([(x - r) * SS, (y - r) * SS, (x + r) * SS, (y + r) * SS], fill=WHITE)
    save(im, "halftone.png", w, h)

# ------------------------------------------------------------------ halftone corner fade
def halftone_fade():
    w = h = 512
    im = canvas(w, h); d = ImageDraw.Draw(im)
    step = 18
    for row in range(0, h // step + 2):
        for col in range(0, w // step + 2):
            x = col * step + (step / 2 if row % 2 else 0)
            y = row * step
            # distance from the top-right corner, 0..1
            t = math.hypot(w - x, y) / (w * 1.15)
            r = max(0.0, 1 - t) ** 1.6 * step * 0.55
            if r > 0.6:
                d.ellipse([(x - r) * SS, (y - r) * SS, (x + r) * SS, (y + r) * SS], fill=WHITE)
    save(im, "halftone_fade.png", w, h)

# ------------------------------------------------------------------ speed lines
def speedlines():
    w = h = 1024
    im = canvas(w, h); d = ImageDraw.Draw(im)
    cx, cy = w / 2, h / 2
    n = 150
    for i in range(n):
        a = (i + random.random() * 0.6) / n * math.tau
        inner = random.uniform(0.30, 0.46) * w
        outer = 0.75 * w
        width = random.uniform(0.004, 0.016)
        a1, a2 = a - width, a + width
        pts = [(cx + math.cos(a) * inner, cy + math.sin(a) * inner),
               (cx + math.cos(a1) * outer, cy + math.sin(a1) * outer),
               (cx + math.cos(a2) * outer, cy + math.sin(a2) * outer)]
        d.polygon([(x * SS, y * SS) for x, y in pts], fill=WHITE)
    save(im, "speedlines.png", w, h)

# ------------------------------------------------------------------ sunburst
def sunburst():
    w = h = 1024
    im = canvas(w, h); d = ImageDraw.Draw(im)
    cx, cy, R = w / 2, h / 2, w * 0.75
    rays = 24
    for i in range(rays):
        a0 = i / rays * math.tau
        a1 = (i + 0.5) / rays * math.tau
        d.polygon([(cx * SS, cy * SS),
                   ((cx + math.cos(a0) * R) * SS, (cy + math.sin(a0) * R) * SS),
                   ((cx + math.cos(a1) * R) * SS, (cy + math.sin(a1) * R) * SS)], fill=WHITE)
    save(im, "sunburst.png", w, h)

# ------------------------------------------------------------------ bursts
def star_points(cx, cy, rx, ry, spikes, jitter, inner=0.72, rot=-math.pi / 2):
    pts = []
    for i in range(spikes * 2):
        a = rot + i / (spikes * 2) * math.tau
        k = 1.0 if i % 2 == 0 else inner
        k *= 1 + random.uniform(-jitter, jitter)
        pts.append((cx + math.cos(a) * rx * k, cy + math.sin(a) * ry * k))
    return pts

def burst(name, w, h, spikes, outline, jitter=0.12, inner=0.72):
    im = canvas(w, h); d = ImageDraw.Draw(im)
    pts = star_points(w / 2, h / 2, w / 2 - outline * 1.5, h / 2 - outline * 1.5, spikes, jitter, inner)
    big = [(x * SS, y * SS) for x, y in pts]
    d.polygon(big, fill=INK)
    # shrink towards the centre for the white fill (leaves an even ink outline)
    cx, cy = w / 2 * SS, h / 2 * SS
    fill = []
    for x, y in big:
        dx, dy = x - cx, y - cy
        L = math.hypot(dx, dy) or 1
        k = max(0.0, (L - outline * SS) / L)
        fill.append((cx + dx * k, cy + dy * k))
    d.polygon(fill, fill=WHITE)
    save(im, name, w, h)

# ------------------------------------------------------------------ ink frames (9-slice)
def wobbly_rect(d, x0, y0, x1, y1, width, wob):
    """A hand-inked rectangle outline: each side is a slightly wavy thick line."""
    def side(p, q):
        n = 40
        pts = []
        for i in range(n + 1):
            t = i / n
            x = p[0] + (q[0] - p[0]) * t
            y = p[1] + (q[1] - p[1]) * t
            nx, ny = -(q[1] - p[1]), (q[0] - p[0])
            L = math.hypot(nx, ny) or 1
            off = math.sin(t * math.pi * 3 + random.random()) * wob
            pts.append((x + nx / L * off, y + ny / L * off))
        for a, b in zip(pts, pts[1:]):
            wv = width * random.uniform(0.85, 1.15)
            d.line([(a[0] * SS, a[1] * SS), (b[0] * SS, b[1] * SS)], fill=INK, width=int(wv * SS))
            d.ellipse([(b[0] - wv / 2) * SS, (b[1] - wv / 2) * SS, (b[0] + wv / 2) * SS, (b[1] + wv / 2) * SS], fill=INK)
    c = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
    for i in range(4):
        side(c[i], c[(i + 1) % 4])

def inkframe():
    w = h = 128
    im = canvas(w, h); d = ImageDraw.Draw(im)
    wobbly_rect(d, 9, 9, w - 9, h - 9, 7, 0.9)
    save(im, "inkframe.png", w, h)

def cardframe():
    w = h = 192
    im = canvas(w, h); d = ImageDraw.Draw(im)
    tag = 58
    # white corner tag (takes the rarity colour), then the ink border on top
    d.polygon([(8 * SS, 8 * SS), ((8 + tag) * SS, 8 * SS), (8 * SS, (8 + tag) * SS)], fill=WHITE)
    d.line([((8 + tag) * SS, 8 * SS), (8 * SS, (8 + tag) * SS)], fill=INK, width=4 * SS)
    wobbly_rect(d, 8, 8, w - 8, h - 8, 8, 0.7)
    save(im, "cardframe.png", w, h)

# ------------------------------------------------------------------ paper grain
def paper():
    w = h = 256
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = im.load()
    for _ in range(2600):
        x, y = random.randrange(w), random.randrange(h)
        a = random.randint(10, 28)
        px[x, y] = (60, 50, 40, a)
    d = ImageDraw.Draw(im)
    for _ in range(70):   # short fibres
        x, y = random.uniform(0, w), random.uniform(0, h)
        ang = random.uniform(0, math.tau); L = random.uniform(4, 14)
        for dx in (-w, 0, w):
            for dy in (-h, 0, h):
                d.line([(x + dx, y + dy), (x + dx + math.cos(ang) * L, y + dy + math.sin(ang) * L)],
                       fill=(70, 60, 50, random.randint(10, 22)), width=1)
    im = im.filter(ImageFilter.GaussianBlur(0.4))
    im.save(os.path.join(HERE, "paper.png")); print("wrote paper.png")

if __name__ == "__main__":
    halftone(); halftone_fade(); speedlines(); sunburst()
    burst("burst.png", 1024, 620, 14, 14, jitter=0.16, inner=0.74)
    burst("pow.png", 256, 256, 10, 9, jitter=0.18, inner=0.6)
    inkframe(); cardframe(); paper()
