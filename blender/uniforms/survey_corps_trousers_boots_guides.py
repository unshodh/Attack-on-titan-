"""
Survey Corps trousers and boots — Blender modeling-guide pass.

Prerequisite:
  Run blender/uniforms/survey_corps_r15_blockout.py first.

Then run this script in Blender's Scripting workspace. It adds separate,
simple trouser and boot guide meshes around the approximate proxy legs.
These are early blockout forms only: not finished clothing, not rigged, and
not yet validated against a real Roblox R15 avatar.
"""

import bpy

BASE_COLLECTION = "AOT_R15_Uniform_Blockout"
DETAIL_COLLECTION = "Survey_Corps_Trousers_Boots_Guides"

if bpy.data.collections.get(BASE_COLLECTION) is None:
    raise RuntimeError(
        "Run survey_corps_r15_blockout.py first; the fitting blockout is missing."
    )

old = bpy.data.collections.get(DETAIL_COLLECTION)
if old is not None:
    for obj in list(old.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    bpy.data.collections.remove(old)

guides = bpy.data.collections.new(DETAIL_COLLECTION)
bpy.context.scene.collection.children.link(guides)


def get_material(name, color, roughness=0.82, metallic=0.0):
    mat = bpy.data.materials.get(name)
    if mat is None:
        mat = bpy.data.materials.new(name)
        mat.diffuse_color = (*color, 1.0)
        mat.use_nodes = True
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
    return mat


trouser_mat = get_material("SC_Trousers_Off_White_Guide", (0.79, 0.78, 0.72))
boot_mat = get_material("SC_Boot_Leather_Guide", (0.12, 0.055, 0.027))
sole_mat = get_material("SC_Boot_Sole_Guide", (0.045, 0.035, 0.03))
stitch_mat = get_material("SC_Boot_Hardware_Guide", (0.34, 0.25, 0.13), 0.45, 0.35)


def add_beveled_box(name, location, dimensions, material, bevel=0.06):
    bpy.ops.mesh.primitive_cube_add(size=1, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = dimensions
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel:
        mod = obj.modifiers.new("Blockout_Rounded_Edges", "BEVEL")
        mod.width = bevel
        mod.segments = 4
        obj.modifiers.new("Weighted_Normals", "WEIGHTED_NORMAL")
    obj.data.materials.append(material)
    for collection in list(obj.users_collection):
        collection.objects.unlink(obj)
    guides.objects.link(obj)
    return obj


# Proxy leg centers are at +/-0.504 on X. Trouser segments are split at the
# knee so the later production meshes can be weighted to R15 upper/lower legs.
for side, x in (("Left", -0.504), ("Right", 0.504)):
    add_beveled_box(
        f"SC_{side}_Trouser_Upper_Leg_Guide",
        (x, 0, 2.27), (0.74, 0.78, 1.34), trouser_mat, 0.12
    )
    add_beveled_box(
        f"SC_{side}_Trouser_Lower_Leg_Guide",
        (x, 0, 1.08), (0.64, 0.68, 1.16), trouser_mat, 0.10
    )
    # Boot shafts sit around the lower leg; separate from the foot/toe shell.
    add_beveled_box(
        f"SC_{side}_Boot_Shaft_Guide",
        (x, -0.015, 0.64), (0.68, 0.72, 0.72), boot_mat, 0.10
    )
    add_beveled_box(
        f"SC_{side}_Boot_Foot_Guide",
        (x, -0.19, 0.30), (0.70, 1.02, 0.34), boot_mat, 0.10
    )
    add_beveled_box(
        f"SC_{side}_Boot_Sole_Guide",
        (x, -0.19, 0.125), (0.72, 1.04, 0.12), sole_mat, 0.035
    )
    # Front closure / lace strip is a visual guide, not a finished lace system.
    add_beveled_box(
        f"SC_{side}_Boot_Front_Closure_Guide",
        (x, -0.385, 0.61), (0.16, 0.045, 0.48), boot_mat, 0.018
    )
    for idx, z in enumerate((0.48, 0.59, 0.70, 0.81), start=1):
        add_beveled_box(
            f"SC_{side}_Boot_Lace_Tab_{idx:02d}_Guide",
            (x, -0.414, z), (0.24, 0.035, 0.035), stitch_mat, 0.012
        )

# Select the newly added collection for inspection.
bpy.ops.object.select_all(action="DESELECT")
for obj in guides.objects:
    obj.select_set(True)
if guides.objects:
    bpy.context.view_layer.objects.active = guides.objects[0]

print(
    "Survey Corps trousers and boot guides added. "
    "Check fit and joint clearance against a real standard R15 avatar."
)
