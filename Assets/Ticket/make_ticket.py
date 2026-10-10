"""
Renaissance-fair / carnival ticket  ->  transparent PNG (no text)

    python make_ticket.py out.png

Red ticket with a scalloped (bitten) outline, a gold contour line, a rounded
parchment panel and a stub split by a gold dashed perforation. Only a few
symbols: gold stars in the corners, three striped pavilion tents with
pennants, and two red stars on the stub. Colors and sizes are at the top.
"""
import math, io, sys
import numpy as np
import cairosvg
from PIL import Image, ImageFilter

OUT = sys.argv[1] if len(sys.argv) > 1 else "ticket.png"
W, H = 1600, 700

# ---- palette -------------------------------------------------------
RED_TOP, RED_BOT = "#c8191c", "#a21215"     # ticket body
DKRED = "#8f1216"                           # outlines
GOLD, DKGOLD = "#f3b020", "#b97c0e"         # trim, stars
CREAM, PARCH_IN, PARCH_OUT = "#fbf3dc", "#f8ecc6", "#ecd49c"
BROWN = "#6a3f14"

# ---- what to draw (set False to remove) ---------------------------
SHOW_TENTS       = True
SHOW_CORNER_STARS = True
SHOW_STUB_STARS  = True

# ---- ticket shape --------------------------------------------------
XL, XR, YT, YB = 50, 1550, 50, 650   # bounding box of the ticket
RC = 52      # radius of the quarter-circle bite in each corner
BR = 46      # radius of the three bites down each side
A  = 58      # straight bit between a corner and its nearest bite
G  = 52      # straight bit between two bites
DG = 22      # how far inside the edge the gold line runs
GS = 52      # how deep the gold line's waves swing inwards (past DG)
Hh = YB - YT

# ---- layout --------------------------------------------------------
PANEL_Y0, PANEL_Y1 = 112, 590
MAIN_X0, MAIN_X1 = 155, 1195
STUB_X0, STUB_X1 = 1249, 1445
DIV_X = 1222                          # perforation

def star(cx, cy, R, ratio=0.48, n=5, rot=-90):
    pts = []
    for i in range(n * 2):
        a = math.radians(rot + i * 180 / n)
        r = R if i % 2 == 0 else R * ratio
        pts.append(f"{cx + r * math.cos(a):.1f},{cy + r * math.sin(a):.1f}")
    return " ".join(pts)

# ---- outline: concave quarter circles in the corners + 3 bites per side
bites, y = [], RC + A
for _ in range(3):
    bites.append((y, y + 2 * BR)); y += 2 * BR + G

o = [f"M{XL+RC},{YT}", f"H{XR-RC}", f"A{RC},{RC} 0 0 0 {XR},{YT+RC}"]
for a, b in bites:
    o += [f"V{YT+a}", f"A{BR},{BR} 0 0 0 {XR},{YT+b}"]
o += [f"V{YB-RC}", f"A{RC},{RC} 0 0 0 {XR-RC},{YB}", f"H{XL+RC}", f"A{RC},{RC} 0 0 0 {XL},{YB-RC}"]
for a, b in reversed(bites):
    o += [f"V{YT+b}", f"A{BR},{BR} 0 0 0 {XL},{YT+a}"]
o += [f"V{YT+RC}", f"A{RC},{RC} 0 0 0 {XL+RC},{YT}", "Z"]
OUTLINE = " ".join(o)

# ---- gold contour: follows the edge, waves between pointed cusps
sc = math.sqrt((RC + DG) ** 2 - DG ** 2)
cusp = [sc, (bites[0][1] + bites[1][0]) / 2, (bites[1][1] + bites[2][0]) / 2, Hh - sc]
def wave_r(chord):
    return (chord * chord / 4 + GS * GS) / (2 * GS)
g = [f"M{XL+sc:.2f},{YT+DG}", f"H{XR-sc:.2f}", f"A{RC+DG},{RC+DG} 0 0 0 {XR-DG},{YT+sc:.2f}"]
for i in range(3):
    r = wave_r(cusp[i + 1] - cusp[i])
    g.append(f"A{r:.2f},{r:.2f} 0 0 0 {XR-DG},{YT+cusp[i+1]}")
g += [f"A{RC+DG},{RC+DG} 0 0 0 {XR-sc:.2f},{YB-DG}", f"H{XL+sc:.2f}",
      f"A{RC+DG},{RC+DG} 0 0 0 {XL+DG},{YB-sc:.2f}"]
for i in (2, 1, 0):
    r = wave_r(cusp[i + 1] - cusp[i])
    g.append(f"A{r:.2f},{r:.2f} 0 0 0 {XL+DG},{YT+cusp[i]}")
g += [f"A{RC+DG},{RC+DG} 0 0 0 {XL+sc:.2f},{YT+DG}", "Z"]
GOLDLINE = " ".join(g)

# ---- pavilion tent -------------------------------------------------
def tent(cx, base, w, h, n, pole, flag_w, flag_h, uid):
    ax, ay = cx, base - h
    sil = (f"M{ax},{ay} Q{cx-w*0.22:.1f},{base-h*0.36:.1f} {cx-w},{base} H{cx+w} "
           f"Q{cx+w*0.22:.1f},{base-h*0.36:.1f} {ax},{ay} Z")
    s = [f'<clipPath id="t{uid}"><path d="{sil}"/></clipPath><g clip-path="url(#t{uid})">']
    ext = w * 1.25
    for i in range(n):
        x0 = cx - ext + i * (2 * ext / n); x1 = cx - ext + (i + 1) * (2 * ext / n)
        s.append(f'<polygon points="{ax},{ay} {x0:.1f},{base} {x1:.1f},{base}" fill="{RED_TOP if i % 2 == 0 else CREAM}"/>')
    s.append(f'<rect x="{cx-w-6}" y="{base-14}" width="{2*w+12}" height="14" fill="{GOLD}"/>')
    s.append(f'<line x1="{cx-w-6}" y1="{base-14}" x2="{cx+w+6}" y2="{base-14}" stroke="{DKGOLD}" stroke-width="2.5"/>')
    s.append('</g>')
    s.append(f'<path d="{sil}" fill="none" stroke="{DKRED}" stroke-width="3.5" stroke-linejoin="round"/>')
    top = ay - pole
    s.append(f'<line x1="{ax}" y1="{ay}" x2="{ax}" y2="{top}" stroke="{BROWN}" stroke-width="4.5" stroke-linecap="round"/>')
    fx, fy = ax + 2, top
    s.append(f'<polygon points="{fx},{fy} {fx+flag_w},{fy+3} {fx+flag_w*0.78:.1f},{fy+flag_h/2:.1f} {fx+flag_w},{fy+flag_h-3} {fx},{fy+flag_h}" '
             f'fill="{RED_TOP}" stroke="{DKGOLD}" stroke-width="3" stroke-linejoin="round"/>')
    s.append(f'<circle cx="{ax}" cy="{ay}" r="8" fill="{GOLD}" stroke="{DKGOLD}" stroke-width="2.5"/>')
    return "".join(s)

def panel(x0, x1):
    w = x1 - x0; h = PANEL_Y1 - PANEL_Y0
    return (f'<rect x="{x0}" y="{PANEL_Y0}" width="{w}" height="{h}" rx="54" fill="{CREAM}"/>'
            f'<rect x="{x0+16}" y="{PANEL_Y0+16}" width="{w-32}" height="{h-32}" rx="40" fill="url(#parch)" stroke="{DKRED}" stroke-width="9"/>')

cx_main = (MAIN_X0 + MAIN_X1) / 2
cx_stub = (STUB_X0 + STUB_X1) / 2
def gold_star(x, y):
    return f'<polygon points="{star(x, y, 38)}" fill="{GOLD}" stroke="{DKGOLD}" stroke-width="3" stroke-linejoin="round"/>'
def red_star(x, y):
    return f'<polygon points="{star(x, y, 34)}" fill="{RED_TOP}" stroke="{DKRED}" stroke-width="3" stroke-linejoin="round"/>'
CORNER_STARS = "".join(gold_star(x, y) for x in (MAIN_X0 + 92, MAIN_X1 - 92) for y in (PANEL_Y0 + 92, PANEL_Y1 - 92)) if SHOW_CORNER_STARS else ""
STUB_STARS = (red_star(cx_stub, PANEL_Y0 + 90) + red_star(cx_stub, PANEL_Y1 - 90)) if SHOW_STUB_STARS else ""
TENTS = (tent(cx_main - 138, PANEL_Y1, 78, 126, 6, 36, 48, 30, 1) + tent(cx_main + 138, PANEL_Y1, 78, 126, 6, 36, 48, 30, 2)
         + tent(cx_main, PANEL_Y1, 96, 162, 8, 44, 58, 36, 3)) if SHOW_TENTS else ""
svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">
<defs>
  <linearGradient id="body" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{RED_TOP}"/><stop offset="1" stop-color="{RED_BOT}"/></linearGradient>
  <radialGradient id="parch" cx="50%" cy="45%" r="75%"><stop offset="0" stop-color="{PARCH_IN}"/><stop offset="1" stop-color="{PARCH_OUT}"/></radialGradient>
  <clipPath id="mainclip"><rect x="{MAIN_X0}" y="{PANEL_Y0}" width="{MAIN_X1-MAIN_X0}" height="{PANEL_Y1-PANEL_Y0}" rx="54"/></clipPath>
</defs>
<path d="{OUTLINE}" fill="url(#body)"/>
<path d="{GOLDLINE}" fill="none" stroke="{GOLD}" stroke-width="7" stroke-linejoin="round"/>
<line x1="{DIV_X}" y1="86" x2="{DIV_X}" y2="614" stroke="{GOLD}" stroke-width="8" stroke-dasharray="20 12"/>
{panel(MAIN_X0, MAIN_X1)}
{panel(STUB_X0, STUB_X1)}
<g>
  {CORNER_STARS}
  {STUB_STARS}
</g>

<g clip-path="url(#mainclip)">
  {TENTS}
</g>
</svg>'''

# mask of the parchment areas, so only they get the aged-paper finish
def mask_rect(x0, x1):
    return (f'<rect x="{x0+22}" y="{PANEL_Y0+22}" width="{x1-x0-44}" height="{PANEL_Y1-PANEL_Y0-44}" rx="34" fill="white"/>')
mask_svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}"><rect width="{W}" height="{H}" fill="black"/>'
            f'{mask_rect(MAIN_X0, MAIN_X1)}{mask_rect(STUB_X0, STUB_X1)}</svg>')

S = 2
img = Image.open(io.BytesIO(cairosvg.svg2png(bytestring=svg.encode(), output_width=W*S, output_height=H*S))).convert("RGBA")
mask = Image.open(io.BytesIO(cairosvg.svg2png(bytestring=mask_svg.encode(), output_width=W*S, output_height=H*S))).convert("L")

arr = np.asarray(img).astype(np.float32)
m = np.asarray(mask.filter(ImageFilter.GaussianBlur(3)), dtype=np.float32) / 255.0
edge = 1 - np.asarray(mask.filter(ImageFilter.GaussianBlur(34)), dtype=np.float32) / 255.0
h, w = m.shape
rng = np.random.default_rng(3)
def noise(div):
    return np.asarray(Image.fromarray((rng.random((h // div, w // div)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC),
                      dtype=np.float32) / 255.0
mottle = 0.05 * (noise(120) - 0.5) + 0.025 * (noise(30) - 0.5)
grain = rng.normal(0, 1, (h, w)).astype(np.float32)
tone = 1 + m * (mottle - 0.10 * edge) + 0.010 * grain
arr[..., :3] = np.clip(arr[..., :3] * tone[..., None], 0, 255)
out = Image.fromarray(arr.astype(np.uint8), "RGBA").resize((W, H), Image.LANCZOS)
out.save(OUT)
out.resize((512, round(512 * H / W)), Image.LANCZOS).save(OUT.replace(".png", "_512.png"))
print("[ticket] wrote", OUT)
