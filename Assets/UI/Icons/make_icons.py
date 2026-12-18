"""
HUD icons (menu tiles + currencies) for the "Anime Arcade" UI  ->  transparent PNGs

    blender -b -P make_icons.py -- <out_dir> [size] [name,name,...]

Every icon is a small 3D model rendered with the same look as the UI kit
(tools/UIBuilder/Style.lua): flat cel shading in three tones lit from the
top-left and a thick black "ink" outline (an inverted hull), on a transparent
background. Names: play, party, warp, quests, coin, gem, ticket.

The designs take their ideas from the earlier painted icons in
Assets/UI/MenuIcons and Assets/UI/Currency (play medal, laurel shield with
three heroes, spiral portal, scroll over crossed swords, pig coin, cut
diamond, ticket) but are modelled from scratch here.
"""
import math, os, sys
import bpy, bmesh
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = os.path.abspath(args[0] if args else os.path.dirname(os.path.abspath(__file__)))
SIZE = int(args[1]) if len(args) > 1 else 512
ONLY = set(args[2].split(",")) if len(args) > 2 else None

INK_WIDTH = 0.05    # outline thickness in world units
ORTHO = 2.75        # camera view width; every icon fits in about -1.3..1.3


def lin(r, g, b):
    """sRGB 0-255 -> linear RGBA (Blender's colour inputs are linear)."""
    f = lambda c: (c / 255) ** 2.2
    return (f(r), f(g), f(b), 1)


# three tones per colour: shadow, base, light
PAL = {
    "yellow": ((232, 140, 20), (255, 210, 60), (255, 246, 170)),
    "gold":   ((196, 110, 10), (255, 190, 36), (255, 236, 130)),
    "orange": ((214, 70, 10), (255, 130, 30), (255, 210, 110)),
    "cyan":   ((24, 120, 230), (70, 205, 255), (196, 246, 255)),
    "navy":   ((20, 24, 70), (40, 52, 120), (80, 104, 190)),
    "steel":  ((60, 80, 150), (110, 146, 214), (200, 220, 255)),
    "gem":    ((32, 70, 220), (64, 160, 255), (190, 236, 255)),
    "lime":   ((30, 150, 70), (100, 220, 90), (200, 255, 160)),
    "leaf":   ((40, 120, 50), (90, 190, 80), (170, 240, 140)),
    "white":  ((150, 160, 210), (230, 236, 255), (255, 255, 255)),
    "violet": ((40, 16, 100), (78, 36, 170), (130, 90, 230)),
    "purple": ((110, 50, 220), (170, 110, 255), (225, 200, 255)),
    "paper":  ((214, 172, 110), (255, 236, 196), (255, 252, 236)),
    "wood":   ((140, 76, 36), (206, 132, 64), (246, 196, 120)),
    "silver": ((120, 130, 170), (205, 214, 240), (255, 255, 255)),
    "red":    ((160, 16, 36), (232, 44, 64), (255, 140, 140)),
    "pinky":  ((214, 110, 120), (255, 170, 170), (255, 220, 215)),
    "ticket": ((190, 26, 60), (250, 64, 104), (255, 160, 185)),
    "ink":    ((10, 8, 24), (24, 18, 44), (50, 40, 80)),
}


# ------------------------------------------------------------------ scene
def reset():
    global _ink
    _ink = None  # the factory reset deletes it
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    for engine in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            sc.render.engine = engine
            break
        except TypeError:
            pass
    sc.render.film_transparent = True
    sc.render.resolution_x = sc.render.resolution_y = SIZE
    sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    world = bpy.data.worlds.new("World")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[1].default_value = 0
    sc.world = world

    cam = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = ORTHO
    cam.location = (0, -10, 0)
    cam.rotation_euler = (math.radians(90), 0, 0)
    sc.collection.objects.link(cam)
    sc.camera = cam

    # key light from the top-left, a little in front
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    sun.data.energy = 4.0
    d = Vector((1.0, 1.4, -1.3)).normalized()
    sun.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(sun)


_ink = None


def ink_material():
    global _ink
    if _ink:
        return _ink
    m = bpy.data.materials.new("Ink")
    m.use_nodes = True
    nodes = m.node_tree.nodes
    nodes.clear()
    out = nodes.new("ShaderNodeOutputMaterial")
    em = nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = lin(10, 8, 24)
    m.node_tree.links.new(em.outputs[0], out.inputs["Surface"])
    m.use_backface_culling = True  # only the hull's back faces show: the outline
    _ink = m
    return m


def toon(key):
    dark, base, light = PAL[key]
    m = bpy.data.materials.new("Toon_" + key)
    m.use_nodes = True
    nt = m.node_tree
    nodes = nt.nodes
    nodes.clear()
    out = nodes.new("ShaderNodeOutputMaterial")
    diff = nodes.new("ShaderNodeBsdfDiffuse")
    s2r = nodes.new("ShaderNodeShaderToRGB")
    ramp = nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "CONSTANT"
    els = ramp.color_ramp.elements
    els[0].position, els[0].color = 0.0, lin(*dark)
    els[1].position, els[1].color = 0.28, lin(*base)
    e = els.new(0.82)
    e.color = lin(*light)
    em = nodes.new("ShaderNodeEmission")
    nt.links.new(diff.outputs[0], s2r.inputs[0])
    nt.links.new(s2r.outputs["Color"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], em.inputs["Color"])
    nt.links.new(em.outputs[0], out.inputs["Surface"])
    return m


def solid(key):
    """Unlit material in the palette's base colour (flat cartoon fills like fire)."""
    m = bpy.data.materials.new("Solid_" + key)
    m.use_nodes = True
    nodes = m.node_tree.nodes
    nodes.clear()
    out = nodes.new("ShaderNodeOutputMaterial")
    em = nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = lin(*PAL[key][1])
    m.node_tree.links.new(em.outputs[0], out.inputs["Surface"])
    return m


def finish(obj, key, bevel=0.0, segs=4, smooth=True, outline=True, ink=INK_WIDTH, flat=False):
    """Material, optional rounded edges, smooth shading and the ink outline."""
    obj.data.materials.append(solid(key) if flat else toon(key))
    if bevel > 0:
        b = obj.modifiers.new("Bevel", "BEVEL")
        b.width = bevel
        b.segments = segs
        b.limit_method = "ANGLE"
    if smooth and obj.type == "MESH":
        for p in obj.data.polygons:
            p.use_smooth = True
    if outline:
        obj.data.materials.append(ink_material())
        s = obj.modifiers.new("Ink", "SOLIDIFY")
        s.thickness = ink
        s.offset = 1
        s.use_flip_normals = True
        s.use_rim = False
        s.material_offset = 1
    return obj


def link(obj):
    bpy.context.scene.collection.objects.link(obj)
    return obj


# ------------------------------------------------------------------ 2D shape helpers (x, z)
def xf(pts, angle=0.0, scale=1.0, dx=0.0, dz=0.0):
    """Rotate (degrees, counter-clockwise), scale and move a 2D outline."""
    a = math.radians(angle)
    c, s = math.cos(a), math.sin(a)
    sx, sz = (scale, scale) if not isinstance(scale, tuple) else scale
    return [(dx + (x * sx) * c - (z * sz) * s, dz + (x * sx) * s + (z * sz) * c) for x, z in pts]


def star_pts(n=5, r_out=1.0, r_in=0.45, rot=90):
    pts = []
    for i in range(n * 2):
        a = math.radians(rot + i * 180 / n)
        r = r_out if i % 2 == 0 else r_in
        pts.append((r * math.cos(a), r * math.sin(a)))
    return pts


def leaf_pts(length=1.0, width=0.36, steps=10):
    """A pointed leaf / feather along +x, base at the origin."""
    top, bottom = [], []
    for i in range(steps + 1):
        t = i / steps
        x = t * length
        w = width / 2 * math.sin(math.pi * t) ** 0.8
        top.append((x, w))
        bottom.append((x, -w))
    return top + bottom[-2:0:-1]


def shield_pts(w=0.82, top=0.8, mid=0.05, tip=-0.98, steps=12):
    """Heater shield: flat-ish top, straight sides, curving to a point."""
    right = [(w, top)]
    for i in range(steps + 1):
        t = i / steps
        # quadratic curve from (w, mid) via (w, tip*0.55) to (0, tip)
        p0, p1, p2 = (w, mid), (w * 0.95, tip * 0.6), (0, tip)
        x = (1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0]
        z = (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1]
        right.append((x, z))
    left = [(-x, z) for x, z in reversed(right[:-1])]
    # back across the top, left to right, with a slight arch
    arch = [(x, top + 0.06 * math.cos(math.pi * x / (2 * w))) for x in (-w * 0.5, 0, w * 0.5)]
    return right + left + arch


def prism(name, pts, depth, y=0.0):
    """A flat 2D outline (x, z points) pushed back along Y into a slab centred on y."""
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    front = [bm.verts.new((x, y - depth / 2, z)) for x, z in pts]
    face = bm.faces.new(front)
    ret = bmesh.ops.extrude_face_region(bm, geom=[face])
    moved = [g for g in ret["geom"] if isinstance(g, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, verts=moved, vec=(0, depth, 0))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    return link(bpy.data.objects.new(name, me))


def mesh_obj(name, verts, faces):
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    return link(bpy.data.objects.new(name, me))


def sphere(name, r, loc, scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=loc, segments=48, ring_count=24)
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    return o


def cylinder(name, r, depth, loc, rot=(0, 0, 0), verts=64, scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=depth, location=loc, rotation=rot, vertices=verts)
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    return o


def tube(name, pts3, radius):
    """A round tube along a list of (x, y, z) points (spirals, swooshes)."""
    cu = bpy.data.curves.new(name, "CURVE")
    cu.dimensions = "3D"
    cu.bevel_depth = radius
    cu.bevel_resolution = 6
    cu.use_fill_caps = True
    sp = cu.splines.new("POLY")
    sp.points.add(len(pts3) - 1)
    for i, p in enumerate(pts3):
        sp.points[i].co = (p[0], p[1], p[2], 1)
    obj = link(bpy.data.objects.new(name, cu))
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.convert(target="MESH")
    return bpy.context.active_object


def group(objs, rx=0, ry=0, rz=0, scale=1.0, offset=(0, 0, 0)):
    """Turn and size a group of objects together so the icon reads as 3D."""
    empty = link(bpy.data.objects.new("Pivot", None))
    for o in objs:
        o.parent = empty
    empty.rotation_euler = (math.radians(rx), math.radians(ry), math.radians(rz))
    empty.scale = (scale, scale, scale)
    empty.location = offset
    return empty


def render(name):
    path = os.path.join(OUT, name + ".png")
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    print("wrote", path)


# ------------------------------------------------------------------ menu icons
def play_arrow(y=-0.3, scale=1.0, dx=0.06, dz=0.0, key="yellow"):
    tri = prism("Play", xf([(-0.36, 0.48), (0.56, 0.0), (-0.36, -0.48)], 0, scale, dx, dz), 0.3 * scale, y=y)
    return finish(tri, key, bevel=0.11 * scale, segs=6)


def flame_pts(length=1.0, width=0.3, bend=0.15, steps=28):
    """A flame tongue along +x: round fat base, curling (S-bend) to a sharp tip."""
    top, bottom = [], []
    for i in range(steps + 1):
        t = i / steps
        x = t * length
        # round bulb for the first 35%, then an even taper to the tip
        w = width / 2 * (math.sin(math.pi / 2 * t / 0.35) if t < 0.35 else ((1 - t) / 0.65) ** 1.1)
        off = bend * length * (t * t - 0.4 * math.sin(math.pi * t) * t)
        top.append((x, off + w))
        bottom.append((x, off - w))
    return top + bottom[-2:0:-1]


def play():
    """Blazing medal: play arrow on a red disc, gold bezel, ring of fire in three layers, embers."""
    objs = []
    R = 0.72
    layers = (  # (count, base length, width, colour, depth, phase): fat, rounded tongues
        (10, 0.62, 0.52, "red", 0.2, 0.0),
        (10, 0.46, 0.42, "orange", 0.15, 0.5),
        (8, 0.3, 0.3, "yellow", 0.11, 0.25),
    )
    for count, base, width, key, y, phase in layers:
        for i in range(count):
            a = math.radians(90 + (i + phase) * 360 / count)
            ca, sa = math.cos(a), math.sin(a)
            vx, vz = ca, sa + 0.8  # outward, bent upward; longer at the top
            ln = base * (0.7 + 0.6 * (0.5 + 0.5 * sa))
            heading = math.degrees(math.atan2(vz, vx))
            bend = 0.32 if (i % 2) else -0.24
            f = prism("Flame", xf(flame_pts(ln, width, bend), heading, 1, R * ca * 0.92, R * sa * 0.92), 0.08, y=y)
            objs.append(finish(f, key, smooth=False, ink=0.035, flat=True))  # one clean colour per flame
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=0.09, location=(0, 0.02, 0),
                                     rotation=(math.radians(90), 0, 0), major_segments=96, minor_segments=24)
    objs.append(finish(bpy.context.active_object, "orange"))
    disc = cylinder("Disc", R - 0.04, 0.14, (0, 0.04, 0), rot=(math.radians(90), 0, 0), verts=96)
    objs.append(finish(disc, "red", outline=False))
    bpy.ops.mesh.primitive_torus_add(major_radius=R - 0.1, minor_radius=0.045, location=(0, -0.04, 0),
                                     rotation=(math.radians(90), 0, 0), major_segments=96, minor_segments=16)
    objs.append(finish(bpy.context.active_object, "gold", ink=0.03))
    # soft light patch on the upper-left of the disc
    glow = cylinder("Glow", 0.32, 0.02, (-0.18, -0.04, 0.24), rot=(math.radians(90), 0, 0), verts=48, scale=(1.2, 0.7, 1))
    objs.append(finish(glow, "pinky", outline=False))
    objs.append(play_arrow(y=-0.26, scale=1.0, dx=0.07))
    # embers
    embers = ((0.95, 0.95, 0.09), (-0.98, 0.78, 0.07), (0.62, 1.15, 0.06), (-0.4, 1.12, 0.05))
    for x, z, s in embers:
        e = prism("Ember", xf(star_pts(4, s * 1.6, s * 0.55), 0, 1, x, z), 0.05, y=-0.3)
        objs.append(finish(e, "yellow", smooth=False, ink=0.025))
    group(objs, rx=-8, rz=-12, scale=0.95, offset=(0, 0, -0.05))


def party():
    """Shield with laurels, a star on top and three heroes in front."""
    objs = []
    r = 0.92
    for side in (-1, 1):  # laurel branches hugging each side, bottom to top
        def at(ang):
            a = ang if side < 0 else 180 - ang
            return a, r * math.cos(math.radians(a)), r * math.sin(math.radians(a)) - 0.05
        stem = [(lambda a, x, z: (x, 0.24, z))(*at(250 - 115 * i / 20)) for i in range(21)]
        objs.append(finish(tube("Stem", stem, 0.035), "leaf", ink=0.03))
        for i in range(5):
            a, cx, cz = at(245 - 100 * i / 4)
            # a pair of leaves pointing up along the branch, one each side of it
            heading = (a - 90) if side < 0 else (a + 90)
            for out in (1, -1):
                leaf = prism("Leaf", xf(leaf_pts(0.34, 0.16), heading + out * 28, 1, cx, cz), 0.06, y=0.22)
                objs.append(finish(leaf, "leaf" if out > 0 else "lime", bevel=0.02, segs=2))
    sh = prism("Shield", shield_pts(0.76, 0.74, 0.02, -0.92), 0.22, y=0.05)
    objs.append(finish(sh, "steel", bevel=0.06, segs=3))
    st = prism("Star", star_pts(5, 0.24, 0.1), 0.14, y=-0.12)
    st.location.z = 0.82
    objs.append(finish(st, "gold", bevel=0.03, segs=2))
    people = [  # x, z of feet, scale, colour, depth; back ones first
        (-0.4, -0.62, 0.72, "lime", -0.18),
        (0.4, -0.62, 0.72, "orange", -0.18),
        (0.0, -0.7, 0.9, "cyan", -0.32),
    ]
    for x, z0, s, key, y in people:
        body = cylinder("Body", 0.32 * s, 0.6 * s, (x, y, z0 + 0.3 * s))
        objs.append(finish(body, key, bevel=0.22 * s, segs=6))
        head = sphere("Head", 0.24 * s, (x, y, z0 + 0.6 * s + 0.19 * s))
        objs.append(finish(head, key))
    group(objs, rx=-6, rz=-8, scale=1.0)


def warp():
    """Spiked portal frame with a swirling vortex."""
    objs = []
    frame = prism("Frame", star_pts(8, 1.2, 0.92, rot=90), 0.16, y=0.12)
    objs.append(finish(frame, "navy", bevel=0.04, segs=2))
    tips = prism("Tips", star_pts(4, 1.25, 0.5, rot=90), 0.1, y=0.02)
    objs.append(finish(tips, "cyan", bevel=0.03, segs=2))
    bpy.ops.mesh.primitive_torus_add(major_radius=0.78, minor_radius=0.13, location=(0, -0.04, 0),
                                     rotation=(math.radians(90), 0, 0), major_segments=72, minor_segments=24)
    objs.append(finish(bpy.context.active_object, "purple"))
    disc = cylinder("Disc", 0.72, 0.1, (0, 0.0, 0), rot=(math.radians(90), 0, 0))
    objs.append(finish(disc, "violet", outline=False))
    for k in range(2):  # two spiral arms
        pts = []
        for i in range(70):
            t = i / 69
            a = t * 2.0 * math.pi + k * math.pi
            r = 0.6 * (1 - t) + 0.08
            pts.append((r * math.cos(a), -0.08, r * math.sin(a)))
        objs.append(finish(tube("Arm", pts, 0.05), "cyan", ink=0.03))
    objs.append(finish(sphere("Core", 0.12, (0, -0.1, 0)), "white"))  # bright eye of the vortex
    group(objs, rx=-8, rz=-12, scale=0.98)


def sword(angle):
    """A sword pointing up, turned by angle (degrees)."""
    parts = []
    # long enough that the tip and the handle both stick out past the scroll
    blade = prism("Blade", xf([(-0.09, -0.3), (0.09, -0.3), (0.09, 1.25), (0, 1.45), (-0.09, 1.25)], angle), 0.06, y=0.3)
    parts.append(finish(blade, "silver", bevel=0.015, segs=2, smooth=False))
    guard = prism("Guard", xf([(-0.3, -0.42), (0.3, -0.42), (0.3, -0.3), (-0.3, -0.3)], angle), 0.1, y=0.3)
    parts.append(finish(guard, "gold", bevel=0.03, segs=2))
    grip = prism("Grip", xf([(-0.06, -0.85), (0.06, -0.85), (0.06, -0.42), (-0.06, -0.42)], angle), 0.08, y=0.3)
    parts.append(finish(grip, "wood", bevel=0.02, segs=2))
    px, pz = xf([(0, -0.93)], angle)[0]
    parts.append(finish(sphere("Pommel", 0.1, (px, 0.3, pz)), "gold"))
    return parts


def quests():
    """Quest scroll in front of two crossed swords, with a red wax seal."""
    objs = sword(38) + sword(-38)
    paper = prism("Paper", [(-0.56, 0.56), (0.56, 0.56), (0.56, -0.56), (-0.56, -0.56)], 0.08)
    objs.append(finish(paper, "paper", bevel=0.03, segs=2))
    for z in (0.64, -0.64):
        r = cylinder("Roll", 0.14, 1.34, (0, -0.02, z), rot=(0, math.radians(90), 0), verts=48)
        objs.append(finish(r, "paper", bevel=0.05, segs=3))
        for x in (-0.72, 0.72):
            k = cylinder("Knob", 0.09, 0.14, (x, -0.02, z), rot=(0, math.radians(90), 0), verts=32)
            objs.append(finish(k, "wood", bevel=0.03, segs=2))
    for i, w in enumerate((0.7, 0.8, 0.5)):  # writing lines
        ln = prism("Line", [(-0.4, 0.3 - i * 0.2), (-0.4 + w, 0.3 - i * 0.2), (-0.4 + w, 0.24 - i * 0.2), (-0.4, 0.24 - i * 0.2)], 0.03, y=-0.06)
        objs.append(finish(ln, "wood", outline=False))
    seal = cylinder("Seal", 0.24, 0.1, (0.34, -0.12, -0.36), rot=(math.radians(90), 0, 0), verts=12)
    objs.append(finish(seal, "red", bevel=0.05, segs=3))
    st = prism("SealStar", xf(star_pts(5, 0.13, 0.06), 0, 1, 0.34, -0.36), 0.08, y=-0.18)
    objs.append(finish(st, "red", ink=0.025))
    group(objs, rx=-6, rz=-10, scale=1.0)


# ------------------------------------------------------------------ currencies
def coin():
    """Chunky gold coin with a cheerful pig face on it."""
    objs = []
    body = cylinder("Coin", 1.0, 0.3, (0, 0, 0), rot=(math.radians(90), 0, 0), verts=96)
    objs.append(finish(body, "gold", bevel=0.1, segs=5))
    face = cylinder("Face", 0.78, 0.34, (0, 0, 0), rot=(math.radians(90), 0, 0), verts=96)
    objs.append(finish(face, "yellow", bevel=0.04, segs=3, ink=0.03))
    for x in (-0.42, 0.42):  # ears
        ear = prism("Ear", xf([(-0.16, 0), (0.16, 0), (0, 0.24)], 18 if x < 0 else -18, 1, x, 0.36), 0.08, y=-0.18)
        objs.append(finish(ear, "gold", bevel=0.03, segs=2))
    snout = cylinder("Snout", 0.3, 0.12, (0, -0.2, -0.12), rot=(math.radians(90), 0, 0), verts=48, scale=(1.25, 0.9, 1))
    objs.append(finish(snout, "gold", bevel=0.04, segs=3))
    for x in (-0.12, 0.12):
        objs.append(finish(sphere("Nostril", 0.065, (x, -0.27, -0.12), scale=(0.8, 0.5, 1.2)), "ink", outline=False))
    for x in (-0.3, 0.3):
        objs.append(finish(sphere("Eye", 0.08, (x, -0.2, 0.18), scale=(1, 0.5, 1.2)), "ink", outline=False))
    group(objs, rx=-6, rz=-24, scale=1.05)


def gem():
    """Classic cut diamond seen from the side: flat top, wide crown, long point."""
    n = 10
    verts, faces = [], []
    for i in range(n):          # table ring 0..n-1 (the flat top)
        a = math.radians(i * 360 / n)
        verts.append((0.56 * math.cos(a), 0.56 * math.sin(a), 0.62))
    for i in range(n):          # girdle ring n..2n-1 (widest point)
        a = math.radians(i * 360 / n + 180 / n)
        verts.append((1.0 * math.cos(a), 1.0 * math.sin(a), 0.26))
    verts.append((0, 0, -1.02))  # culet (bottom point)
    tip = 2 * n
    faces.append(list(range(n)))
    for i in range(n):
        j = (i + 1) % n
        faces.append([i, j, n + i])            # crown, alternating triangles
        faces.append([j, n + j, n + i])
        faces.append([n + i, n + j, tip])      # pavilion
    g = mesh_obj("Gem", verts, faces)
    bm = bmesh.new()
    bm.from_mesh(g.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(g.data)
    bm.free()
    finish(g, "gem", smooth=False)
    g.rotation_euler = (math.radians(16), 0, math.radians(9))  # top tipped toward the camera
    g.location = (0, 0, 0.04)
    g.scale = (1.15, 1.15, 1.05)
    # sparkles
    for (x, z, s) in ((0.86, 0.78, 0.24), (-0.9, -0.3, 0.15)):
        sp = prism("Spark", xf(star_pts(4, s, s * 0.3), 0, 1, x, z), 0.05, y=-1.4)
        finish(sp, "white", smooth=False)


def ticket_pts(W, H, rc, rn):
    pts = []

    def arc(cx, cz, r, a0, a1, steps=10):
        for i in range(steps + 1):
            a = math.radians(a0 + (a1 - a0) * i / steps)
            pts.append((cx + r * math.cos(a), cz + r * math.sin(a)))

    arc(W - rc, H - rc, rc, 90, 0)
    arc(W, 0, rn, 90, 270)          # right notch, bites inward
    arc(W - rc, -H + rc, rc, 0, -90)
    arc(-W + rc, -H + rc, rc, -90, -180)
    arc(-W, 0, rn, -90, 90)         # left notch
    arc(-W + rc, H - rc, rc, 180, 90)
    pts.reverse()
    return pts


def ticket():
    """Red admission ticket with a gold star and a light inner border."""
    objs = []
    body = prism("Ticket", ticket_pts(1.0, 0.62, 0.16, 0.2), 0.2)
    objs.append(finish(body, "ticket", bevel=0.05, segs=3))
    band = prism("Band", ticket_pts(0.82, 0.46, 0.1, 0.14), 0.06, y=-0.11)
    objs.append(finish(band, "pinky", outline=False))
    inner = prism("Inner", ticket_pts(0.76, 0.4, 0.08, 0.12), 0.06, y=-0.13)
    objs.append(finish(inner, "ticket", outline=False))
    st = prism("Star", star_pts(5, 0.34, 0.15), 0.18, y=-0.2)
    objs.append(finish(st, "gold", bevel=0.04, segs=3))
    group(objs, rx=-8, ry=-14, rz=-12, scale=1.08)


ICONS = {
    "play": play, "party": party, "warp": warp, "quests": quests,
    "coin": coin, "gem": gem, "ticket": ticket,
}

os.makedirs(OUT, exist_ok=True)
for name, build in ICONS.items():
    if ONLY and name not in ONLY:
        continue
    reset()
    build()
    render(name)
