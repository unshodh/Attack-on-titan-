"""
AOT R15 uniform blockout — Blender starter generator
Run from Blender: Scripting workspace > New > paste this file > Run Script.

This creates a proportion-guide mannequin and a separate Survey Corps jacket
blockout. It is a fitting aid, NOT a Roblox rig or final production mesh.
Keep the standard Roblox R15 rig in Studio; use these forms to shape clothing
around an R15 reference avatar.
"""

import bpy
from mathutils import Vector

# Clear scene
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
for collection in list(bpy.data.collections):
    if collection.name != "Collection":
        bpy.data.collections.remove(collection)

scene = bpy.context.scene
root = bpy.data.collections.get("Collection")
root.name = "AOT_R15_Uniform_Blockout"
body_col = bpy.data.collections.new("R15_Fitting_Reference")
cloth_col = bpy.data.collections.new("Survey_Corps_Uniform_Blockout")
scene.collection.children.link(body_col)
scene.collection.children.link(cloth_col)

def material(name, color, roughness=0.8, metallic=0.0):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1.0)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    return mat

skin = material("REF_Skin_Neutral", (0.48, 0.34, 0.25))
jacket = material("SC_Jacket_Anime_Brown_Blockout", (0.24, 0.12, 0.065))
shirt = material("SC_Shirt_Off_White_Blockout", (0.78, 0.76, 0.68))
pants = material("SC_Trousers_White_Blockout", (0.82, 0.81, 0.76))
leather = material("SC_Harness_Brown_Blockout", (0.12, 0.055, 0.025))
metal = material("SC_Buckle_Metal_Blockout", (0.38, 0.40, 0.42), 0.35, 0.75)

def move_to_collection(obj, collection):
    for c in list(obj.users_collection):
        c.objects.unlink(obj)
    collection.objects.link(obj)

def bevelled_box(name, location, dimensions, mat, collection, bevel=0.08):
    bpy.ops.mesh.primitive_cube_add(size=1, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = dimensions
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel:
        mod = obj.modifiers.new("Soft_Edges_Blockout", "BEVEL")
        mod.width = bevel
        mod.segments = 3
        obj.modifiers.new("Weighted_Corner_Normals", "WEIGHTED_NORMAL")
    obj.data.materials.append(mat)
    move_to_collection(obj, collection)
    return obj

# Approximate neutral R15 fitting proportions in Blender units.
# These are visual blockout dimensions; final fit must be checked against
# the actual target avatar and its body scale settings in Roblox Studio.
bevelled_box("R15_LowerTorso_Reference", (0, 0, 3.35), (1.55, 0.85, 0.9), skin, body_col)
bevelled_box("R15_UpperTorso_Reference", (0, 0, 4.25), (1.75, 0.9, 1.0), skin, body_col)
bevelled_box("R15_Head_Reference", (0, 0, 5.15), (0.8, 0.8, 0.8), skin, body_col)
for side, x in (("Left", -1.05), ("Right", 1.05)):
    bevelled_box(f"R15_{side}_UpperArm_Reference", (x, 0, 4.25), (0.55, 0.58, 0.95), skin, body_col)
    bevelled_box(f"R15_{side}_LowerArm_Reference", (x, 0, 3.35), (0.48, 0.52, 0.9), skin, body_col)
    bevelled_box(f"R15_{side}_Hand_Reference", (x, 0, 2.82), (0.42, 0.38, 0.42), skin, body_col)
    bevelled_box(f"R15_{side}_UpperLeg_Reference", (x * 0.48, 0, 2.25), (0.68, 0.72, 1.25), skin, body_col)
    bevelled_box(f"R15_{side}_LowerLeg_Reference", (x * 0.48, 0, 1.05), (0.58, 0.62, 1.1), skin, body_col)
    bevelled_box(f"R15_{side}_Foot_Reference", (x * 0.48, -0.18, 0.38), (0.62, 1.0, 0.38), skin, body_col)

# Cropped jacket blockout: torso shell and two front panels leave a center opening.
bevelled_box("SC_Jacket_Back_Blockout", (0, 0.035, 4.2), (1.92, 1.04, 1.18), jacket, cloth_col, 0.12)
bevelled_box("SC_Jacket_Left_Front_Panel_Blockout", (-0.43, -0.49, 4.2), (0.98, 0.12, 1.18), jacket, cloth_col, 0.06)
bevelled_box("SC_Jacket_Right_Front_Panel_Blockout", (0.43, -0.49, 4.2), (0.98, 0.12, 1.18), jacket, cloth_col, 0.06)
# White shirt visible through the jacket opening.
bevelled_box("SC_Shirt_Front_Blockout", (0, -0.48, 4.2), (0.72, 0.1, 1.12), shirt, cloth_col, 0.04)
# Shoulder/upper-arm jacket sleeves; separate pieces so they can later be fitted
# to the R15 UpperArm and LowerArm parts without crossing elbow joints.
for side, x in (("Left", -1.05), ("Right", 1.05)):
    bevelled_box(f"SC_Jacket_{side}_UpperSleeve_Blockout", (x, 0, 4.25), (0.66, 0.68, 1.02), jacket, cloth_col, 0.12)

# Simple belt and harness guides; replace with shaped straps and buckles in next pass.
bevelled_box("SC_Belt_Blockout", (0, -0.01, 3.62), (1.78, 0.98, 0.16), leather, cloth_col, 0.04)
for side, x in (("Left", -0.48), ("Right", 0.48)):
    strap = bevelled_box(f"SC_Harness_{side}_Chest_Strap_Guide", (x, -0.53, 4.22), (0.12, 0.08, 1.25), leather, cloth_col, 0.025)
    strap.rotation_euler[1] = -0.22 if side == "Left" else 0.22

# Ground plane for presentation
bpy.ops.mesh.primitive_plane_add(size=12, location=(0, 0, 0.05))
ground = bpy.context.object
ground.name = "Presentation_Ground"
ground.data.materials.append(material("Ground_Neutral", (0.08, 0.085, 0.09)))
move_to_collection(ground, root)

# Camera and lighting
bpy.ops.object.camera_add(location=(8, -12, 7))
camera = bpy.context.object
camera.name = "Blockout_Camera"
camera.rotation_euler = (Vector((0, 0, 2.8)) - camera.location).to_track_quat("-Z", "Y").to_euler()
camera.data.lens = 55
scene.camera = camera
bpy.ops.object.light_add(type="AREA", location=(0, -6, 8))
key = bpy.context.object
key.name = "Blockout_Key_Light"
key.data.energy = 1100
key.data.shape = "DISK"
key.data.size = 6
key.rotation_euler = (Vector((0, 0, 3)) - key.location).to_track_quat("-Z", "Y").to_euler()

scene.render.engine = "BLENDER_EEVEE_NEXT"
scene.render.resolution_x = 1200
scene.render.resolution_y = 1200
scene.render.resolution_percentage = 100
scene.world.color = (0.12, 0.12, 0.12)

# Select the jacket group for immediate editing.
bpy.ops.object.select_all(action="DESELECT")
for obj in cloth_col.objects:
    obj.select_set(True)
bpy.context.view_layer.objects.active = cloth_col.objects.get("SC_Jacket_Back_Blockout")

print("AOT R15 Survey Corps blockout created. This is a fitting proxy, not a final rig or finished uniform.")
