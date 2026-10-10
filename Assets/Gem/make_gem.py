"""
Cartoon (2D) light-blue round gem  ->  transparent PNG

    python make_gem.py out.png [size]

A round brilliant cut seen from above: octagon table, 8 star facets, 16 kite
facets, 16 girdle facets and a 16-segment girdle ring. Every facet gets one of a
few flat blues depending on how much it faces the light (top-left), so the
shading is hard-edged cartoon "cel" lighting, not a realistic render.
"""
import io, math, sys
import cairosvg
from PIL import Image

OUT = sys.argv[1] if len(sys.argv) > 1 else "gem.png"
SIZE = int(sys.argv[2]) if len(sys.argv) > 2 else 1024
C = 512
LIGHT_DEG = 225                      # light comes from the top-left

# ---- palette (dark -> light), all light blues ----------------------
OUTLINE = "#1d6a9e"                  # thick outer outline
EDGE = "#2f86bd"                     # thin lines between facets
GIRDLE = ["#4fb8ee", "#6ecaf8", "#90d9fd", "#b4e8ff", "#d2f3ff"]
LOWER  = ["#3fa9e6", "#5bbdf2", "#7fd1fa", "#a3e2ff", "#c4eefe"]   # outer facets
KITE   = ["#58bdf3", "#79d0fa", "#9fe0ff", "#c0eeff", "#dcf6ff"]
STAR   = ["#8bd9ff", "#a9e6ff", "#c6f1ff", "#def8ff", "#eefbff"]
TABLE, TABLE_SHADE = "#e4f8ff", "#c9ecfd"

R_OUT, R_BAND, R_F = 458, 418, 418   # girdle ring outer radius, facet radius
R_T, R_S = 0.52 * R_F, 0.76 * R_F    # table corner radius, star-facet tip radius

def P(r, deg):
    a = math.radians(deg)
    return C + r * math.cos(a), C + r * math.sin(a)

def f(p):
    return f"{p[0]:.1f},{p[1]:.1f}"

def tone(palette, centroid_deg):
    """Pick a flat shade by how much the facet faces the light."""
    lit = math.cos(math.radians(centroid_deg - LIGHT_DEG))       # -1 .. 1
    i = int(round((lit + 1) / 2 * (len(palette) - 1)))
    return palette[max(0, min(len(palette) - 1, i))]

def sparkle(x, y, s, op=1.0):
    k = s * 0.13
    d = f"M{x},{y-s} Q{x+k},{y-k} {x+s},{y} Q{x+k},{y+k} {x},{y+s} Q{x-k},{y+k} {x-s},{y} Q{x-k},{y-k} {x},{y-s} Z"
    return f'<path d="{d}" fill="white" opacity="{op}"/>'

out = []
add = out.append
add('<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">')
add(f'<circle cx="{C}" cy="{C}" r="478" fill="{OUTLINE}"/>')

def facet(d, fill, sw=4.5):
    add(f'<path d="{d}" fill="{fill}" stroke="{EDGE}" stroke-width="{sw}" stroke-linejoin="round"/>')

# ---- girdle ring: 16 segments --------------------------------------
for j in range(16):
    a0, a1 = j * 22.5 - 11.25, j * 22.5 + 11.25
    d = (f"M{f(P(R_F, a0))} L{f(P(R_OUT, a0))} A{R_OUT},{R_OUT} 0 0 1 {f(P(R_OUT, a1))} "
         f"L{f(P(R_F, a1))} A{R_F},{R_F} 0 0 0 {f(P(R_F, a0))} Z")
    facet(d, tone(GIRDLE, (a0 + a1) / 2), 4.5)

# ---- 16 outer facets (between the kites): apex at each star tip ----
for k in range(8):
    S = P(R_S, 45 * k)
    Kp, Kn, M = P(R_F, 45 * k - 22.5), P(R_F, 45 * k + 22.5), P(R_F, 45 * k)
    facet(f"M{f(S)} L{f(Kp)} A{R_F},{R_F} 0 0 1 {f(M)} Z", tone(LOWER, 45 * k - 11.25))
    facet(f"M{f(S)} L{f(M)} A{R_F},{R_F} 0 0 1 {f(Kn)} Z", tone(LOWER, 45 * k + 11.25))

# ---- 16 kite halves ------------------------------------------------
for k in range(8):
    V, K = P(R_T, 22.5 + 45 * k), P(R_F, 22.5 + 45 * k)
    S0, S1 = P(R_S, 45 * k), P(R_S, 45 * (k + 1))
    facet(f"M{f(V)} L{f(S0)} L{f(K)} Z", tone(KITE, 22.5 + 45 * k - 11.25))
    facet(f"M{f(V)} L{f(K)} L{f(S1)} Z", tone(KITE, 22.5 + 45 * k + 11.25))

# ---- 8 star facets around the table --------------------------------
for k in range(8):
    V0, V1, S = P(R_T, 45 * k - 22.5), P(R_T, 45 * k + 22.5), P(R_S, 45 * k)
    facet(f"M{f(V0)} L{f(V1)} L{f(S)} Z", tone(STAR, 45 * k))

# ---- table ---------------------------------------------------------
corner = lambda k: P(R_T, 22.5 + 45 * k)
table = " ".join(f(corner(k)) for k in range(8))
add(f'<polygon points="{table}" fill="{TABLE}"/>')
# flat table, but its lower-right half is a touch darker so the light direction still reads
edge_mid = lambda deg: P(R_T * math.cos(math.radians(22.5)), deg)
shade = [edge_mid(315), corner(7), corner(0), corner(1), corner(2), edge_mid(135)]
add(f'<polygon points="{" ".join(f(p) for p in shade)}" fill="{TABLE_SHADE}"/>')
add(f'<line x1="{edge_mid(315)[0]:.1f}" y1="{edge_mid(315)[1]:.1f}" x2="{edge_mid(135)[0]:.1f}" y2="{edge_mid(135)[1]:.1f}" '
    f'stroke="{EDGE}" stroke-width="4" opacity="0.55"/>')
add(f'<polygon points="{table}" fill="none" stroke="{EDGE}" stroke-width="5" stroke-linejoin="round"/>')

# ---- shine: glare bars on the table, highlight arc on the girdle, sparkles
def bar(cx, cy, length, width, deg, op=0.95):
    return (f'<rect x="{cx-length/2}" y="{cy-width/2}" width="{length}" height="{width}" rx="{width/2}" '
            f'transform="rotate({deg} {cx} {cy})" fill="white" opacity="{op}"/>')
add(bar(430, 432, 140, 28, -45) + bar(396, 398, 50, 16, -45, 0.9))
add('<circle cx="358" cy="500" r="8" fill="white" opacity="0.9"/>')

mid = (R_F + R_OUT) / 2
x0, y0 = P(mid, 198); x1, y1 = P(mid, 250)
add(f'<path d="M{x0:.1f},{y0:.1f} A{mid},{mid} 0 0 1 {x1:.1f},{y1:.1f}" fill="none" stroke="white" stroke-width="15" stroke-linecap="round" opacity="0.92"/>')
for deg, r in ((264, 8), (274, 4.5)):
    px, py = P(mid, deg)
    add(f'<circle cx="{px:.1f}" cy="{py:.1f}" r="{r}" fill="white" opacity="0.92"/>')
add(sparkle(188, 206, 60) + sparkle(264, 142, 27) + sparkle(130, 288, 20) + sparkle(826, 812, 28, 0.95))
add('</svg>')

png = cairosvg.svg2png(bytestring="\n".join(out).encode(), output_width=SIZE * 2, output_height=SIZE * 2)
img = Image.open(io.BytesIO(png)).convert("RGBA").resize((SIZE, SIZE), Image.LANCZOS)
img.save(OUT)
print("[gem] wrote", OUT)
