"""
Ancient medieval gold coin  ->  transparent PNG

Run with Blender's Python:   blender -b -P make_gold_coin.py -- out.png [size]
or with the bpy module:      python make_gold_coin.py out.png [size]

Hammered gold disc, raised rim, beaded border, and a royal crown with pearls
and jewels in the centre. Edit the settings below to taste.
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

_before = set(scene.objects)
# royal crown: five points with pearl tips, a jeweled band and a pearl row below
OY = -0.06    # moves the whole crown up/down in the field
def pt(x, y): return (x, y + OY)
crown = [pt(-0.45, -0.25), pt(0.45, -0.25), pt(0.45, 0.22), pt(0.3375, 0.0), pt(0.225, 0.30),
         pt(0.1125, 0.0), pt(0.0, 0.40), pt(-0.1125, 0.0), pt(-0.225, 0.30),
         pt(-0.3375, 0.0), pt(-0.45, 0.22)]
from_poly("Crown", crown, 0.05, TOP - 0.005, bevel=0.009)
# thicker band across the bottom
band = [pt(-0.47, -0.27), pt(0.47, -0.27), pt(0.47, -0.05), pt(-0.47, -0.05)]
from_poly("CrownBand", band, 0.035, TOP + 0.04, bevel=0.007)
# engraved line along the band
line = [pt(-0.40, -0.165), pt(0.40, -0.165), pt(0.40, -0.150), pt(-0.40, -0.150)]
from_poly("BandLine", line, 0.012, TOP + 0.076, bevel=0.002)
# pearls on the points, jewels on the band
for (x, y) in ((-0.45, 0.22), (-0.225, 0.30), (0.0, 0.40), (0.225, 0.30), (0.45, 0.22)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=14, radius=0.058,
                                         location=(x, y + OY + 0.045, TOP + 0.05))
    q = bpy.context.active_object; q.scale.z = 0.8; finish(q, bevel=0)
for x in (-0.30, -0.15, 0.0, 0.15, 0.30):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=0.04,
                                         location=(x, -0.215 + OY + 0.03, TOP + 0.085))
    j = bpy.context.active_object; j.scale.z = 0.7; finish(j, bevel=0)
# pearl row under the crown
for x in (-0.24, -0.12, 0.0, 0.12, 0.24):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=18, ring_count=10, radius=0.034,
                                         location=(x, -0.43, TOP))
    r_ = bpy.context.active_object; r_.scale.z = 0.7; finish(r_, bevel=0)

# make the crown a bit bigger (sideways/up-down only, keep its relief height)
CROWN_SCALE = 1.2
for o in set(scene.objects) - _before:
    o.location.x *= CROWN_SCALE; o.location.y *= CROWN_SCALE
    o.scale.x *= CROWN_SCALE; o.scale.y *= CROWN_SCALE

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
