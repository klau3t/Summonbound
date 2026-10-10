"""
Ancient medieval gold coin  ->  transparent PNG

Run with Blender's Python:   blender -b -P make_gold_coin.py -- out.png [size]
or with the bpy module:      python make_gold_coin.py out.png [size]

Hammered gold disc, raised rim, beaded border, and a cute cartoon pig
in the centre. Edit the settings below to taste.
"""
import math, random, sys
import bpy, bmesh
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
import os
OUT = os.path.abspath(args[0] if args else "gold_coin.png")
SIZE = int(args[1]) if len(args) > 1 else 1024
SAMPLES = 128

GOLD = (1.0, 0.70, 0.18, 1)       # base color
AGED = (0.22, 0.09, 0.015, 1)      # color in the crevices
BEADS = 32                        # pellets on the border
TILT_X, TILT_Y = 10, -7          # degrees the coin is turned toward the camera

random.seed(7)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

# ---------------- material ----------------
def gold_material():
    m = bpy.data.materials.new("AncientGold")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Metallic"].default_value = 1.0

    ao = nt.nodes.new("ShaderNodeAmbientOcclusion")
    ao.inputs["Distance"].default_value = 0.2
    ao.samples = 16

    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 38
    noise.inputs["Detail"].default_value = 12
    noise.inputs["Roughness"].default_value = 0.6
    noise2 = nt.nodes.new("ShaderNodeTexNoise")
    noise2.inputs["Scale"].default_value = 4
    noise2.inputs["Detail"].default_value = 3

    # crevices darker + brown, noisy wear
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.25
    ramp.color_ramp.elements[0].color = AGED
    ramp.color_ramp.elements[1].position = 0.85
    ramp.color_ramp.elements[1].color = GOLD
    mixv = nt.nodes.new("ShaderNodeMath"); mixv.operation = "MULTIPLY"
    nt.links.new(ao.outputs["AO"], mixv.inputs[0])
    nt.links.new(noise2.outputs["Fac"], mixv.inputs[1])
    # keep it bright: remap
    mapr = nt.nodes.new("ShaderNodeMapRange")
    mapr.inputs["From Min"].default_value = 0.0
    mapr.inputs["From Max"].default_value = 0.7
    mapr.inputs["To Min"].default_value = 0.12
    mapr.inputs["To Max"].default_value = 1.0
    mapr.clamp = True
    nt.links.new(mixv.outputs[0], mapr.inputs["Value"])
    nt.links.new(mapr.outputs["Result"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])

    # roughness: polished on high points, dull in dirt
    rough = nt.nodes.new("ShaderNodeMapRange")
    rough.inputs["To Min"].default_value = 0.50
    rough.inputs["To Max"].default_value = 0.12
    nt.links.new(mapr.outputs["Result"], rough.inputs["Value"])
    nt.links.new(rough.outputs["Result"], bsdf.inputs["Roughness"])

    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.25
    bump.inputs["Distance"].default_value = 0.02
    nt.links.new(noise.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return m

gold = gold_material()

def finish(obj, smooth=True, bevel=0.006):
    obj.data.materials.append(gold)
    if smooth:
        for p in obj.data.polygons:
            p.use_smooth = True
    if bevel:
        b = obj.modifiers.new("Bevel", "BEVEL")
        b.width = bevel; b.segments = 3; b.limit_method = "ANGLE"
    return obj

def from_poly(name, pts, height, z, bevel=0.006):
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    verts = [bm.verts.new((x, y, 0)) for x, y in pts]
    face = bm.faces.new(verts)
    r = bmesh.ops.extrude_face_region(bm, geom=[face])
    for v in [e for e in r["geom"] if isinstance(e, bmesh.types.BMVert)]:
        v.co.z += height
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    obj = bpy.data.objects.new(name, me)
    scene.collection.objects.link(obj)
    obj.location.z = z
    return finish(obj, smooth=False, bevel=bevel)

def torus(name, major, minor, z, squash=1.0):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor,
                                     major_segments=128, minor_segments=24, location=(0, 0, z))
    o = bpy.context.active_object; o.name = name
    o.scale.z = squash
    return finish(o, bevel=0)

# ---------------- the coin ----------------
R = 1.0
# hand-struck disc: slightly irregular outline, finely hammered by the material bump
bpy.ops.mesh.primitive_cylinder_add(vertices=256, radius=R * 0.985, depth=0.10, location=(0, 0, 0),
                                    end_fill_type="TRIFAN")
base = bpy.context.active_object; base.name = "Disc"
harm = [(k, random.uniform(0, 6.28), random.uniform(0.3, 1.0) * 0.012 / k) for k in (2, 3, 5, 7)]
for v in base.data.vertices:
    ang = math.atan2(v.co.y, v.co.x)
    f = 1 + sum(amp * math.sin(k * ang + ph) for k, ph, amp in harm)
    v.co.x *= f; v.co.y *= f
finish(base, bevel=0)

TOP = 0.05
# raised outer rim
torus("Rim", R * 0.955, 0.042, TOP, squash=0.8)
torus("RimIn", R * 0.865, 0.014, TOP - 0.004, squash=0.9)
# beaded border between rim and the field
for i in range(BEADS):
    a = 2 * math.pi * i / BEADS
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=0.034,
                                         location=(math.cos(a) * 0.80, math.sin(a) * 0.80, TOP))
    b = bpy.context.active_object; b.scale.z = 0.7
    finish(b, bevel=0)
torus("FieldRing", R * 0.735, 0.012, TOP - 0.004, squash=0.9)

# cute cartoon pig (side view, facing left), built from puffy rounded forms
_before = set(scene.objects)

def blob(name, loc, size, rot_z=0.0, mat=None):
    """Smooth ellipsoid: size = (rx, ry, rz)."""
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=1.0,
                                         location=(loc[0], loc[1], loc[2]))
    o = bpy.context.active_object; o.name = name
    o.scale = size
    o.rotation_euler.z = math.radians(rot_z)
    for pgn in o.data.polygons:
        pgn.use_smooth = True
    o.data.materials.append(mat or gold)
    return o

ink = bpy.data.materials.new("PigInk")          # glossy dark enamel for eyes + nostrils
ink.use_nodes = True
_b = ink.node_tree.nodes["Principled BSDF"]
_b.inputs["Base Color"].default_value = (0.035, 0.02, 0.012, 1)
_b.inputs["Metallic"].default_value = 0.2
_b.inputs["Roughness"].default_value = 0.12

Z0 = TOP - 0.01
# legs first (they tuck under the body)
for x in (-0.30, -0.16, 0.27, 0.41):
    blob("Leg", (x, -0.31, Z0 - 0.005), (0.068, 0.13, 0.065))
# body and head (head slightly higher so it reads as a separate round form)
blob("Body", (0.02, 0.03, Z0), (0.52, 0.36, 0.10))
blob("Head", (-0.38, -0.01, Z0), (0.21, 0.21, 0.115))
# ears
blob("Ear1", (-0.47, 0.19, Z0 + 0.05), (0.05, 0.095, 0.035), rot_z=40)
blob("Ear2", (-0.24, 0.26, Z0 + 0.06), (0.065, 0.10, 0.04), rot_z=-30)
# snout + nostrils
blob("Snout", (-0.53, -0.07, Z0 + 0.05), (0.085, 0.075, 0.06))
blob("NostrilL", (-0.555, -0.07, Z0 + 0.105), (0.016, 0.03, 0.015), mat=ink)
blob("NostrilR", (-0.50, -0.07, Z0 + 0.105), (0.016, 0.03, 0.015), mat=ink)
# eyes
blob("EyeL", (-0.435, 0.08, Z0 + 0.11), (0.04, 0.045, 0.028), mat=ink)
blob("EyeR", (-0.345, 0.08, Z0 + 0.12), (0.04, 0.045, 0.028), mat=ink)
# curly tail: a little spiral
cu = bpy.data.curves.new("Tail", "CURVE"); cu.dimensions = "3D"
cu.bevel_depth = 0.018; cu.bevel_resolution = 6; cu.resolution_u = 24
sp = cu.splines.new("POLY"); n = 40; sp.points.add(n - 1)
for i in range(n):
    t = i / (n - 1)
    ang = math.pi * 0.2 + t * 2.3 * math.pi
    rad = 0.10 * (1 - 0.75 * t)
    sp.points[i].co = (0.56 + 0.04 * (1 - t) + rad * math.cos(ang) * 0.9, 0.12 + rad * math.sin(ang), Z0 + 0.075, 1)
cu.materials.append(gold)
tail = bpy.data.objects.new("Tail", cu); scene.collection.objects.link(tail)

# three pearls above the pig
for x in (-0.13, 0.0, 0.13):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=18, ring_count=10, radius=0.036,
                                         location=(x, 0.56, TOP))
    q = bpy.context.active_object; q.scale.z = 0.7; finish(q, bevel=0)

# fit it in the field (sideways/up-down only, keep its relief height)
PIG_SCALE = 1.02
for o in set(scene.objects) - _before:
    o.location.x *= PIG_SCALE; o.location.y *= PIG_SCALE
    o.scale.x *= PIG_SCALE; o.scale.y *= PIG_SCALE
    o.location.y -= 0.02

# a rough pip ring mimicking worn inscription marks
for i in range(48):
    a = 2 * math.pi * (i + 0.5) / 48
    bpy.ops.mesh.primitive_cube_add(size=1, location=(math.cos(a) * 0.905, math.sin(a) * 0.905, TOP - 0.01))
    t = bpy.context.active_object
    t.scale = (0.045, 0.012, 0.012)
    t.rotation_euler.z = a + math.pi / 2
    finish(t, smooth=False, bevel=0.002)

# back side: a plain rim + disc so the edge reads right when tilted
bpy.ops.mesh.primitive_torus_add(major_radius=R * 0.955, minor_radius=0.042, major_segments=128,
                                 minor_segments=24, location=(0, 0, -TOP))
r2 = bpy.context.active_object; r2.scale.z = 0.8; finish(r2, bevel=0)

# group + tilt
coin = bpy.data.objects.new("Coin", None)
scene.collection.objects.link(coin)
for o in list(scene.objects):
    if o is not coin and o.parent is None:
        o.parent = coin
coin.rotation_euler = (math.radians(TILT_X), math.radians(TILT_Y), math.radians(8))

# ---------------- camera, lights, render ----------------
cam_data = bpy.data.cameras.new("Cam"); cam_data.type = "ORTHO"; cam_data.ortho_scale = 2.4
cam = bpy.data.objects.new("Cam", cam_data); scene.collection.objects.link(cam)
cam.location = (0, 0, 6); cam.rotation_euler = (0, 0, 0)
scene.camera = cam

def area(name, loc, size, energy, color=(1, 1, 1)):
    ld = bpy.data.lights.new(name, "AREA"); ld.energy = energy; ld.size = size; ld.color = color
    o = bpy.data.objects.new(name, ld); scene.collection.objects.link(o)
    o.location = loc
    o.rotation_euler = (Vector((0, 0, 0)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
area("Key",  (-2.6, 2.4, 3.8), 3.0, 900, (1.0, 0.96, 0.88))
area("Fill", (3.0, -1.5, 3.0), 4.0, 300, (0.85, 0.9, 1.0))
area("Rim",  (2.2, 3.2, 1.2), 2.0, 450, (1.0, 0.85, 0.6))

# world: soft warm studio gradient so the metal has something to reflect
world = bpy.data.worlds.new("W"); scene.world = world; world.use_nodes = True
wn = world.node_tree.nodes; wl = world.node_tree.links
wn.clear()
wout = wn.new("ShaderNodeOutputWorld"); bgn = wn.new("ShaderNodeBackground")
tc = wn.new("ShaderNodeTexCoord"); gr = wn.new("ShaderNodeTexGradient"); gr.gradient_type = "SPHERICAL"
mp = wn.new("ShaderNodeMapping"); mp.inputs["Rotation"].default_value = (math.radians(50), 0, math.radians(30))
cr = wn.new("ShaderNodeValToRGB")
cr.color_ramp.elements[0].position = 0.30; cr.color_ramp.elements[0].color = (0.015, 0.01, 0.008, 1)
cr.color_ramp.elements[1].position = 0.65; cr.color_ramp.elements[1].color = (1.0, 0.95, 0.85, 1)
wl.new(tc.outputs["Object"], mp.inputs["Vector"]); wl.new(mp.outputs["Vector"], gr.inputs["Vector"])
wl.new(gr.outputs["Fac"], cr.inputs["Fac"]); wl.new(cr.outputs["Color"], bgn.inputs["Color"])
bgn.inputs["Strength"].default_value = 2.2
wl.new(bgn.outputs["Background"], wout.inputs["Surface"])

scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = SAMPLES
scene.cycles.use_denoising = True
scene.cycles.max_bounces = 8
scene.render.film_transparent = True
scene.render.resolution_x = scene.render.resolution_y = SIZE
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"
scene.render.image_settings.color_depth = "16" if False else "8"
scene.view_settings.view_transform = "Filmic" if "Filmic" in [v.identifier for v in scene.view_settings.bl_rna.properties["view_transform"].enum_items] else "AgX"
scene.view_settings.look = "None"
scene.render.filepath = OUT
bpy.ops.render.render(write_still=True)
print("[coin] wrote", OUT)
