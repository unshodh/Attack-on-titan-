"""
Titan family material and surface-detail pass.

Run after titan_family_r15_blockouts.py and titan_anatomy_detail_pass.py.
Creates reusable skin, muscle, hair, and tooth material presets and assigns
them to Titan mesh objects using conservative name keywords. It also creates
separate simple eye placeholder objects for later sculpt/material refinement.

This is a visual blockout pass only. It does not create a valid R15 rig,
Humanoid, Motor6Ds, skin weights, facial rig, or animation.
"""

import bpy
from mathutils import Vector

def mat(name, color, rough=.78, subsurface=.04):
    m = bpy.data.materials.get(name)
    if m is None:
        m = bpy.data.materials.new(name)
        m.diffuse_color = (*color, 1)
        m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Roughness"].default_value = rough
    if "Subsurface Weight" in bsdf.inputs:
        bsdf.inputs["Subsurface Weight"].default_value = subsurface
    return m

skin = mat("Titan | warm pale flesh", (.58, .34, .25), .82, .08)
muscle = mat("Titan | exposed muscle red", (.34, .075, .055), .72, .06)
hair = mat("Titan | dark hair", (.055, .035, .028), .9, 0)
tooth = mat("Titan | aged ivory teeth", (.78, .69, .49), .48, 0)
eye_white = mat("Titan | eye sclera", (.82, .76, .64), .34, 0)
eye_dark = mat("Titan | dark pupil", (.025, .018, .015), .26, 0)

def assign(obj, material):
    if obj.data.materials:
        obj.data.materials[0] = material
    else:
        obj.data.materials.append(material)

assigned = []
for obj in bpy.context.scene.objects:
    if obj.type != "MESH":
        continue
    n = obj.name.lower()
    chosen = None
    if any(k in n for k in ("muscle", "pectoral", "abdominal", "oblique", "tendon")):
        chosen = muscle
    elif any(k in n for k in ("hair", "brow")):
        chosen = hair
    elif any(k in n for k in ("tooth", "teeth")):
        chosen = tooth
    elif any(k in n for k in ("eye", "skin", "head", "torso", "arm", "leg", "hand", "foot", "neck", "body")):
        chosen = skin
    if chosen:
        assign(obj, chosen)
        assigned.append((obj.name, chosen.name))

# Separate eye placeholders for each Titan head object, placed from its bounds.
# These are deliberately small guide spheres; adjust to each head's actual face.
eye_col = bpy.data.collections.get("Titan_Facial_Detail_Guides")
if eye_col is None:
    eye_col = bpy.data.collections.new("Titan_Facial_Detail_Guides")
    bpy.context.scene.collection.children.link(eye_col)

def move_to_eye_collection(obj):
    for c in list(obj.users_collection):
        c.objects.unlink(obj)
    eye_col.objects.link(obj)

heads = [o for o in bpy.context.scene.objects if o.type == "MESH" and "head" in o.name.lower()]
eye_count = 0
for head in heads:
    corners = [head.matrix_world @ Vector(c) for c in head.bound_box]
    if not corners:
        continue
    center = sum(corners, Vector()) / 8
    dims = head.dimensions
    # Face-forward convention for the blockout scene: negative Y.
    for side, sign in (("L", -1), ("R", 1)):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=8,
            radius=max(.025, min(dims.x, dims.z) * .055),
            location=(center.x + sign*dims.x*.18, center.y - dims.y*.48, center.z + dims.z*.06))
        eye = bpy.context.object
        eye.name = f"{head.name}_{side}_Eye_White_Guide"
        eye.data.materials.append(eye_white)
        for p in eye.data.polygons:
            p.use_smooth = True
        move_to_eye_collection(eye)
        eye_count += 1

lines = [
    "TITAN MATERIAL / FACE DETAIL PASS",
    f"Objects receiving material presets: {len(assigned)}",
    f"Eye placeholder objects created: {eye_count}",
    "",
    "MATERIAL ASSIGNMENTS",
]
lines.extend(f"- {name}: {material}" for name, material in assigned)
lines += [
    "",
    "Eye placeholders are rough guide spheres positioned from head bounds.",
    "Inspect each Titan face and reposition or replace these objects manually.",
    "Materials are starting viewport presets, not final PBR texture maps.",
    "No rigging, skinning, R15 fit validation, or animation is performed."
]
report_name = "Titan_Material_Face_Detail_Report.txt"
txt = bpy.data.texts.get(report_name) or bpy.data.texts.new(report_name)
txt.clear()
txt.write("\n".join(lines))
print("\n".join(lines))
