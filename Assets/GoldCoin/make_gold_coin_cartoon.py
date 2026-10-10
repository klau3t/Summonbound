"""
Cartoon (2D) gold coin with a cute pig  ->  transparent PNG

    python make_gold_coin_cartoon.py out.png [size] [gold|pink]

Flat colors, thick outlines and hard-edged "cel" lighting: light comes from the
top-left, so every shape gets a light crescent on that side and a dark crescent
on the other, plus a glossy highlight arc and sparkles. No realistic reflections.
The optional third argument colors the pig: "gold" (default) or "pink".
"""
import io, math, sys
import cairosvg
from PIL import Image

OUT = sys.argv[1] if len(sys.argv) > 1 else "gold_coin_cartoon.png"
SIZE = int(sys.argv[2]) if len(sys.argv) > 2 else 1024
PIG = sys.argv[3] if len(sys.argv) > 3 else "gold"
C = 512                                   # canvas is 1024 x 1024, coin centered

# ---- palette -------------------------------------------------------
OUTLINE = "#7f4104"                       # thick cartoon outline
G_LIGHT, G_MID, G_DARK = "#ffe36e", "#f7b928", "#dc8710"      # rim: lit / base / shade
BAND = "#eda31c"                                              # recessed bead band
FIELD, F_SHADE, F_LIGHT = "#fac93c", "#eaa826", "#ffe784"     # inner field
if PIG == "pink":
    P_BASE, P_SHADE, P_FAR, P_SNOUT, P_EAR = "#ffa6c8", "#f27fab", "#ec78a4", "#ff86b4", "#ee7aa8"
    P_OUT, BLUSH = "#8c2653", "#ff5d8a"
else:
    P_BASE, P_SHADE, P_FAR, P_SNOUT, P_EAR = "#ffe793", "#f1bb42", "#eaae35", "#ffd36a", "#efb23c"
    P_OUT, BLUSH = "#8e4c05", "#ff9650"
INK, SHEEN = "#3a1a05", "#fffbe8"
EMBOSS = "#d68b10"                        # drop shadow the pig casts on the field

def circle_path(cx, cy, r):
    return f"M{cx-r},{cy} a{r},{r} 0 1,0 {2*r},0 a{r},{r} 0 1,0 {-2*r},0 Z"

def crescent(cx, cy, r, dx, dy, fill, clip_id):
    """Part of the circle NOT covered by the same circle shifted by (dx, dy)."""
    d = circle_path(cx, cy, r) + " " + circle_path(cx + dx, cy + dy, r)
    return f'<path d="{d}" fill="{fill}" fill-rule="evenodd" clip-path="url(#{clip_id})"/>'

def sparkle(x, y, s, op=1.0):
    k = s * 0.13
    d = f"M{x},{y-s} Q{x+k},{y-k} {x+s},{y} Q{x+k},{y+k} {x},{y+s} Q{x-k},{y+k} {x-s},{y} Q{x-k},{y-k} {x},{y-s} Z"
    return f'<path d="{d}" fill="white" opacity="{op}"/>'

def arc_pt(r, deg):
    a = math.radians(deg)
    return C + r * math.cos(a), C + r * math.sin(a)

s = []
add = s.append
add(f'''<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
<defs>
  <clipPath id="rim"><circle cx="{C}" cy="{C}" r="458"/></clipPath>
  <clipPath id="fld"><circle cx="{C}" cy="{C}" r="340"/></clipPath>
  <clipPath id="body"><ellipse cx="530" cy="505" rx="225" ry="160"/></clipPath>
</defs>''')

# ---------------- coin ----------------
add(f'<circle cx="{C}" cy="{C}" r="478" fill="{OUTLINE}"/>')
add(f'<circle cx="{C}" cy="{C}" r="458" fill="{G_MID}"/>')
add(crescent(C, C, 458, 26, 30, G_LIGHT, "rim"))        # lit edge, top-left
add(crescent(C, C, 458, -26, -30, G_DARK, "rim"))       # shaded edge, bottom-right
add(f'<circle cx="{C}" cy="{C}" r="414" fill="none" stroke="#a95f08" stroke-width="9"/>')
add(f'<circle cx="{C}" cy="{C}" r="410" fill="{BAND}"/>')

# beaded border
for i in range(32):
    a = math.radians(i * 360 / 32 - 90)
    x, y = C + 379 * math.cos(a), C + 379 * math.sin(a)
    add(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="17" fill="{G_LIGHT}" stroke="#a95f08" stroke-width="5"/>')
    add(f'<circle cx="{x-5:.1f}" cy="{y-6:.1f}" r="5" fill="white" opacity="0.9"/>')

# inner field (recessed)
add(f'<circle cx="{C}" cy="{C}" r="351" fill="#a95f08"/>')
add(f'<circle cx="{C}" cy="{C}" r="340" fill="{FIELD}"/>')
add(crescent(C, C, 340, 20, 24, F_SHADE, "fld"))        # shadow from the rim, top-left
add(crescent(C, C, 340, -15, -18, F_LIGHT, "fld"))      # light catching the far edge

# three small pearls above the pig
for x in (462, 512, 562):
    add(f'<circle cx="{x}" cy="262" r="12" fill="{G_LIGHT}" stroke="#a95f08" stroke-width="5"/>')
    add(f'<circle cx="{x-3.5}" cy="257" r="3.4" fill="white"/>')

# ---------------- pig ----------------
BODY = dict(cx=530, cy=505, rx=225, ry=160)
LEGS = [(474, "far"), (415, "near"), (672, "far"), (613, "near")]       # (x center, which)
EAR1 = "M336,410 C308,374 316,338 346,334 C376,340 400,364 412,392 Z"
EAR1_IN = "M349,394 C334,372 336,354 348,350 C366,356 382,372 392,388 Z"
EAR2 = "M426,380 C426,346 452,320 482,324 C506,340 514,364 514,384 Z"
EAR2_IN = "M441,376 C443,356 460,340 478,340 C490,352 496,366 497,378 Z"
TAIL = "M752,500 C795,506 816,468 797,445 C781,426 750,442 764,463"

def leg_rect(x):
    return (x - 30, 590, 60, 118)

# drop shadow (pig silhouette pushed down-right)
add(f'<g transform="translate(13,16)" fill="{EMBOSS}" stroke="{EMBOSS}" stroke-width="14" stroke-linejoin="round" stroke-linecap="round">')
for x, _ in LEGS:
    lx, ly, lw, lh = leg_rect(x)
    add(f'<rect x="{lx}" y="{ly}" width="{lw}" height="{lh}" rx="26"/>')
add(f'<ellipse cx="{BODY["cx"]}" cy="{BODY["cy"]}" rx="{BODY["rx"]}" ry="{BODY["ry"]}"/>')
add(f'<ellipse cx="290" cy="548" rx="54" ry="46"/><path d="{EAR1}"/><path d="{EAR2}"/>')
add(f'<path d="{TAIL}" fill="none" stroke-width="30"/></g>')

# tail (behind the body)
add(f'<path d="{TAIL}" fill="none" stroke="{P_OUT}" stroke-width="30" stroke-linecap="round" stroke-linejoin="round"/>')
add(f'<path d="{TAIL}" fill="none" stroke="{P_BASE}" stroke-width="13" stroke-linecap="round" stroke-linejoin="round"/>')

# legs (far ones are a shade darker)
for x, which in LEGS:
    lx, ly, lw, lh = leg_rect(x)
    add(f'<rect x="{lx}" y="{ly}" width="{lw}" height="{lh}" rx="26" fill="{P_FAR if which == "far" else P_BASE}" '
        f'stroke="{P_OUT}" stroke-width="12"/>')
    if which == "near":
        add(f'<rect x="{lx+9}" y="{ly+34}" width="13" height="42" rx="6" fill="{SHEEN}" opacity="0.8"/>')
        add(f'<path d="M{lx+8},{ly+lh-6} h{lw-16}" stroke="{P_SHADE}" stroke-width="10" stroke-linecap="round"/>')

# body + cel shading
add(f'<ellipse cx="{BODY["cx"]}" cy="{BODY["cy"]}" rx="{BODY["rx"]}" ry="{BODY["ry"]}" fill="{P_BASE}"/>')
add(f'<g clip-path="url(#body)">')
d = (f'M{BODY["cx"]-BODY["rx"]},{BODY["cy"]} a{BODY["rx"]},{BODY["ry"]} 0 1,0 {2*BODY["rx"]},0 a{BODY["rx"]},{BODY["ry"]} 0 1,0 {-2*BODY["rx"]},0 Z '
     f'M{BODY["cx"]-BODY["rx"]-24},{BODY["cy"]-30} a{BODY["rx"]},{BODY["ry"]} 0 1,0 {2*BODY["rx"]},0 a{BODY["rx"]},{BODY["ry"]} 0 1,0 {-2*BODY["rx"]},0 Z')
add(f'<path d="{d}" fill="{P_SHADE}" fill-rule="evenodd"/>')
add('</g>')
add(f'<ellipse cx="{BODY["cx"]}" cy="{BODY["cy"]}" rx="{BODY["rx"]}" ry="{BODY["ry"]}" fill="none" stroke="{P_OUT}" stroke-width="12"/>')
# glossy highlight on the back
add(f'<ellipse cx="600" cy="402" rx="62" ry="19" transform="rotate(-10 600 402)" fill="{SHEEN}" opacity="0.95"/>')
add(f'<circle cx="518" cy="392" r="8" fill="{SHEEN}" opacity="0.95"/>')

# ears
for ear, inner in ((EAR2, EAR2_IN), (EAR1, EAR1_IN)):
    add(f'<path d="{ear}" fill="{P_BASE}" stroke="{P_OUT}" stroke-width="12" stroke-linejoin="round"/>')
    add(f'<path d="{inner}" fill="{P_EAR}" stroke="none"/>')

# snout + nostrils
add(f'<ellipse cx="290" cy="548" rx="54" ry="46" fill="{P_SNOUT}" stroke="{P_OUT}" stroke-width="12"/>')
add(f'<ellipse cx="272" cy="531" rx="16" ry="8" transform="rotate(-22 272 531)" fill="{SHEEN}" opacity="0.9"/>')
add(f'<ellipse cx="274" cy="553" rx="9" ry="14" fill="{P_OUT}"/><ellipse cx="308" cy="553" rx="9" ry="14" fill="{P_OUT}"/>')
# eyes
for ex in (360, 427):
    add(f'<ellipse cx="{ex}" cy="470" rx="17" ry="23" fill="{INK}"/>')
    add(f'<circle cx="{ex+5}" cy="461" r="7" fill="white"/><circle cx="{ex-5}" cy="479" r="3.2" fill="white"/>')
# cheek + smile
add(f'<ellipse cx="392" cy="538" rx="31" ry="19" fill="{BLUSH}" opacity="0.55"/>')
add(f'<path d="M338,590 Q364,608 392,590" fill="none" stroke="{P_OUT}" stroke-width="8" stroke-linecap="round"/>')

# ---------------- shine ----------------
x0, y0 = arc_pt(436, 196); x1, y1 = arc_pt(436, 252)
add(f'<path d="M{x0:.1f},{y0:.1f} A436,436 0 0 1 {x1:.1f},{y1:.1f}" fill="none" stroke="white" stroke-width="17" stroke-linecap="round" opacity="0.9"/>')
for deg, r in ((266, 9), (277, 5)):
    px, py = arc_pt(436, deg)
    add(f'<circle cx="{px:.1f}" cy="{py:.1f}" r="{r}" fill="white" opacity="0.9"/>')
add(sparkle(196, 214, 58) + sparkle(268, 150, 26) + sparkle(138, 292, 19) + sparkle(824, 806, 26, 0.9))
add('</svg>')

svg = "\n".join(s)
png = cairosvg.svg2png(bytestring=svg.encode(), output_width=SIZE * 2, output_height=SIZE * 2)
img = Image.open(io.BytesIO(png)).convert("RGBA").resize((SIZE, SIZE), Image.LANCZOS)
img.save(OUT)
print("[coin] wrote", OUT)
