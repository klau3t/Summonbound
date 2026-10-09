"""
R15 Walk Cycle  -  Blender script

Builds a looping walk animation on an R15 rig that was imported into Blender
with a Roblox rig add-on (Roblox Blender plugin / "Roblox Animations
Importer-Exporter"). Those add-ons name the armature bones after the R15
body parts (LowerTorso, LeftUpperLeg, ...), which is what this script keys.

HOW TO USE
  1. Import your R15 rig into Blender with the add-on (it becomes an Armature).
  2. Select the armature.
  3. Open the Scripting tab, open this file, press Run Script.
  4. Press Space to preview. Frames 0..32 loop at 30 fps (~1.07 s per cycle).
  5. Export with the add-on ("Export Animation"), then load it into Studio
     with the matching Studio plugin and publish it.

IF IT LOOKS WRONG
  * Legs swing backwards / the walk looks reversed  -> set FLIP_SWING = True
  * The body twists the wrong way                    -> set FLIP_TWIST = True
  * The bob is too big or too small                  -> change BOB_HEIGHT
    (in Blender units; most importers use 1 unit = 1 stud)

All rotations are given around the RIG's axes (sideways X, up Z) and are
converted into each bone's own space, so the bones' roll doesn't matter.
"""

import math
import bpy
from mathutils import Matrix, Vector

# ------------------------------------------------------------------
# SETTINGS
# ------------------------------------------------------------------
ACTION_NAME = "R15_Walk"
FPS = 30
CYCLE_FRAMES = 32          # one full step-left + step-right
KEY_EVERY = 2              # key every N frames (smooth, still small)

STRIDE = 30.0              # hip swing, degrees
KNEE_BEND = 40.0           # extra knee bend while the leg swings forward
ARM_SWING = 22.0           # shoulder swing, degrees
ELBOW_BEND = 15.0          # resting elbow bend
HIP_TWIST = 5.0            # LowerTorso yaw, degrees
CHEST_TWIST = 7.0          # UpperTorso counter-yaw, degrees
LEAN = 4.0                 # forward lean of the upper body, degrees
BOB_HEIGHT = 0.12          # up/down bounce of the body

FLIP_SWING = False
FLIP_TWIST = False

# Bone names; extra names are tried in order if the first isn't found.
BONES = {
    "LowerTorso":    ["LowerTorso", "Root", "Hips"],
    "UpperTorso":    ["UpperTorso", "Waist", "Spine"],
    "Head":          ["Head", "Neck"],
    "LeftUpperArm":  ["LeftUpperArm", "LeftShoulder"],
    "LeftLowerArm":  ["LeftLowerArm", "LeftElbow"],
    "LeftHand":      ["LeftHand", "LeftWrist"],
    "RightUpperArm": ["RightUpperArm", "RightShoulder"],
    "RightLowerArm": ["RightLowerArm", "RightElbow"],
    "RightHand":     ["RightHand", "RightWrist"],
    "LeftUpperLeg":  ["LeftUpperLeg", "LeftHip"],
    "LeftLowerLeg":  ["LeftLowerLeg", "LeftKnee"],
    "LeftFoot":      ["LeftFoot", "LeftAnkle"],
    "RightUpperLeg": ["RightUpperLeg", "RightHip"],
    "RightLowerLeg": ["RightLowerLeg", "RightKnee"],
    "RightFoot":     ["RightFoot", "RightAnkle"],
}


# ------------------------------------------------------------------
# THE WALK  (same math as the Studio version, r15_walk_studio.lua)
# Returns {part: (pitch, yaw, rise)} for one moment of the cycle.
#   pitch  degrees around the sideways axis; + swings a limb FORWARD
#   yaw    degrees around the up axis
#   rise   up/down offset (LowerTorso only)
# ------------------------------------------------------------------
def walk_pose(t):
    p = 2 * math.pi * t                     # t in 0..1
    swing = math.cos(p)                     # +1: left leg forward
    lift_l = max(0.0, -math.sin(p))         # left leg moving forward (in the air)
    lift_r = max(0.0, math.sin(p))

    hip_l, hip_r = STRIDE * swing, -STRIDE * swing
    knee_l = -(5 + KNEE_BEND * lift_l)      # knees bend backwards
    knee_r = -(5 + KNEE_BEND * lift_r)

    return {
        "LowerTorso":    (0.0, HIP_TWIST * swing, BOB_HEIGHT * -math.cos(2 * p)),
        "UpperTorso":    (-LEAN, -CHEST_TWIST * swing, 0.0),
        "Head":          (LEAN * 0.6, CHEST_TWIST * 0.5 * swing, 0.0),
        "LeftUpperLeg":  (hip_l, 0.0, 0.0),
        "LeftLowerLeg":  (knee_l, 0.0, 0.0),
        "LeftFoot":      (-(hip_l + knee_l) * 0.45, 0.0, 0.0),
        "RightUpperLeg": (hip_r, 0.0, 0.0),
        "RightLowerLeg": (knee_r, 0.0, 0.0),
        "RightFoot":     (-(hip_r + knee_r) * 0.45, 0.0, 0.0),
        "LeftUpperArm":  (-ARM_SWING * swing, 0.0, 0.0),   # opposite to the left leg
        "LeftLowerArm":  (ELBOW_BEND + 8 * max(0.0, -swing), 0.0, 0.0),
        "LeftHand":      (0.0, 0.0, 0.0),
        "RightUpperArm": (ARM_SWING * swing, 0.0, 0.0),
        "RightLowerArm": (ELBOW_BEND + 8 * max(0.0, swing), 0.0, 0.0),
        "RightHand":     (0.0, 0.0, 0.0),
    }


# ------------------------------------------------------------------
# BLENDER SIDE
# ------------------------------------------------------------------
def find_armature():
    obj = bpy.context.active_object
    if obj and obj.type == "ARMATURE":
        return obj
    for o in bpy.context.scene.objects:
        if o.type == "ARMATURE":
            return o
    raise RuntimeError("No armature found. Import your R15 rig and select it first.")


def resolve_bones(arm):
    found = {}
    names = {b.name.lower(): b.name for b in arm.pose.bones}
    for part, options in BONES.items():
        for name in options:
            if name.lower() in names:
                found[part] = arm.pose.bones[names[name.lower()]]
                break
    missing = [p for p in BONES if p not in found]
    if missing:
        print("[R15 Walk] Bones not found (skipped):", ", ".join(missing))
    return found


def rig_rotation(pitch, yaw):
    s_pitch = -1 if FLIP_SWING else 1
    s_yaw = -1 if FLIP_TWIST else 1
    # Rig axes: X sideways, Z up (Blender). Pitch first, then yaw.
    return (Matrix.Rotation(math.radians(yaw * s_yaw), 3, "Z")
            @ Matrix.Rotation(math.radians(pitch * s_pitch), 3, "X"))


def build(arm):
    bones = resolve_bones(arm)
    if not bones:
        raise RuntimeError("None of the R15 bones were found on " + arm.name)

    scene = bpy.context.scene
    scene.render.fps = FPS
    scene.frame_start = 0
    scene.frame_end = CYCLE_FRAMES

    arm.animation_data_create()
    action = bpy.data.actions.get(ACTION_NAME)
    if action:
        bpy.data.actions.remove(action)
    action = bpy.data.actions.new(ACTION_NAME)
    action.use_fake_user = True
    arm.animation_data.action = action

    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.location = (0, 0, 0)
        pb.rotation_quaternion = (1, 0, 0, 0)

    for frame in range(0, CYCLE_FRAMES + 1, KEY_EVERY):
        pose = walk_pose((frame % CYCLE_FRAMES) / CYCLE_FRAMES)
        for part, pb in bones.items():
            pitch, yaw, rise = pose[part]
            rest = pb.bone.matrix_local.to_3x3()        # bone axes in rig space
            rest_inv = rest.inverted()
            local = rest_inv @ rig_rotation(pitch, yaw) @ rest
            pb.rotation_quaternion = local.to_quaternion()
            pb.keyframe_insert("rotation_quaternion", frame=frame, group=pb.name)
            if part == "LowerTorso":
                pb.location = rest_inv @ Vector((0, 0, rise))
                pb.keyframe_insert("location", frame=frame, group=pb.name)

    scene.frame_set(0)
    print("[R15 Walk] Built '%s' on %s: %d bones, frames 0-%d"
          % (ACTION_NAME, arm.name, len(bones), CYCLE_FRAMES))
    return action


if __name__ == "__main__":
    build(find_armature())
