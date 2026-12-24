"""
Unit pictures for the menus  ->  transparent 1024x1024 PNGs

    blender -b -P make_units.py -- <out_dir> [size]

Same cel shading and ink outline as the currency icons (Assets/UI/Icons/make_icons.py).
Every unit stands on the same spot under the same camera and light, so all cards match.
The head is always in the same place: small cards show only that part of the picture
(HEAD in UI.setUnitPicture).

A new unit = one function like flame_shogun() plus a line in UNITS.
Upload the PNG, then paste its image id into AssetIds.Units.
"""
import math, os, sys
import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "Icons"))
import make_icons as K

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = os.path.abspath(args[0]) if args else HERE
K.SIZE = int(args[1]) if len(args) > 1 else 1024
VIEW = 6.6   # camera view, in the same units as the body below (feet 0, top of the hair about 5.6)
INK = 0.075

K.PAL.update({
    "skin":  ((226, 142, 110), (255, 206, 168), (255, 226, 196)),
    "hair":  ((130, 8, 28), (226, 28, 44), (255, 104, 84)),
    "armor": ((18, 14, 30), (44, 38, 62), (92, 82, 124)),
    "cloth": ((92, 6, 24), (186, 20, 40), (240, 70, 70)),
    "trim":  ((190, 100, 12), (255, 188, 40), (255, 238, 150)),
    "pants": ((14, 12, 24), (32, 28, 46), (62, 56, 86)),
    "blade": ((150, 166, 206), (226, 236, 255), (255, 255, 255)),
    "eye":   ((190, 20, 10), (255, 70, 20), (255, 190, 60)),
    "fire1": ((220, 40, 10), (255, 74, 16), (255, 120, 30)),
    "fire2": ((255, 150, 20), (255, 176, 34), (255, 200, 60)),
    "fire3": ((255, 236, 150), (255, 244, 176), (255, 250, 210)),
})


def T(x=0, y=0, z=0):
    return Matrix.Translation((x, y, z))


def R(x=0, y=0, z=0):
    """Degrees. x = nod, y = lean sideways, z = turn."""
    return (Matrix.Rotation(math.radians(z), 4, "Z") @ Matrix.Rotation(math.radians(y), 4, "Y")
            @ Matrix.Rotation(math.radians(x), 4, "X"))


def put(objs, m):
    for o in objs:
        o.matrix_basis = m @ o.matrix_basis
    return objs


def box(size, at, key, bevel=0.08, rot=None, taper=1.0, outline=True):
    """A block with soft edges. taper = width of its top compared to its bottom."""
    x, y, z = (s / 2 for s in size)
    v = [(sx * x * (taper if sz > 0 else 1), sy * y * (taper if sz > 0 else 1), sz * z)
         for sz in (-1, 1) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    f = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    o = K.mesh_obj("Box", v, f)
    o.matrix_basis = T(*at) @ (rot or Matrix())
    K.finish(o, key, bevel=bevel, segs=3, smooth=False, outline=outline, ink=INK)
    return o


def spike(root, bend, tip, width, key, flat=0.6, outline=True):
    """A curved lock (hair, horn): thick at root, passing bend, pointed at tip."""
    a, b, c = Vector(root), Vector(bend), Vector(tip)
    rings, n, steps = [], 6, 7
    for i in range(steps):
        t = i / steps
        p = a.lerp(b, t).lerp(b.lerp(c, t), t)
        d = (b - a).lerp(c - b, t).normalized()
        side = d.cross(Vector((0, 1, 0)))
        side = side.normalized() if side.length > 0.05 else Vector((1, 0, 0))
        up = side.cross(d).normalized()
        w = width * (1 - t) ** 0.75
        rings.append([p + side * math.cos(k * math.tau / n) * w + up * math.sin(k * math.tau / n) * w * flat for k in range(n)])
    v = [p for r in rings for p in r] + [c]
    f = [tuple(range(n))]
    for i in range(steps - 1):
        f += [(i * n + k, (i + 1) * n + k, (i + 1) * n + (k + 1) % n, i * n + (k + 1) % n) for k in range(n)]
    f += [((steps - 1) * n + k, len(v) - 1, (steps - 1) * n + (k + 1) % n) for k in range(n)]
    o = K.mesh_obj("Spike", v, f)
    import bmesh
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free()
    return K.finish(o, key, smooth=False, outline=outline, ink=INK * 0.85)


def plate(pts, depth, at, key, outline=True, flat=False, rot=None, bevel=0.0, ink=INK):
    o = K.prism("Plate", pts, depth)
    o.matrix_basis = T(*at) @ (rot or Matrix())
    return K.finish(o, key, smooth=False, outline=outline, flat=flat, bevel=bevel, segs=2, ink=ink)


def face(y, eye):
    """Sharp anime eyes, brows and a small smirk on the front of the head."""
    objs = []
    for s in (-1, 1):
        m = lambda pts: [(s * x, z) for x, z in pts][::s]
        objs += [
            plate(m([(0.13, -0.17), (0.50, -0.13), (0.56, 0.16), (0.12, 0.03)]), 0.04, (0, y, 0), "white", False, True),
            plate(m([(0.22, -0.16), (0.43, -0.14), (0.45, 0.12), (0.22, 0.06)]), 0.04, (0, y - 0.02, 0), eye, False, True),
            plate(m([(0.29, -0.10), (0.37, -0.09), (0.38, 0.09), (0.29, 0.07)]), 0.04, (0, y - 0.04, 0), "ink", False, True),
            plate(m([(0.23, 0.0), (0.30, 0.0), (0.30, 0.07), (0.23, 0.06)]), 0.04, (0, y - 0.06, 0), "white", False, True),
            plate(m([(0.07, 0.0), (0.56, 0.12), (0.66, 0.26), (0.08, 0.09)]), 0.05, (0, y - 0.05, 0), "ink", False, True),
            plate(m([(0.10, 0.19), (0.58, 0.36), (0.60, 0.46), (0.09, 0.30)]), 0.05, (0, y - 0.05, 0), "hair", False, True),
        ]
    objs.append(plate([(-0.12, -0.42), (0.14, -0.40), (0.24, -0.33), (0.13, -0.36), (-0.12, -0.38)], 0.04, (0, y, 0), "ink", False, True))
    return objs


def flame(h, w, at, lean=0.0, keys=("fire1", "fire2", "fire3")):
    """Flat cartoon fire in three colours."""
    base = [(-0.5, 0.0), (-0.62, 0.22), (-0.46, 0.5), (-0.50, 0.72), (-0.26, 0.56), (-0.14, 0.82), (0.04, 1.12),
            (0.10, 0.78), (0.24, 0.60), (0.40, 0.84), (0.46, 0.52), (0.62, 0.26), (0.5, 0.0), (0.2, -0.08), (-0.2, -0.08)]
    objs = []
    for i, key in enumerate(keys):
        k = 1 - i * 0.3
        pts = [((x * k + z * k * lean) * w, z * k * h) for x, z in base][::-1]
        objs.append(plate(pts, 0.04, (at[0], at[1] - i * 0.06, at[2]), key, outline=i == 0, flat=True))
    return objs


def arm(side, upper, lower):
    """upper / lower = how the shoulder and the elbow are turned."""
    fore = [box((0.52, 0.56, 0.72), (0, 0, -0.42), "armor"), box((0.6, 0.64, 0.14), (0, 0, -0.16), "trim", 0.03),
            box((0.6, 0.64, 0.14), (0, 0, -0.72), "trim", 0.03), box((0.5, 0.54, 0.42), (0, 0, -0.98), "skin", 0.12)]
    put(fore, T(0, 0, -0.78) @ lower)
    top = [box((0.52, 0.56, 0.86), (0, 0, -0.4), "cloth")]
    for i in range(3):  # layered shoulder guard
        k = 1 - i * 0.02
        top.append(box((0.82 * k, 0.94 * k, 0.32), (side * (0.1 + i * 0.07), 0, 0.14 - i * 0.27), "armor", 0.05, R(y=-side * 12)))
        top.append(box((0.86 * k, 0.98 * k, 0.08), (side * (0.12 + i * 0.07), 0, 0.0 - i * 0.27), "trim" if i == 2 else "cloth", 0.02, R(y=-side * 12)))
    return put(top + fore, T(side * 1.0, 0, 3.12) @ upper)


def leg(side, rot):
    objs = [box((0.78, 0.82, 1.1), (0, 0, -0.5), "pants", taper=0.86), box((0.62, 0.66, 0.62), (0, 0, -1.2), "armor"),
            box((0.36, 0.1, 0.6), (0, -0.36, -1.18), "cloth", 0.03), box((0.7, 0.74, 0.12), (0, 0, -0.92), "trim", 0.03),
            box((0.66, 0.92, 0.3), (0, -0.1, -1.6), "pants", 0.1)]
    return put(objs, T(side * 0.42, 0, 1.75) @ rot)


def katana(length=3.5):
    """Runs up along +Z from the hand."""
    b = 0.13
    pts = [(-b, 0.3), (b, 0.3), (b + 0.1, length * 0.55), (b + 0.36, length), (0.10, length * 0.93), (-b + 0.07, length * 0.55)]
    edge = [(b - 0.05, 0.3), (b, 0.3), (b + 0.1, length * 0.55), (b + 0.34, length * 0.985), (b + 0.02, length * 0.55)]
    return [plate(pts, 0.09, (0, 0, 0), "blade"), plate(edge, 0.11, (0, 0, 0), "steel", False, True),
            box((0.52, 0.34, 0.1), (0, 0, 0.27), "trim", 0.03), box((0.17, 0.17, 0.95), (0, 0, -0.25), "cloth", 0.04),
            box((0.22, 0.22, 0.12), (0, 0, -0.74), "trim", 0.03)]


def flame_shogun():
    b = []
    # body
    b += [box((1.62, 0.92, 1.3), (0, 0, 2.62), "armor", 0.1, taper=1.1)]
    for z in (2.2, 2.5, 2.8):
        b.append(box((1.62 + (z - 2) * 0.12, 0.98, 0.09), (0, 0, z), "cloth", 0.02, outline=False))
    b += [plate(K.star_pts(8, 0.3, 0.17), 0.08, (0, -0.55, 2.9), "trim", ink=0.05),
          box((1.7, 1.02, 0.3), (0, 0, 1.98), "cloth", 0.06), box((0.42, 0.2, 0.42), (0, -0.52, 1.98), "trim", 0.06)]
    for x, tilt in ((-0.6, 10), (0, 0), (0.6, -10)):  # skirt of armour plates
        for i in range(2):
            b.append(box((0.56, 0.12, 0.36), (x * (1 + i * 0.12), -0.52 - i * 0.05, 1.68 - i * 0.32), "armor", 0.04, R(x=-6, y=tilt)))
        b.append(box((0.6, 0.15, 0.08), (x * 1.13, -0.58, 1.2), "trim", 0.02, R(x=-6, y=tilt), outline=False))
    for s in (-1, 1):
        b.append(box((0.12, 0.8, 0.62), (s * 0.92, 0, 1.6), "armor", 0.04, R(y=-s * 14)))
    # scarf
    b += [box((1.0, 0.98, 0.3), (0, 0, 3.36), "cloth", 0.12),
          spike((0.2, 0.55, 3.35), (1.5, 0.9, 3.7), (2.5, 0.8, 2.9), 0.34, "cloth", 0.3),
          spike((0.1, 0.6, 3.25), (1.2, 1.0, 3.0), (2.1, 0.9, 2.0), 0.28, "cloth", 0.3)]
    b += leg(-1, R(y=12, x=-6)) + leg(1, R(y=-13, x=8))

    # head
    h = [box((1.36, 1.22, 1.24), (0, 0, 0), "skin", 0.26)] + put(face(-0.64, "eye"), T(0, 0, -0.08))
    h.append(box((1.5, 1.3, 0.72), (0, 0.12, 0.5), "hair", 0.28))
    h.append(box((1.46, 0.7, 1.2), (0, 0.42, 0.0), "hair", 0.24))
    for x, l in ((-0.62, 0.62), (-0.36, 0.42), (-0.1, 0.5), (0.16, 0.34), (0.42, 0.44), (0.64, 0.66)):  # fringe
        h.append(spike((x * 0.9, -0.5, 0.74), (x * 1.08, -0.84, 0.5), (x * 1.0 + 0.08, -0.76, 0.66 - l), 0.2, "hair", 0.5))
    for x, y, z, lx, lz, w in (  # big locks sweeping up and back
            (-0.5, 0.1, 0.6, -1.25, 1.15, 0.36), (-0.2, 0.0, 0.75, -0.62, 1.75, 0.38), (0.12, 0.0, 0.78, 0.22, 1.98, 0.4),
            (0.42, 0.1, 0.7, 1.02, 1.6, 0.38), (0.6, 0.2, 0.45, 1.5, 0.95, 0.34), (-0.62, 0.3, 0.2, -1.36, 0.42, 0.32),
            (0.64, 0.35, 0.1, 1.45, 0.25, 0.32), (-0.55, 0.4, -0.2, -1.15, -0.4, 0.28), (0.58, 0.4, -0.25, 1.2, -0.45, 0.28)):
        h.append(spike((x, y, z), ((x + lx) / 2 - (lz - z) * 0.12, y, (z + lz) / 2 + 0.28), (lx, y + 0.1, lz), w, "hair", 0.7))
    # headband with gold horns
    h.append(box((1.48, 1.36, 0.2), (0, 0, 0.42), "armor", 0.05))
    h.append(plate(K.star_pts(4, 0.26, 0.15), 0.12, (0, -0.86, 0.46), "trim", bevel=0.02, ink=0.05))
    for s in (-1, 1):
        h.append(spike((s * 0.12, -0.84, 0.5), (s * 0.86, -0.95, 0.72), (s * 0.92, -0.9, 1.5), 0.15, "trim", 0.5))
    b += put(h, T(0, -0.05, 4.12) @ R(x=6, y=-4, z=8))

    # one hand holds the sword up beside the head, the other rests low
    upper, lower = R(x=-34, y=34), R(x=-62, z=14)
    b += arm(-1, upper, lower)
    b += arm(1, R(x=14, y=-24), R(x=-34, z=-10))
    put(b, R(z=-20))
    hand = R(z=-20) @ T(-1.0, 0, 3.12) @ upper @ T(0, 0, -0.78) @ lower @ Vector((0, 0, -0.98))
    put(katana(), T(*hand) @ R(y=-13, z=0))
    # fire behind, not turned with the body
    flame(3.1, 2.1, (-1.15, 2.4, 0.1), -0.10)
    flame(3.9, 2.4, (1.05, 2.6, 0.1), 0.06)
    flame(1.3, 1.0, (1.9, -1.6, -0.05), 0.1)
    flame(1.0, 0.8, (-1.95, -1.6, -0.05), -0.1)


UNITS = {"flame_shogun": flame_shogun}

for name, build in UNITS.items():
    K.reset()
    cam = bpy.context.scene.camera
    cam.data.ortho_scale = VIEW
    d = Vector((0, -10, 1.1))
    cam.location = Vector((0, 0, VIEW / 2 - 0.35)) + d
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    bpy.data.objects["Sun"].data.use_shadow = False  # the ink hulls would shade the whole figure
    build()
    bpy.context.scene.render.filepath = os.path.join(OUT, name + ".png")
    bpy.ops.render.render(write_still=True)
