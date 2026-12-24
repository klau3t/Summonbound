"""
Currency icons for the "Anime Arcade" UI  ->  transparent PNGs

    blender -b -P make_icons.py -- <out_dir> [size] [name,name,...]

Every icon is a small 3D model rendered with the same look as the UI kit
(tools/UIBuilder/Style.lua): flat cel shading in three tones lit from the
top-left and a thick black "ink" outline (an inverted hull), on a transparent
background. Names: coin, gem, ticket.

The designs take their ideas from the earlier painted icons in
Assets/UI/Currency (pig coin, cut diamond, ticket) but are modelled from scratch here.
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
    "coin": coin, "gem": gem, "ticket": ticket,
}

if __name__ == "__main__":  # make_units.py borrows the helpers above
    os.makedirs(OUT, exist_ok=True)
    for name, build in ICONS.items():
        if ONLY and name not in ONLY:
            continue
        reset()
        build()
        render(name)
