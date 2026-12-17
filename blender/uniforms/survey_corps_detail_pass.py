"""
AOT Survey Corps uniform — detail pass for the Blender blockout.

Run the base script first:
  blender/uniforms/survey_corps_r15_blockout.py
Then run this script in Blender's Scripting workspace.

Adds a second, separate collection of visual detail guides: collar, cuffs,
front buttons, pocket flaps, hem trim, belt buckle and harness hardware.
These are modeling guides, NOT final skinned clothing or a Roblox rig.
Validate all dimensions against a real standard R15 avatar before export.
"""

import bpy

DETAIL_COLLECTION = "Survey_Corps_Detail_Guides"

# Require the base blockout so this script cannot silently create a detached scene.
if bpy.data.collections.get("Survey_Corps_Uniform_Blockout") is None:
    raise RuntimeError(
        "Run survey_corps_r15_blockout.py first; the uniform blockout collection is missing."
    )

# Make the pass safe to rerun: replace only its own generated collection.
old = bpy.data.collections.get(DETAIL_COLLECTION)
if old is not None:
    for obj in list(old.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    bpy.data.collections.remove(old)

details = bpy.data.collections.new(DETAIL_COLLECTION)
bpy.context.scene.collection.children.link(details)


def make_material(name, color, roughness=0.72, metallic=0.0):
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


brown = make_material("SC_Detail_Dark_Brown", (0.16, 0.075, 0.035))
leather = make_material("SC_Detail_Leather", (0.09, 0.038, 0.018))
brass = make_material("SC_Detail_Aged_Metal", (0.42, 0.31, 0.13), 0.38, 0.72)
cloth = make_material("SC_Detail_Light_Cloth", (0.88, 0.86, 0.79))


def add_box(name, location, dimensions, material, bevel=0.025, rotation=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = dimensions
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if rotation is not None:
        obj.rotation_euler = rotation
    if bevel:
        mod = obj.modifiers.new("Detail_Soft_Edges", "BEVEL")
        mod.width = bevel
        mod.segments = 3
        obj.modifiers.new("Detail_Weighted_Normals", "WEIGHTED_NORMAL")
    obj.data.materials.append(material)
    for collection in list(obj.users_collection):
        collection.objects.unlink(obj)
    details.objects.link(obj)
    return obj


# Raised collar and shirt collar guides, kept as separate pieces for later fitting.
add_box("SC_Jacket_Collar_Back_Guide", (0, 0.015, 4.79), (1.18, 0.28, 0.16), brown)
add_box("SC_Jacket_Collar_Left_Front_Guide", (-0.29, -0.535, 4.72),
        (0.34, 0.10, 0.22), brown, rotation=(0, -0.22, 0))
add_box("SC_Jacket_Collar_Right_Front_Guide", (0.29, -0.535, 4.72),
        (0.34, 0.10, 0.22), brown, rotation=(0, 0.22, 0))
add_box("SC_Shirt_Collar_Guide", (0, -0.555, 4.69), (0.42, 0.055, 0.12), cloth)

# Jacket front details: buttons and pocket flaps.
for index, z in enumerate((4.57, 4.34, 4.11, 3.88), start=1):
    for side, x in (("L", -0.43), ("R", 0.43)):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=8,
                                             radius=0.045, location=(x, -0.565, z))
        button = bpy.context.object
        button.name = f"SC_Jacket_Button_{side}_{index:02d}_Guide"
        button.scale = (1.0, 0.35, 1.0)
        button.data.materials.append(brass)
        for collection in list(button.users_collection):
            collection.objects.unlink(button)
        details.objects.link(button)

for side, x in (("Left", -0.55), ("Right", 0.55)):
    add_box(f"SC_Jacket_{side}_Pocket_Flap_Guide", (x, -0.57, 4.02),
            (0.42, 0.075, 0.16), brown, bevel=0.035)

# Sleeve cuffs and jacket hem trim.
for side, x in (("Left", -1.05), ("Right", 1.05)):
    add_box(f"SC_Jacket_{side}_Cuff_Guide", (x, 0, 3.78),
            (0.69, 0.70, 0.13), brown, bevel=0.035)

add_box("SC_Jacket_Hem_Trim_Guide", (0, -0.505, 3.62),
        (1.86, 0.045, 0.075), brown, bevel=0.018)

# Belt buckle: a raised frame and central tongue guide.
add_box("SC_Belt_Buckle_Frame_Guide", (0, -0.535, 3.62),
        (0.34, 0.10, 0.25), brass, bevel=0.025)
add_box("SC_Belt_Buckle_Center_Guide", (0, -0.595, 3.62),
        (0.13, 0.035, 0.15), leather, bevel=0.012)

# Small harness connector guides. Keep these separate from the strap guides.
for side, x in (("Left", -0.48), ("Right", 0.48)):
    add_box(f"SC_Harness_{side}_Upper_Connector_Guide", (x, -0.585, 4.48),
            (0.20, 0.07, 0.16), brass, bevel=0.02)
    add_box(f"SC_Harness_{side}_Lower_Connector_Guide", (x, -0.585, 3.94),
            (0.20, 0.07, 0.16), brass, bevel=0.02)

# Select only this pass for convenient inspection.
bpy.ops.object.select_all(action="DESELECT")
for obj in details.objects:
    obj.select_set(True)
if details.objects:
    bpy.context.view_layer.objects.active = details.objects[0]

print("Survey Corps detail guides added. Inspect intersections and fit against a real R15 avatar.")
