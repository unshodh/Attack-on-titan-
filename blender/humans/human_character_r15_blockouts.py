"""
Human character base-model blockout for the AOT-inspired Roblox project.

Creates three static human mannequin variants using separate mesh primitives
named after standard R15 body parts. These are proportion/wardrobe guides,
NOT a valid Roblox R15 rig: no Humanoid, Motor6Ds, skin weights, or animation.

Use alongside an imported standard R15 reference avatar for actual fitting.
"""

import bpy
from mathutils import Vector

COLLECTION_NAME = "Human_Character_R15_Blockout_Guides"

def get_collection(name):
    c = bpy.data.collections.get(name)
    if c is None:
        c = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(c)
    return c

col = get_collection(COLLECTION_NAME)

def mat(name, color, rough=.82, metallic=0):
    m = bpy.data.materials.get(name)
    if m is None:
        m = bpy.data.materials.new(name)
        m.diffuse_color = (*color, 1)
        m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metallic
    return m

skin = mat("Human | neutral skin", (.55, .34, .25))
hair = mat("Human | dark hair", (.035, .025, .02), .92)
shirt = mat("Human | off-white shirt", (.72, .69, .59))
jacket = mat("Human | brown jacket", (.19, .105, .055))
pants = mat("Human | light trousers", (.72, .69, .59))
boots = mat("Human | brown boots", (.09, .045, .025))
metal = mat("Human | muted hardware", (.35, .32, .27), .42, .55)

def move_to_collection(obj):
    for old in list(obj.users_collection):
        old.objects.unlink(obj)
    col.objects.link(obj)

def uv(name, loc, scale, material, smooth=True):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, location=loc)
    o = bpy.context.object
    o.name = name
    o.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(material)
    if smooth:
        for p in o.data.polygons:
            p.use_smooth = True
    move_to_collection(o)
    return o

def capsule(name, a, b, radius, material, radius_y=None):
    a, b = Vector(a), Vector(b)
    d = b-a
    o = uv(name, (a+b)/2, (radius, radius_y or radius, d.length/2 + radius*.45), material)
    o.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    return o

def build_human(prefix, x, outfit):
    cloth_torso, cloth_leg = outfit
    # Standard-part naming convention is used only as a guide.
    uv(prefix+"_Head", (x, 0, 5.15), (.34, .29, .43), skin)
    uv(prefix+"_Hair_Cap", (x, .005, 5.43), (.35, .30, .20), hair)
    capsule(prefix+"_UpperTorso", (x,0,4.05), (x,0,4.72), .43, cloth_torso, .25)
    capsule(prefix+"_LowerTorso", (x,0,3.62), (x,0,4.08), .36, cloth_torso, .23)
    capsule(prefix+"_LeftUpperArm", (x-.48,0,4.62), (x-.70,0,4.05), .17, cloth_torso)
    capsule(prefix+"_LeftLowerArm", (x-.70,0,4.05), (x-.76,0,3.52), .135, cloth_torso)
    uv(prefix+"_LeftHand", (x-.76,0,3.36), (.13,.10,.18), skin)
    capsule(prefix+"_RightUpperArm", (x+.48,0,4.62), (x+.70,0,4.05), .17, cloth_torso)
    capsule(prefix+"_RightLowerArm", (x+.70,0,4.05), (x+.76,0,3.52), .135, cloth_torso)
    uv(prefix+"_RightHand", (x+.76,0,3.36), (.13,.10,.18), skin)
    capsule(prefix+"_LeftUpperLeg", (x-.19,0,3.52), (x-.21,0,2.55), .22, cloth_leg)
    capsule(prefix+"_LeftLowerLeg", (x-.21,0,2.55), (x-.21,0,1.12), .16, cloth_leg)
    uv(prefix+"_LeftFoot", (x-.21,-.13,.95), (.18,.34,.15), boots)
    capsule(prefix+"_RightUpperLeg", (x+.19,0,3.52), (x+.21,0,2.55), .22, cloth_leg)
    capsule(prefix+"_RightLowerLeg", (x+.21,0,2.55), (x+.21,0,1.12), .16, cloth_leg)
    uv(prefix+"_RightFoot", (x+.21,-.13,.95), (.18,.34,.15), boots)
    # Collar guide and belt.
    uv(prefix+"_Collar_Guide", (x,0,4.77), (.23,.25,.11), shirt)
    capsule(prefix+"_Waist_Belt_Guide", (x-.34,0,3.76), (x+.34,0,3.76), .055, metal)

build_human("Survey_Corps_Human", -2.3, (jacket, pants))
build_human("Garrison_Human", 0, (jacket, pants))
build_human("Military_Police_Human", 2.3, (shirt, pants))

print("Created three static human character proportion guides.")
print("These are not valid Roblox rigs. Fit clothing to a genuine standard R15 avatar.")
