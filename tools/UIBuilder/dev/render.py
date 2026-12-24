"""Render a mock UI dump (JSON from driver.luau DUMP) to a PNG, Roblox-style.

    python render.py out/hud.json out/hud.png [--art] [--scene]

Dumps named *_phone.json are drawn on an 844x390 screen, all others on 1920x1080.

Layout follows Roblox rules closely enough to judge a design: UDim2 sizes and
positions, AnchorPoint, SizeConstraint, UIPadding, UIListLayout, UIGridLayout,
UIAspectRatioConstraint, UISizeConstraint, AutomaticSize, UIScale, Rotation,
ClipsDescendants, ScrollingFrame canvas, TextScaled + UITextSizeConstraint,
UIStroke (border + text), UICorner, UIGradient, ImageColor3 tint, 9-slice and
tiles, ZIndexBehavior.Sibling stacking.
"""
import html, json, math, os, re, sys
from PIL import ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
FONTS = os.environ.get("UI_FONTS") or os.path.join(HERE, "fonts")   # Google Fonts TTFs (Bangers, Montserrat, ...)
ART = "/home/user/THE-GAME/Assets"
W, H = 1920, 1080
PHONE = (844, 390)
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))

FAMILY = {  # roblox family json -> (css family, ttf)
    "Bangers": ("Bangers", "Bangers.ttf"),
    "LuckiestGuy": ("LuckiestGuy", "LuckiestGuy.ttf"),
    "Nunito": ("Nunito", "Nunito.ttf"),
    "FredokaOne": ("FredokaOne", "FredokaOne.ttf"),
    "GothamSSm": ("Montserrat", "Montserrat.ttf"),
    "Montserrat": ("Montserrat", "Montserrat.ttf"),
    "Michroma": ("Michroma", "Michroma.ttf"),
    "Sarpanch": ("Sarpanch", "Sarpanch.ttf"),
    "Fondamento": ("Fondamento", "Fondamento.ttf"),
    "Cinzel": ("Cinzel", "Cinzel.ttf"),
}
WEIGHT = {"Thin": 100, "ExtraLight": 200, "Light": 300, "Regular": 400, "Medium": 500, "SemiBold": 600,
          "Bold": 700, "ExtraBold": 800, "Heavy": 900}

# local files for asset ids (filled with --art to preview the uploaded PNG kit)
ASSETS = {}


def use_repo_art():
    """The art that has an id in AssetIds and a picture in Assets/."""
    ids = open(os.path.join(REPO, "ReplicatedStorage", "AssetIds.lua"), encoding="utf-8").read()
    for key, path in {"Studs": "UI/Studs/studs.png", "Coins": "UI/Icons/coin.png", "Gems": "UI/Icons/gem.png",
                      "Tickets": "UI/Icons/ticket.png"}.items():
        m = re.search(r'^\t' + key + r'\s*=\s*"?(?:rbxassetid://)?(\d+)', ids, re.M)
        full = os.path.join(REPO, "Assets", path)
        if m and os.path.exists(full):
            ASSETS["rbxassetid://" + m.group(1)] = full.replace(os.sep, "/")

_font_cache = {}


def pil_font(family, weight, size):
    fam = FAMILY.get(family, ("Montserrat", "Montserrat.ttf"))
    key = (fam[1], weight, size)
    if key in _font_cache:
        return _font_cache[key]
    f = ImageFont.truetype(os.path.join(FONTS, fam[1]), max(1, int(size)))
    try:
        axes = f.get_variation_axes()
        if axes:
            f.set_variation_by_axes([max(a["minimum"], min(a["maximum"], weight)) for a in axes])
    except Exception:
        pass
    _font_cache[key] = f
    return f


# ---------------------------------------------------------------- values
def P(node, k, default=None):
    return node["p"].get(k, default)


def ud2(v):
    return (v[1], v[2], v[3], v[4]) if v else (0, 0, 0, 0)


def v2(v):
    return (v[1], v[2]) if v else (0, 0)


def col(v, a=1.0):
    r, g, b = (round(x * 255) for x in v[1:4])
    return "rgba(%d,%d,%d,%.3f)" % (r, g, b, max(0, min(1, a)))


def enum(v):
    return v[2] if v else None


def is_gui(node):
    c = node["c"]
    return c in GUI


GUI = {"Frame", "TextLabel", "TextButton", "TextBox", "ImageLabel", "ImageButton", "ScrollingFrame",
       "ViewportFrame", "CanvasGroup"}
TEXT = {"TextLabel", "TextButton", "TextBox"}
IMAGE = {"ImageLabel", "ImageButton"}


def child(node, cls):
    for c in node["k"]:
        if c["c"] == cls:
            return c
    return None


def children_of(node, cls):
    return [c for c in node["k"] if c["c"] == cls]


def font_of(node):
    f = P(node, "FontFace")
    fam = "Montserrat"
    weight = 400
    if f:
        m = re.search(r"families/(.*?)\.json", f[1])
        fam = m.group(1) if m else "Montserrat"
        weight = WEIGHT.get(f[2], 400)
        if fam == "FredokaOne":
            weight = 700  # the real font only comes in bold
    return fam, weight


# ---------------------------------------------------------------- layout
class Box:
    __slots__ = ("x", "y", "w", "h")

    def __init__(self, x, y, w, h):
        self.x, self.y, self.w, self.h = x, y, w, h


def padding_of(node, w, h):
    p = child(node, "UIPadding")
    if not p:
        return 0, 0, 0, 0
    def u(k, base):
        v = P(p, k)
        return v[1] * base + v[2] if v else 0
    return u("PaddingLeft", w), u("PaddingTop", h), u("PaddingRight", w), u("PaddingBottom", h)


def own_size(node, pw, ph):
    sx, ox, sy, oy = ud2(P(node, "Size"))
    sc = enum(P(node, "SizeConstraint")) or "RelativeXY"
    bw, bh = pw, ph
    if sc == "RelativeXX":
        bh = pw
    elif sc == "RelativeYY":
        bw = ph
    return sx * bw + ox, sy * bh + oy


def constrain(node, w, h):
    ar = child(node, "UIAspectRatioConstraint")
    if ar:
        ratio = P(ar, "AspectRatio", 1) or 1
        dom = enum(P(ar, "DominantAxis")) or "Width"
        typ = enum(P(ar, "AspectType")) or "FitWithinMaxSize"
        if typ == "FitWithinMaxSize":
            if w / ratio > h:
                w = h * ratio
            else:
                h = w / ratio
        else:
            if dom == "Width":
                h = w / ratio
            else:
                w = h * ratio
    sc = child(node, "UISizeConstraint")
    if sc:
        mn = v2(P(sc, "MinSize"))
        mx = v2(P(sc, "MaxSize"))
        mxw = mx[0] if mx[0] is not None else 1e9
        mxh = mx[1] if mx[1] is not None else 1e9
        w = max(mn[0], min(mxw, w))
        h = max(mn[1], min(mxh, h))
    return max(0, w), max(0, h)


def visible_gui_children(node):
    return [c for c in node["k"] if is_gui(c) and P(c, "Visible", True)]


def sort_items(node, items, layout):
    order = enum(P(layout, "SortOrder")) or "LayoutOrder"
    idx = {id(c): i for i, c in enumerate(items)}
    if order == "Name":
        return sorted(items, key=lambda c: (c["n"], idx[id(c)]))
    return sorted(items, key=lambda c: (P(c, "LayoutOrder", 0), idx[id(c)]))


def layout_children(node, cw, ch):
    """Return {id(child): (x, y, w, h)} in the node's content coords, and content extents."""
    out = {}
    kids = visible_gui_children(node)
    lst = child(node, "UIListLayout")
    grid = child(node, "UIGridLayout")
    if grid:
        cs = ud2(P(grid, "CellSize"))
        cp = ud2(P(grid, "CellPadding"))
        cellw, cellh = cs[0] * cw + cs[1], cs[2] * ch + cs[3]
        padx, pady = cp[0] * cw + cp[1], cp[2] * ch + cp[3]
        fill = enum(P(grid, "FillDirection")) or "Horizontal"
        maxc = P(grid, "FillDirectionMaxCells", 0) or 0
        items = sort_items(node, kids, grid)
        if fill == "Horizontal":
            per = max(1, int((cw + padx) / (cellw + padx) + 1e-6) if cellw + padx > 0 else 1)
        else:
            per = max(1, int((ch + pady) / (cellh + pady) + 1e-6) if cellh + pady > 0 else 1)
        if maxc > 0:
            per = min(per, maxc)
        rows = math.ceil(len(items) / per) if items else 0
        totw = per * cellw + (per - 1) * padx if fill == "Horizontal" else rows * cellw + (rows - 1) * padx
        ha = enum(P(grid, "HorizontalAlignment")) or "Left"
        ox = 0
        if ha == "Center":
            ox = (cw - min(totw, cw if fill == "Horizontal" else totw)) / 2 if fill == "Horizontal" else (cw - totw) / 2
        elif ha == "Right":
            ox = cw - totw
        for i, c in enumerate(items):
            a, b = (i % per, i // per) if fill == "Horizontal" else (i // per, i % per)
            w, h = constrain(c, cellw, cellh)
            out[id(c)] = (ox + a * (cellw + padx), b * (cellh + pady), w, h)
        n_main = per if fill == "Horizontal" else rows
        ext_h = rows * cellh + max(0, rows - 1) * pady if fill == "Horizontal" else per * cellh + (per - 1) * pady
        return out, (totw, ext_h)
    if lst:
        fill = enum(P(lst, "FillDirection")) or "Vertical"
        pad = ud2([None] + [0, 0, 0, 0]) if False else P(lst, "Padding")
        gap = (pad[1] * (cw if fill == "Horizontal" else ch) + pad[2]) if pad else 0
        items = sort_items(node, kids, lst)
        sizes = []
        for c in items:
            w, h = own_size(c, cw, ch)
            w, h = constrain(c, w, h)
            w, h = auto_size(c, w, h)
            sizes.append((w, h))
        main = sum((s[0] if fill == "Horizontal" else s[1]) for s in sizes) + gap * max(0, len(items) - 1)
        ha = enum(P(lst, "HorizontalAlignment")) or "Left"
        va = enum(P(lst, "VerticalAlignment")) or "Top"
        if fill == "Horizontal":
            start = {"Left": 0, "Center": (cw - main) / 2, "Right": cw - main}[ha]
        else:
            start = {"Top": 0, "Center": (ch - main) / 2, "Bottom": ch - main}[va]
        cur = start
        for c, (w, h) in zip(items, sizes):
            if fill == "Horizontal":
                y = {"Top": 0, "Center": (ch - h) / 2, "Bottom": ch - h}[va]
                out[id(c)] = (cur, y, w, h)
                cur += w + gap
            else:
                x = {"Left": 0, "Center": (cw - w) / 2, "Right": cw - w}[ha]
                out[id(c)] = (x, cur, w, h)
                cur += h + gap
        cross = max([s[1] if fill == "Horizontal" else s[0] for s in sizes] or [0])
        return out, ((main, cross) if fill == "Horizontal" else (cross, main))
    ext_w = ext_h = 0
    for c in kids:
        w, h = own_size(c, cw, ch)
        w, h = constrain(c, w, h)
        w, h = auto_size(c, w, h)
        sx, ox, sy, oy = ud2(P(c, "Position"))
        ax, ay = v2(P(c, "AnchorPoint"))
        x = sx * cw + ox - ax * w
        y = sy * ch + oy - ay * h
        out[id(c)] = (x, y, w, h)
        ext_w = max(ext_w, x + w)
        ext_h = max(ext_h, y + h)
    return out, (ext_w, ext_h)


def auto_size(node, w, h):
    mode = enum(P(node, "AutomaticSize")) or "None"
    if mode == "None":
        return w, h
    l, t, r, b = padding_of(node, w, h)
    _, (ew, eh) = layout_children(node, max(0, w - l - r), max(0, h - t - b))
    if node["c"] in TEXT and P(node, "Text"):
        fam, weight = font_of(node)
        size = P(node, "TextSize", 14)
        f = pil_font(fam, weight, size)
        ew = max(ew, f.getlength(P(node, "Text")))
        eh = max(eh, size)
    if mode in ("X", "XY"):
        w = max(w, ew + l + r)
    if mode in ("Y", "XY"):
        h = max(h, eh + t + b)
    return w, h


# ---------------------------------------------------------------- text
def strip_rich(t):
    return re.sub(r"<[^>]+>", "", t)


def wrap_lines(text, f, width, wrap):
    out = []
    for para in text.split("\n"):
        if not wrap:
            out.append(para)
            continue
        words = para.split(" ")
        line = ""
        for wd in words:
            cand = (line + " " + wd) if line else wd
            if f.getlength(cand) <= width or not line:
                line = cand
            else:
                out.append(line)
                line = wd
        out.append(line)
    return out


def fit_text(node, w, h):
    fam, weight = font_of(node)
    text = strip_rich(P(node, "Text", "") or "")
    lim = child(node, "UITextSizeConstraint")
    mx = P(lim, "MaxTextSize", 100) if lim else 100
    mn = P(lim, "MinTextSize", 1) if lim else 1
    wrap = P(node, "TextWrapped", False)
    if not P(node, "TextScaled", False):
        return P(node, "TextSize", 14), fam, weight
    if not text or w <= 0 or h <= 0:
        return min(mx, max(mn, h)), fam, weight
    lo, hi = 1, int(min(mx, h, 200))
    best = lo
    while lo <= hi:
        mid = (lo + hi) // 2
        f = pil_font(fam, weight, mid)
        lines = wrap_lines(text, f, w, True)
        ok = len(lines) * mid <= h + 0.5 and max(f.getlength(l) for l in lines) <= w + 0.5
        if ok:
            best = mid
            lo = mid + 1
        else:
            hi = mid - 1
    return max(mn, best), fam, weight


# ---------------------------------------------------------------- gradients
def seq_at(keys, t, idx):
    if t <= keys[0][0]:
        return keys[0][idx]
    for a, b in zip(keys, keys[1:]):
        if a[0] <= t <= b[0]:
            span = b[0] - a[0]
            k = 0 if span == 0 else (t - a[0]) / span
            return a[idx] + (b[idx] - a[idx]) * k
    return keys[-1][idx]


def gradient_css(g, base_rgb, base_a):
    """UIGradient -> css linear-gradient multiplied onto a base colour."""
    rot = P(g, "Rotation", 0) or 0
    offset = v2(P(g, "Offset"))
    cs = P(g, "Color")
    ts = P(g, "Transparency")
    ck = cs[1] if cs else [[0, 1, 1, 1], [1, 1, 1, 1]]
    tk = ts[1] if ts else [[0, 0], [1, 0]]
    times = sorted(set([k[0] for k in ck] + [k[0] for k in tk]))
    shift = offset[0] * math.cos(math.radians(rot)) + offset[1] * math.sin(math.radians(rot))
    stops = []
    for t in times:
        r = seq_at(ck, t, 1) * base_rgb[0]
        gg = seq_at(ck, t, 2) * base_rgb[1]
        b = seq_at(ck, t, 3) * base_rgb[2]
        a = base_a * (1 - seq_at(tk, t, 1))
        stops.append("rgba(%d,%d,%d,%.3f) %.2f%%" % (r * 255, gg * 255, b * 255, a, (t + shift) * 100))
    return "linear-gradient(%.1fdeg, %s)" % (90 + rot, ", ".join(stops))


def gradient_stops(g, base_rgb, base_a):
    rot = P(g, "Rotation", 0) or 0
    offset = v2(P(g, "Offset"))
    cs = P(g, "Color")
    ts = P(g, "Transparency")
    ck = cs[1] if cs else [[0, 1, 1, 1], [1, 1, 1, 1]]
    tk = ts[1] if ts else [[0, 0], [1, 0]]
    times = sorted(set([k[0] for k in ck] + [k[0] for k in tk]))
    r = math.radians(rot)
    denom = abs(math.cos(r)) + abs(math.sin(r)) or 1
    shift = (offset[0] * math.cos(r) + offset[1] * math.sin(r)) / denom
    stops = []
    for t in times:
        rr = seq_at(ck, t, 1) * base_rgb[0]
        gg = seq_at(ck, t, 2) * base_rgb[1]
        bb = seq_at(ck, t, 3) * base_rgb[2]
        a = base_a * (1 - seq_at(tk, t, 1))
        stops.append("rgba(%d,%d,%d,%.3f) %.3f%%" % (rr * 255, gg * 255, bb * 255, a, (t + shift) * 100))
    return "linear-gradient(%.2fdeg, %s)" % (90 + rot, ", ".join(stops))


def uv_layer(css_bg, w, h, radius=0, inset=0):
    """A gradient drawn in the element's UV space (Roblox stretches gradients
    with the box): paint a 100x100 square and scale it onto the box."""
    return ('<div style="position:absolute;left:%.1fpx;top:%.1fpx;width:%.1fpx;height:%.1fpx;overflow:hidden;'
            'border-radius:%.1fpx;pointer-events:none"><div style="position:absolute;left:0;top:0;width:100px;'
            'height:100px;transform-origin:0 0;transform:scale(%.4f,%.4f);background:%s"></div></div>') % (
        -inset, -inset, w + 2 * inset, h + 2 * inset, radius, (w + 2 * inset) / 100.0, (h + 2 * inset) / 100.0, css_bg)


def gradient_mask(g):
    rot = P(g, "Rotation", 0) or 0
    ts = P(g, "Transparency")
    if not ts:
        return None
    stops = ["rgba(0,0,0,%.3f) %.2f%%" % (1 - k[1], k[0] * 100) for k in ts[1]]
    return "linear-gradient(%.1fdeg, %s)" % (90 + rot, ", ".join(stops))


# ---------------------------------------------------------------- emit
def image_url(img):
    if not img:
        return None
    if img in ASSETS:
        return "file:///" + ASSETS[img].lstrip("/")
    return None


def emit(node, x, y, w, h, out, parent_scale=1.0):
    c = node["c"]
    if not P(node, "Visible", True):
        return
    styles = ["position:absolute", "left:%.2fpx" % x, "top:%.2fpx" % y, "width:%.2fpx" % w, "height:%.2fpx" % h,
              "z-index:%d" % P(node, "ZIndex", 1), "box-sizing:border-box"]
    ax, ay = v2(P(node, "AnchorPoint"))
    transforms = []
    rot = P(node, "Rotation", 0) or 0
    sc = child(node, "UIScale")
    s = P(sc, "Scale", 1) if sc else 1
    if rot:
        transforms.append("rotate(%.2fdeg)" % rot)
    if s != 1:
        transforms.append("scale(%.4f)" % s)
    if transforms:
        styles.append("transform-origin:%.1f%% %.1f%%" % (ax * 100, ay * 100))
        styles.append("transform:" + " ".join(transforms))
    bt = P(node, "BackgroundTransparency", 0)
    bg = P(node, "BackgroundColor3")
    grad = child(node, "UIGradient")
    if c == "CanvasGroup":
        styles.append("opacity:%.3f" % (1 - P(node, "GroupTransparency", 0)))
    bg_layer = ""
    if bt < 1 and bg:
        if grad and P(grad, "Enabled", True) and c not in TEXT and c not in IMAGE:
            bg_layer = "GRADIENT"
        else:
            styles.append("background:" + col(bg, 1 - bt))
    corner = child(node, "UICorner")
    radius = 0
    if corner:
        cr = P(corner, "CornerRadius")
        radius = min(w, h) * cr[1] + cr[2] if cr else 8
        radius = max(0, min(radius, min(w, h) / 2))
        styles.append("border-radius:%.1fpx" % radius)
    shadows = []
    rings = ""
    text_stroke = None
    for st in children_of(node, "UIStroke"):
        if not P(st, "Enabled", True):
            continue
        mode = enum(P(st, "ApplyStrokeMode")) or "Contextual"
        th = P(st, "Thickness", 1)
        a = 1 - P(st, "Transparency", 0)
        colv = P(st, "Color")
        g = child(st, "UIGradient")
        if a <= 0 or th <= 0:
            continue
        if mode == "Contextual" and c in TEXT:
            if g and P(g, "Color"):
                k = P(g, "Color")[1][0]
                colv = ["C3", k[1] * colv[1], k[2] * colv[2], k[3] * colv[3]]
            text_stroke = (th, col(colv, a))
        elif g and P(g, "Enabled", True):
            # gradient stroke: a ring painted with the gradient in its own UV space
            css = gradient_stops(g, colv[1:4], a)
            ring = uv_layer(css, w, h, 0, th)
            rings += ('<div style="position:absolute;inset:%.1fpx;padding:%.1fpx;border-radius:%.1fpx;'
                      '-webkit-mask:linear-gradient(#000 0 0) content-box,linear-gradient(#000 0 0);'
                      '-webkit-mask-composite:xor;mask-composite:exclude;z-index:9999;pointer-events:none">'
                      '<div style="position:absolute;inset:0">%s</div></div>') % (
                -th, th, radius + th if radius else 0, ring.replace("left:%.1fpx;top:%.1fpx" % (-th, -th), "left:0px;top:0px", 1))
        else:
            shadows.append("0 0 0 %.2fpx %s" % (th, col(colv, a)))
    if shadows:
        styles.append("box-shadow:" + ", ".join(reversed(shadows)))
    clip = P(node, "ClipsDescendants", False) or c == "ScrollingFrame"
    inner = ""
    if bg_layer == "GRADIENT":
        inner += uv_layer(gradient_stops(grad, bg[1:4], 1 - bt), w, h, radius)
    inner += rings
    if c in IMAGE:
        url = image_url(P(node, "Image"))
        it = P(node, "ImageTransparency", 0)
        tint = P(node, "ImageColor3")
        st = enum(P(node, "ScaleType")) or "Stretch"
        if url and it < 1:
            bs = {"Stretch": "100% 100%", "Fit": "contain", "Crop": "cover"}.get(st, "100% 100%")
            rep = "no-repeat"
            if st == "Tile":
                ts = ud2(P(node, "TileSize"))
                bs = "%.1fpx %.1fpx" % (ts[0] * w + ts[1], ts[2] * h + ts[3])
                rep = "repeat"
            istyle = ["position:absolute", "inset:0", "opacity:%.3f" % (1 - it)]
            gm = grad and gradient_mask(grad)
            if st == "Slice":
                sc_ = P(node, "SliceCenter")
                ss = P(node, "SliceScale", 1)
                l, t2, r2, b2 = sc_[1], sc_[2], sc_[3], sc_[4]
                # source size unknown in general: kit 9-slices are 128 / 192 squares
                src = 192 if "cardframe" in url else 128
                cuts = (t2, src - r2, src - b2, l)
                istyle.append("border-style:solid")
                istyle.append("border-width:" + " ".join("%.1fpx" % (v * ss) for v in cuts))
                istyle.append("border-image:url('%s') %s fill stretch" % (url, " ".join(str(int(v)) for v in cuts)))
                inner += '<div style="%s"></div>' % ";".join(istyle)
            else:
                istyle.append("background-image:url('%s')" % url)
                istyle.append("background-size:" + bs)
                istyle.append("background-repeat:" + rep)
                istyle.append("background-position:center")
                if tint and tint[1:4] != [1, 1, 1]:
                    istyle.append("background-color:" + col(tint))
                    istyle.append("background-blend-mode:multiply")
                    masks = ["url('%s')" % url]
                    istyle.append("-webkit-mask-image:" + ", ".join(masks))
                    istyle.append("-webkit-mask-size:" + bs)
                    istyle.append("-webkit-mask-repeat:" + rep)
                    istyle.append("-webkit-mask-position:center")
                if gm:
                    inner += '<div style="position:absolute;inset:0;-webkit-mask-image:%s"><div style="%s"></div></div>' % (gm, ";".join(istyle))
                else:
                    inner += '<div style="%s"></div>' % ";".join(istyle)
        elif P(node, "Image") and it < 1:
            # unknown image: draw a soft placeholder so the slot is visible
            inner += '<div style="position:absolute;inset:12%%;border-radius:6px;background:%s;opacity:%.2f"></div>' % (
                col(tint or ["C3", .6, .6, .6], 0.35), 1 - it)
    if c == "ViewportFrame":
        inner += ('<div style="position:absolute;left:25%;top:12%;width:50%;height:80%;'
                  'background:radial-gradient(circle at 50% 30%, #ff8a3d 0 22%, transparent 23%),'
                  'radial-gradient(ellipse at 50% 100%, #3a3550 0 45%, transparent 46%);opacity:.9"></div>')
    if c in TEXT:
        text = P(node, "Text", "")
        if c == "TextBox" and not text:
            text = P(node, "PlaceholderText", "")
            tcol = P(node, "PlaceholderColor3")
        else:
            tcol = P(node, "TextColor3")
        tt = P(node, "TextTransparency", 0)
        if text and tt < 1:
            l, t2, r2, b2 = padding_of(node, w, h)
            size, fam, weight = fit_text(node, w - l - r2, h - t2 - b2)
            css_fam = FAMILY.get(fam, ("Montserrat",))[0]
            xa = enum(P(node, "TextXAlignment")) or "Center"
            ya = enum(P(node, "TextYAlignment")) or "Center"
            just = {"Left": "flex-start", "Center": "center", "Right": "flex-end"}[xa]
            align = {"Top": "flex-start", "Center": "center", "Bottom": "flex-end"}[ya]
            wrap = P(node, "TextWrapped", False) or P(node, "TextScaled", False)
            body = html.escape(strip_rich(text)).replace("\n", "<br>")
            ts = ["font-family:'%s'" % css_fam, "font-weight:%d" % weight, "font-size:%dpx" % size,
                  "font-style:" + ("italic" if (P(node, "FontFace") or [0] * 4)[3] == "Italic" else "normal"),
                  "line-height:1", "color:" + col(tcol, 1 - tt), "text-align:" + xa.lower(),
                  "white-space:" + ("normal" if wrap else "nowrap")]
            if text_stroke:
                ts.append("-webkit-text-stroke:%.2fpx %s" % (text_stroke[0] * 2, text_stroke[1]))
                ts.append("paint-order:stroke fill")
            if grad and P(grad, "Enabled", True):
                ts.append("background:" + gradient_css(grad, tcol[1:4], 1 - tt))
                ts.append("-webkit-background-clip:text")
                ts.append("color:transparent")
            elif P(node, "TextStrokeTransparency", 1) < 1:
                a = 1 - P(node, "TextStrokeTransparency", 1)
                sc3 = col(P(node, "TextStrokeColor3"), a)
                ts.append("text-shadow:-1px -1px 0 %s,1px -1px 0 %s,-1px 1px 0 %s,1px 1px 0 %s" % (sc3, sc3, sc3, sc3))
            inner += ('<div style="position:absolute;left:%.1fpx;top:%.1fpx;right:%.1fpx;bottom:%.1fpx;display:flex;'
                      'justify-content:%s;align-items:%s;z-index:0"><span style="%s">%s</span></div>') % (
                l, t2, r2, b2, just, align, ";".join(ts), body)
    if c == "ScrollingFrame":
        sbt = P(node, "ScrollBarThickness", 12)
        if sbt > 0:
            inner += '<div style="position:absolute;right:0;top:4px;width:%dpx;height:40%%;background:%s;border-radius:2px;z-index:999"></div>' % (
                sbt, col(P(node, "ScrollBarImageColor3"), 1 - P(node, "ScrollBarImageTransparency", 0)))
    out.append('<div data-c="%s" data-n="%s" style="%s">%s' % (c, html.escape(node["n"]), ";".join(styles), inner))
    # children
    l, t2, r2, b2 = padding_of(node, w, h)
    cw, ch = max(0, w - l - r2), max(0, h - t2 - b2)
    if c == "ScrollingFrame":
        cv = ud2(P(node, "CanvasSize"))
        cw2, ch2 = cv[0] * w + cv[1], cv[2] * h + cv[3]
        auto = enum(P(node, "AutomaticCanvasSize")) or "None"
        rects, (ew, eh) = layout_children(node, max(cw, cw2 - l - r2) if cw2 > w else cw, ch)
        cpos = v2(P(node, "CanvasPosition"))
        out.append('<div style="position:absolute;inset:0;overflow:hidden;border-radius:%.1fpx">' % radius)
        out.append('<div style="position:absolute;left:%.1fpx;top:%.1fpx;width:%.1fpx;height:%.1fpx">' % (
            l - cpos[0], t2 - cpos[1], cw, ch))
    else:
        rects, _ = layout_children(node, cw, ch)
        if clip:
            out.append('<div style="position:absolute;inset:0;overflow:hidden;border-radius:%.1fpx">' % radius)
        out.append('<div style="position:absolute;left:%.1fpx;top:%.1fpx;width:%.1fpx;height:%.1fpx">' % (l, t2, cw, ch))
    for k in node["k"]:
        if id(k) in rects:
            rx, ry, rw, rh = rects[id(k)]
            emit(k, rx, ry, rw, rh, out)
    out.append("</div>")
    if clip or c == "ScrollingFrame":
        out.append("</div>")
    out.append("</div>")


SCENE = """
<div style="position:absolute;inset:0;background:linear-gradient(#5f8fd6 0%,#9fc3ef 48%,#78b05a 49%,#4e8a3c 100%)"></div>
<div style="position:absolute;left:12%;top:40%;width:9%;height:16%;border-radius:50%;background:#f2a6c4;filter:blur(3px)"></div>
<div style="position:absolute;right:15%;top:30%;width:14%;height:20%;border-radius:50%;background:#f6d38d;opacity:.7;filter:blur(4px)"></div>
"""


def screen_for(dump):
    global W, H
    W, H = PHONE if dump.endswith("_phone.json") else (1920, 1080)
    return json.load(open(dump, encoding="utf-8"))


def screens(root):
    guis = [g for g in root["k"] if g["c"] == "ScreenGui" and P(g, "Enabled", True)]
    return sorted(guis, key=lambda g: P(g, "DisplayOrder", 0))


# ---------------------------------------------------------------- check
def check(dump):
    """Lists visible buttons under 44 px and text under 14 px (phone only), text that doesn't
    fit, and texts / buttons that overlap. Pieces under an open pop-up (ModalDim) are skipped."""
    root = screen_for(dump)
    phone = (W, H) == PHONE
    items, bad = [], []

    def walk(node, x, y, w, h, clip, path, scale):
        if not P(node, "Visible", True):
            return
        sc = child(node, "UIScale")
        s = P(sc, "Scale", 1) if sc else 1
        ax, ay = v2(P(node, "AnchorPoint"))
        x, y, w, h = x + (1 - s) * ax * w, y + (1 - s) * ay * h, w * s, h * s
        scale *= s
        here = (max(x, clip[0]), max(y, clip[1]), min(x + w, clip[2]), min(y + h, clip[3]))
        path = path + [node]
        name = "/".join(n["n"] for n in path)
        seen = here[2] - here[0] > 2 and here[3] - here[1] > 2
        if node["n"] == "ModalDim":
            items.clear()
        if node["c"] in ("TextButton", "ImageButton", "TextBox") and seen:
            items.append(("button", path, here))
            if phone and (w < 43.5 or h < 43.5):
                bad.append("small button %dx%d  %s" % (w, h, name))
            if x < clip[0] - 1 or x + w > clip[2] + 1 or (here[3] - here[1] < h - 1 and not scrolls(path)):
                bad.append("cut off  %s" % name)
        text = strip_rich(P(node, "Text", "") or "") if node["c"] in TEXT else ""
        l, t, r, b = padding_of(node, w / scale, h / scale)
        if text and seen and P(node, "TextTransparency", 0) < 1:
            iw, ih = w / scale - l - r, h / scale - t - b
            size, fam, weight = fit_text(node, iw, ih)
            f = pil_font(fam, weight, size)
            lines = wrap_lines(text, f, iw, True)
            tw, th = max(f.getlength(q) for q in lines), len(lines) * size
            if tw > iw + 2 or th > ih + 2:
                bad.append("text doesn't fit (%s)  %s" % (text[:30], name))
            if phone and size * scale < 13.5:
                bad.append("small text %.0f px (%s)  %s" % (size * scale, text[:30], name))
            ax2 = {"Left": 0, "Center": .5, "Right": 1}[enum(P(node, "TextXAlignment")) or "Center"]
            ay2 = {"Top": 0, "Center": .5, "Bottom": 1}[enum(P(node, "TextYAlignment")) or "Center"]
            tx, ty = x + (l + (iw - tw) * ax2) * scale, y + (t + (ih - th) * ay2) * scale
            box = (max(tx, clip[0]), max(ty, clip[1]), min(tx + tw * scale, clip[2]), min(ty + th * scale, clip[3]))
            if node["n"] != "Shadow":
                items.append(("text", path, box))
        if P(node, "ClipsDescendants", False) or node["c"] == "ScrollingFrame":
            clip = here
        cw, ch = max(0, w / scale - l - r), max(0, h / scale - t - b)
        rects, _ = layout_children(node, cw, ch)
        cx, cy = v2(P(node, "CanvasPosition")) if node["c"] == "ScrollingFrame" else (0, 0)
        for k in sorted(node["k"], key=lambda k: P(k, "ZIndex", 1)):
            if id(k) in rects:
                rx, ry, rw, rh = rects[id(k)]
                walk(k, x + (l + rx - cx) * scale, y + (t + ry - cy) * scale, rw * scale, rh * scale, clip, path, scale)

    def scrolls(path):
        return any(n["c"] == "ScrollingFrame" for n in path[:-1])

    for g in screens(root):
        rects, _ = layout_children(g, W, H)
        for k in sorted(g["k"], key=lambda k: P(k, "ZIndex", 1)):
            if id(k) in rects and k["n"] != "Toasts":
                walk(k, *rects[id(k)], (0, 0, W, H), [], 1.0)
    for i, (ka, pa, a) in enumerate(items):
        for kb, pb, b in items[i + 1:]:
            if min(a[2], b[2]) - max(a[0], b[0]) > 2 and min(a[3], b[3]) - max(a[1], b[1]) > 2:
                if any(n["n"].endswith("Options") for n in pa + pb):
                    continue  # an open dropdown covers what is under it
                nested = any(n is pa[-1] for n in pb) or any(n is pb[-1] for n in pa)
                if not nested:
                    bad.append("overlap  %s  +  %s" % ("/".join(n["n"] for n in pa), "/".join(n["n"] for n in pb)))
    print("\n".join(bad) or "sizes ok")
    return bad


def render(dump, png, scene=True, blur=False):
    use_repo_art()
    root = screen_for(dump)
    out = []
    font_faces = "".join("@font-face{font-family:'%s';src:url('file:///%s');}" % (fam, os.path.join(FONTS, f).replace(os.sep, "/").lstrip("/"))
                         for fam, f in {v[0]: v[1] for v in FAMILY.values()}.items())
    for g in screens(root):
        out.append('<div style="position:absolute;left:0;top:0;width:%dpx;height:%dpx;z-index:%d">' % (W, H, 1 + P(g, "DisplayOrder", 0)))
        rects, _ = layout_children(g, W, H)
        for k in g["k"]:
            if id(k) in rects:
                rx, ry, rw, rh = rects[id(k)]
                emit(k, rx, ry, rw, rh, out)
        out.append("</div>")
    page = ("<html><head><style>%s body{margin:0;width:%dpx;height:%dpx;overflow:hidden;position:relative;"
            "font-family:Montserrat}</style></head><body>%s%s%s</body></html>") % (
        font_faces, W, H, SCENE if scene else "",
        '<div style="position:absolute;inset:0;backdrop-filter:blur(6px);background:rgba(20,20,30,.08)"></div>' if blur else "",
        "".join(out))
    htmlp = os.path.abspath(png[:-4] + ".html")
    open(htmlp, "w", encoding="utf-8").write(page)
    from playwright.sync_api import sync_playwright
    with sync_playwright() as p:
        b = p.chromium.launch(executable_path="/opt/pw-browsers/chromium-1194/chrome-linux/chrome",
                              args=["--allow-file-access-from-files"])
        pg = b.new_page(viewport={"width": W, "height": H})
        pg.goto("file://" + htmlp)
        pg.wait_for_timeout(300)
        pg.screenshot(path=png)
        b.close()
    print("wrote", png)


def load_art_ids(path):
    """--art: map the PNG kit to the ids the dump uses (fake ids from scenario)."""
    m = json.load(open(path))
    for k, v in m.items():
        ASSETS[k] = v


if __name__ == "__main__":
    a = sys.argv[1:]
    if "--art" in a:
        load_art_ids(a[a.index("--art") + 1])
    render(a[0], a[1], scene="--noscene" not in a, blur="--blur" in a)
