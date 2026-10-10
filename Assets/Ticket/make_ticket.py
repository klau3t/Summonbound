"""
Renaissance-fair / medieval carnival ticket  ->  transparent PNG (no text)

    python make_ticket.py out.png

Parchment ticket with a perforated stub, red-and-cream circus awning, bunting,
a heraldic shield with crossed lances on a sunburst medallion, and harlequin
trim. Colors are at the top; edit and re-run.
"""
import math, random, sys, io
import cairosvg
import numpy as np
from PIL import Image, ImageFilter

OUT = sys.argv[1] if len(sys.argv) > 1 else "ticket.png"
W, H = 1600, 800

RED, DKRED = "#a3201f", "#6e1214"
GOLD, DKGOLD, PALEGOLD = "#d9a62b", "#9a6d12", "#f1d98f"
CREAM, PARCH = "#f6e7bd", "#e8c987"
BLUE, GREEN, BROWN = "#1f5c8a", "#2e7a46", "#5e3f22"
INK = "#3a1d0c"

random.seed(11)
parts = []
def add(s): parts.append(s)

def star(cx, cy, R, r, n=8, rot=-90):
    pts = []
    for i in range(n * 2):
        a = math.radians(rot + i * 180 / n)
        rad = R if i % 2 == 0 else r
        pts.append(f"{cx + rad * math.cos(a):.1f},{cy + rad * math.sin(a):.1f}")
    return " ".join(pts)

def fleur(cx, cy, s, fill=DKRED):
    g = f'<g transform="translate({cx},{cy}) scale({s})" fill="{fill}" stroke="{DKGOLD}" stroke-width="2.5" stroke-linejoin="round">'
    g += '<path d="M0,-80 C26,-48 26,-8 0,22 C-26,-8 -26,-48 0,-80 Z"/>'
    for m in (1, -1):
        g += (f'<path transform="scale({m},1)" d="M-6,12 C-50,-52 -88,-26 -72,14 '
              f'C-62,40 -32,40 -12,24 C-34,26 -50,10 -44,-6 C-32,-14 -16,0 -6,12 Z"/>')
    g += '<rect x="-34" y="24" width="68" height="14" rx="4"/>'
    g += '<path d="M-14,38 C-22,62 -10,78 0,92 C10,78 22,62 14,38 Z"/>'
    return g + '</g>'

# ------------------------------------------------------------------
# ticket outline: rounded rect with half-circle notches (perforation + edges)
# ------------------------------------------------------------------
X0, Y0, X1, Y1, CR, NR, PX = 20, 20, 1580, 780, 36, 34, 1240
outline = (f"M{X0+CR},{Y0} H{PX-NR} A{NR},{NR} 0 0 0 {PX+NR},{Y0} H{X1-CR} "
           f"A{CR},{CR} 0 0 1 {X1},{Y0+CR} V{400-NR} A{NR},{NR} 0 0 0 {X1},{400+NR} V{Y1-CR} "
           f"A{CR},{CR} 0 0 1 {X1-CR},{Y1} H{PX+NR} A{NR},{NR} 0 0 0 {PX-NR},{Y1} H{X0+CR} "
           f"A{CR},{CR} 0 0 1 {X0},{Y1-CR} V{400+NR} A{NR},{NR} 0 0 0 {X0},{400-NR} V{Y0+CR} "
           f"A{CR},{CR} 0 0 1 {X0+CR},{Y0} Z")

add(f'''<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">
<defs>
  <clipPath id="tk"><path d="{outline}"/></clipPath>
  <radialGradient id="parch" cx="50%" cy="48%" r="75%">
    <stop offset="0" stop-color="#f8ebc6"/><stop offset="0.7" stop-color="{PARCH}"/><stop offset="1" stop-color="#d5ab62"/>
  </radialGradient>
  <linearGradient id="goldg" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#f6dc7a"/><stop offset="0.5" stop-color="{GOLD}"/><stop offset="1" stop-color="#a87414"/>
  </linearGradient>
</defs>
<path d="{outline}" fill="url(#parch)"/>
<g clip-path="url(#tk)">''')

# frames
MAIN = (48, 48, 1212, 752)   # x0,y0,x1,y1
STUB = (1268, 48, 1552, 752)
for (a, b, c, d) in (MAIN, STUB):
    add(f'<rect x="{a}" y="{b}" width="{c-a}" height="{d-b}" rx="16" fill="none" stroke="{DKRED}" stroke-width="10"/>')
    add(f'<rect x="{a+11}" y="{b+11}" width="{c-a-22}" height="{d-b-22}" rx="9" fill="none" stroke="{GOLD}" stroke-width="3"/>')
    add(f'<rect x="{a+17}" y="{b+17}" width="{c-a-34}" height="{d-b-34}" rx="6" fill="none" stroke="{DKRED}" stroke-width="1.5" opacity="0.7"/>')
    for (px, py) in ((a, b), (c, b), (a, d), (c, d)):
        add(f'<circle cx="{px}" cy="{py}" r="12" fill="url(#goldg)" stroke="{DKRED}" stroke-width="3"/>')

# ------------------------------------------------------------------
# awning (main + stub), clipped to the inner frame
# ------------------------------------------------------------------
def awning(x0, x1, y0, y1, n, cid):
    w = (x1 - x0) / n
    add(f'<clipPath id="{cid}"><rect x="{x0}" y="{y0}" width="{x1-x0}" height="{y1-y0+60}" rx="12"/></clipPath><g clip-path="url(#{cid})">')
    for i in range(n):
        x = x0 + i * w
        col = RED if i % 2 == 0 else CREAM
        add(f'<path d="M{x:.1f},{y0} H{x+w:.1f} V{y1} A{w/2:.1f},{w/2:.1f} 0 0 1 {x:.1f},{y1} Z" fill="{col}" stroke="{DKGOLD}" stroke-width="3"/>')
        add(f'<circle cx="{x+w/2:.1f}" cy="{y1+w/2-2:.1f}" r="6" fill="url(#goldg)" stroke="{DKRED}" stroke-width="2"/>')
    add(f'<rect x="{x0}" y="{y0}" width="{x1-x0}" height="14" fill="url(#goldg)" stroke="{DKRED}" stroke-width="2"/></g>')
awning(48 + 4, 1212 - 4, 52, 150, 12, "aw1")
awning(1268 + 4, 1552 - 4, 52, 130, 5, "aw2")

# ------------------------------------------------------------------
# bunting across the main section
# ------------------------------------------------------------------
def bez(t, p0, p1, p2):
    return ((1-t)**2*p0[0] + 2*(1-t)*t*p1[0] + t*t*p2[0],
            (1-t)**2*p0[1] + 2*(1-t)*t*p1[1] + t*t*p2[1])
P0, P1, P2 = (92, 232), (630, 330), (1168, 232)
add(f'<path d="M{P0[0]},{P0[1]} Q{P1[0]},{P1[1]} {P2[0]},{P2[1]}" fill="none" stroke="{BROWN}" stroke-width="5"/>')
flags = [RED, GOLD, BLUE, GREEN]
N = 14
for i in range(N):
    t = (i + 0.5) / N
    x, y = bez(t, P0, P1, P2)
    # slope for a slight tilt
    x2, y2 = bez(min(1, t + 0.01), P0, P1, P2)
    ang = math.degrees(math.atan2(y2 - y, x2 - x))
    col = flags[i % 4]
    add(f'<g transform="translate({x:.1f},{y:.1f}) rotate({ang:.1f})">'
        f'<path d="M-30,0 H30 L0,74 Z" fill="{col}" stroke="{DKGOLD}" stroke-width="3" stroke-linejoin="round"/>'
        f'<path d="M-30,0 H30 L24,14 H-24 Z" fill="{PALEGOLD}" opacity="0.55"/>'
        f'<circle cx="0" cy="30" r="5" fill="{PALEGOLD}"/></g>')

# ------------------------------------------------------------------
# medallion: sunburst + rings + pearls  (center 630,520)
# ------------------------------------------------------------------
CX, CY, R = 630, 520, 172
add(f'<clipPath id="med"><circle cx="{CX}" cy="{CY}" r="{R}"/></clipPath><g clip-path="url(#med)">')
rays = 28
for i in range(rays):
    a0 = math.radians(i * 360 / rays); a1 = math.radians((i + 1) * 360 / rays)
    col = CREAM if i % 2 == 0 else "#e6b95a"
    add(f'<path d="M{CX},{CY} L{CX+R*1.3*math.cos(a0):.1f},{CY+R*1.3*math.sin(a0):.1f} '
        f'L{CX+R*1.3*math.cos(a1):.1f},{CY+R*1.3*math.sin(a1):.1f} Z" fill="{col}"/>')
add('</g>')
add(f'<circle cx="{CX}" cy="{CY}" r="{R}" fill="none" stroke="{DKRED}" stroke-width="9"/>')
add(f'<circle cx="{CX}" cy="{CY}" r="{R-10}" fill="none" stroke="{GOLD}" stroke-width="3"/>')
for i in range(36):
    a = math.radians(i * 10)
    add(f'<circle cx="{CX+(R+14)*math.cos(a):.1f}" cy="{CY+(R+14)*math.sin(a):.1f}" r="5.5" fill="url(#goldg)" stroke="{DKRED}" stroke-width="1.8"/>')

# crossed lances with pennants (behind the shield)
def lance(x_a, y_a, x_b, y_b, flag):
    dx, dy = x_b - x_a, y_b - y_a
    L = math.hypot(dx, dy); ux, uy = dx / L, dy / L
    nx, ny = -uy, ux
    add(f'<line x1="{x_a}" y1="{y_a}" x2="{x_b}" y2="{y_b}" stroke="{DKRED}" stroke-width="15" stroke-linecap="round"/>')
    add(f'<line x1="{x_a}" y1="{y_a}" x2="{x_b}" y2="{y_b}" stroke="{BROWN}" stroke-width="9" stroke-linecap="round"/>')
    add(f'<line x1="{x_a+nx*2}" y1="{y_a+ny*2}" x2="{x_b+nx*2}" y2="{y_b+ny*2}" stroke="{GOLD}" stroke-width="2.5" opacity="0.8"/>')
    # steel/gold head
    tip = (x_b + ux * 52, y_b + uy * 52)
    add(f'<polygon points="{x_b+nx*13:.1f},{y_b+ny*13:.1f} {tip[0]:.1f},{tip[1]:.1f} {x_b-nx*13:.1f},{y_b-ny*13:.1f}" '
        f'fill="url(#goldg)" stroke="{DKRED}" stroke-width="3" stroke-linejoin="round"/>')
    # pennon hanging from the shaft just under the head (always hangs downward)
    sgn = 1 if ny > 0 else -1
    bx, by = x_b - ux * 34, y_b - uy * 34
    p1 = (bx, by); p2 = (bx - ux * 58, by - uy * 58)
    tip = (bx - ux * 29 + nx * sgn * 66, by - uy * 29 + ny * sgn * 66)
    notch = (bx - ux * 29 + nx * sgn * 44, by - uy * 29 + ny * sgn * 44)
    add(f'<polygon points="{p1[0]:.1f},{p1[1]:.1f} {tip[0]:.1f},{tip[1]:.1f} {p2[0]:.1f},{p2[1]:.1f}" '
        f'fill="{flag}" stroke="{DKGOLD}" stroke-width="2.5" stroke-linejoin="round"/>')
    add(f'<circle cx="{(bx - ux*29 + nx*sgn*22):.1f}" cy="{(by - uy*29 + ny*sgn*22):.1f}" r="5" fill="{PALEGOLD}"/>')
lance(318, 706, 900, 392, RED)
lance(942, 706, 360, 392, BLUE)

# heraldic shield
SH = "M535,410 H725 V508 C725,584 686,626 630,656 C574,626 535,584 535,508 Z"
add(f'<clipPath id="sh"><path d="{SH}"/></clipPath><g clip-path="url(#sh)">')
add(f'<rect x="530" y="405" width="100" height="125" fill="{RED}"/><rect x="630" y="405" width="100" height="125" fill="{CREAM}"/>')
add(f'<rect x="530" y="530" width="100" height="135" fill="{GOLD}"/><rect x="630" y="530" width="100" height="135" fill="{RED}"/>')
add(f'<rect x="530" y="405" width="200" height="8" fill="url(#goldg)"/>')
add('</g>')
for (px, py, col) in ((583, 452, GOLD), (677, 452, RED), (583, 590, RED), (677, 590, CREAM)):
    add(f'<circle cx="{px}" cy="{py}" r="12" fill="{col}" stroke="{DKRED}" stroke-width="2.5"/>')
add(f'<path d="{SH}" fill="none" stroke="{DKRED}" stroke-width="10" stroke-linejoin="round"/>')
add(f'<path d="{SH}" fill="none" stroke="{GOLD}" stroke-width="3.5" stroke-linejoin="round" transform="translate(630 530) scale(0.95) translate(-630 -530)"/>')
add(f'<polygon points="{star(630, 520, 56, 25)}" fill="url(#goldg)" stroke="{DKRED}" stroke-width="4" stroke-linejoin="round"/>')
add(f'<circle cx="630" cy="520" r="13" fill="{RED}" stroke="{DKRED}" stroke-width="2.5"/>')

# side ornaments
add(fleur(185, 500, 1.05))
add(fleur(1075, 500, 1.05))
for cx in (185, 1075):
    for k in (-1, 1):
        add(f'<polygon points="{star(cx + k*88, 372, 16, 7, 5)}" fill="{GOLD}" stroke="{DKRED}" stroke-width="2" stroke-linejoin="round"/>')
    add(f'<polygon points="{star(cx, 372, 20, 9, 5)}" fill="{RED}" stroke="{DKGOLD}" stroke-width="2.5" stroke-linejoin="round"/>')

# harlequin band along the bottom of the main section
def harlequin(x0, x1, y0, y1, n):
    w = (x1 - x0) / n
    add(f'<rect x="{x0}" y="{y0}" width="{x1-x0}" height="{y1-y0}" fill="{CREAM}"/>')
    for i in range(n):
        cx = x0 + (i + 0.5) * w
        col = RED if i % 2 == 0 else BLUE if i % 4 == 1 else GREEN
        add(f'<polygon points="{cx-w/2:.1f},{(y0+y1)/2} {cx:.1f},{y0} {cx+w/2:.1f},{(y0+y1)/2} {cx:.1f},{y1}" fill="{col}" stroke="{DKGOLD}" stroke-width="2" stroke-linejoin="round"/>')
    add(f'<rect x="{x0}" y="{y0}" width="{x1-x0}" height="{y1-y0}" fill="none" stroke="{DKRED}" stroke-width="4"/>')
harlequin(66, 1194, 706, 736, 28)

# ------------------------------------------------------------------
# stub: perforation, small medallion, ornaments
# ------------------------------------------------------------------
add(f'<line x1="{PX}" y1="62" x2="{PX}" y2="738" stroke="{DKGOLD}" stroke-width="5" stroke-dasharray="1 15" stroke-linecap="round"/>')
SCX, SCY, SR = 1410, 400, 112
add(f'<clipPath id="sm"><circle cx="{SCX}" cy="{SCY}" r="{SR}"/></clipPath><g clip-path="url(#sm)">')
for i in range(20):
    a0 = math.radians(i * 18); a1 = math.radians((i + 1) * 18)
    add(f'<path d="M{SCX},{SCY} L{SCX+SR*1.3*math.cos(a0):.1f},{SCY+SR*1.3*math.sin(a0):.1f} '
        f'L{SCX+SR*1.3*math.cos(a1):.1f},{SCY+SR*1.3*math.sin(a1):.1f} Z" fill="{CREAM if i%2==0 else "#e6b95a"}"/>')
add('</g>')
add(f'<circle cx="{SCX}" cy="{SCY}" r="{SR}" fill="none" stroke="{DKRED}" stroke-width="8"/>')
add(f'<circle cx="{SCX}" cy="{SCY}" r="{SR-9}" fill="none" stroke="{GOLD}" stroke-width="3"/>')
for i in range(24):
    a = math.radians(i * 15)
    add(f'<circle cx="{SCX+(SR+13)*math.cos(a):.1f}" cy="{SCY+(SR+13)*math.sin(a):.1f}" r="4.6" fill="url(#goldg)" stroke="{DKRED}" stroke-width="1.6"/>')
add(f'<polygon points="{star(SCX, SCY, 76, 34)}" fill="url(#goldg)" stroke="{DKRED}" stroke-width="5" stroke-linejoin="round"/>')
add(f'<circle cx="{SCX}" cy="{SCY}" r="20" fill="{RED}" stroke="{DKRED}" stroke-width="3"/>')
add(fleur(1410, 215, 0.55)); add(fleur(1410, 598, 0.55))
harlequin(1286, 1534, 706, 736, 8)

add('</g></svg>')
svg = "\n".join(parts)

png = cairosvg.svg2png(bytestring=svg.encode(), output_width=W * 2, output_height=H * 2)
img = Image.open(io.BytesIO(png)).convert("RGBA")

# ------------------------------------------------------------------
# aged-paper finish: edge burn, mottling, grain (only on the ticket)
# ------------------------------------------------------------------
arr = np.asarray(img).astype(np.float32)
alpha = arr[..., 3] / 255.0
rng = np.random.default_rng(5)
h, w = alpha.shape
edge = 1 - np.asarray(Image.fromarray((alpha * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(26)), dtype=np.float32) / 255.0
edge = np.clip(edge * 1.9, 0, 1)                       # 0 inside .. 1 at the very edge
blot = np.asarray(Image.fromarray((rng.random((h // 64, w // 64)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), dtype=np.float32) / 255.0
grain = rng.normal(0, 1, (h, w)).astype(np.float32)
tone = 1 - 0.34 * edge - 0.05 * (blot - 0.5) + 0.016 * grain
burn = np.array([0.78, 0.62, 0.42], dtype=np.float32)   # warm brown at the edges
for c in range(3):
    arr[..., c] = arr[..., c] * tone * (1 - 0.30 * edge + 0.30 * edge * burn[c] * 1.4)
arr = np.clip(arr, 0, 255)
out = Image.fromarray(arr.astype(np.uint8), "RGBA").resize((W, H), Image.LANCZOS)
out.save(OUT)
out.resize((512, 256), Image.LANCZOS).save(OUT.replace(".png", "_512.png"))
print("[ticket] wrote", OUT)
