"""
AOT-inspired ODM gear visual blockout for a standard-R15 fitting workflow.
Run in Blender. Creates separate left/right equipment objects around an
approximate R15 proportion guide.

This is a MODEL BLOCKOUT only: no Roblox rig, scripts, physics, grappling,
blade combat, or validated avatar fit is included. Do not treat the mannequin
dimensions as official Roblox measurements.
"""

import bpy
from mathutils import Vector

# Start with a clean scene for a focused equipment study.
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
for c in list(bpy.data.collections):
    if c.name != "Collection":
        bpy.data.collections.remove(c)

scene = bpy.context.scene
root = bpy.data.collections.get("Collection")
root.name = "AOT_ODM_Gear_R15_Blockout"
body_col = bpy.data.collections.new("R15_Proportion_Guide_NOT_A_RIG")
gear_col = bpy.data.collections.new("ODM_Gear_Separate_Components")
scene.collection.children.link(body_col)
scene.collection.children.link(gear_col)

def material(name, color, metallic=0.0, roughness=0.65):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    return m

skin = material("R15 guide | neutral", (0.48, 0.34, 0.25))
leather = material("ODM harness | dark leather", (0.085, 0.035, 0.018))
steel = material("ODM housing | gunmetal", (0.16, 0.18, 0.20), 0.78, 0.32)
edge = material("Blade steel | placeholder", (0.55, 0.60, 0.64), 0.85, 0.24)
brass = material("Fasteners | brass", (0.48, 0.32, 0.12), 0.72, 0.3)
gas = material("Gas canisters | brushed steel", (0.34, 0.37, 0.39), 0.7, 0.38)

def move(obj, col):
    for old in list(obj.users_collection):
        old.objects.unlink(obj)
    col.objects.link(obj)

def box(name, loc, dims, mat, bevel=0.035, col=gear_col):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o = bpy.context.object
    o.name = name
    o.dimensions = dims
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel:
        mod = o.modifiers.new("Machined_edge_bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 3
        o.modifiers.new("Weighted_normals", "WEIGHTED_NORMAL")
    o.data.materials.append(mat)
    move(o, col)
    return o

def cylinder(name, loc, radius, depth, mat, rotation=(0, 0, 0), col=gear_col):
    bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=radius, depth=depth, location=loc, rotation=rotation)
    o = bpy.context.object
    o.name = name
    o.data.materials.append(mat)
    bevel = o.modifiers.new("Cylinder_edge_soften", "BEVEL")
    bevel.width = 0.025
    bevel.segments = 2
    o.modifiers.new("Weighted_normals", "WEIGHTED_NORMAL")
    move(o, col)
    return o

def strap(name, a, b, width=0.09, depth=0.055, mat=leather):
    mid = (Vector(a) + Vector(b)) / 2
    delta = Vector(b) - Vector(a)
    o = box(name, mid, (width, depth, delta.length), mat, 0.018)
    o.rotation_euler[1] = -delta.x and 0.0
    o.rotation_euler = delta.to_track_quat("Z", "Y").to_euler()
    return o

# Approximate R15 mannequin, purely for equipment placement.
def body(name, loc, dims):
    return box(name, loc, dims, skin, 0.04, body_col)

body("Guide_LowerTorso", (0, 0, 3.35), (1.42, 0.78, 0.82))
body("Guide_UpperTorso", (0, 0, 4.22), (1.62, 0.82, 0.96))
body("Guide_Head", (0, 0, 5.18), (0.72, 0.72, 0.78))
for side, x in (("Left", -0.98), ("Right", 0.98)):
    body("Guide_" + side + "_UpperArm", (x, 0, 4.18), (0.5, 0.56, 0.88))
    body("Guide_" + side + "_LowerArm", (x, 0, 3.36), (0.44, 0.5, 0.82))
    body("Guide_" + side + "_UpperLeg", (x * 0.46, 0, 2.24), (0.58, 0.66, 1.16))
    body("Guide_" + side + "_LowerLeg", (x * 0.46, 0, 1.13), (0.5, 0.58, 0.98))

# Waist belt and rear support harness.
box("ODM_Waist_Belt", (0, -0.01, 3.62), (1.78, 0.96, 0.18), leather)
box("ODM_Front_Buckle", (0, -0.51, 3.62), (0.24, 0.055, 0.2), brass, 0.018)
box("ODM_Back_Support_Plate", (0, 0.47, 3.63), (0.62, 0.16, 0.42), steel)

# Hip-mounted gear housings and gas cylinders, kept as separate components.
for side, x in (("Left", -0.78), ("Right", 0.78)):
    box("ODM_" + side + "_Hip_Housing", (x, -0.16, 3.48), (0.48, 0.58, 0.62), steel, 0.075)
    box("ODM_" + side + "_Housing_Front_Plate", (x, -0.475, 3.48), (0.34, 0.045, 0.42), brass, 0.025)
    cylinder("ODM_" + side + "_Gas_Canister", (x, 0.13, 3.55), 0.16, 0.88, gas)
    cylinder("ODM_" + side + "_Canister_Cap", (x, 0.13, 4.02), 0.17, 0.08, brass)
    cylinder("ODM_" + side + "_Canister_Base", (x, 0.13, 3.08), 0.17, 0.08, steel)
    # Blade cassette / sheath along the outer thigh.
    box("ODM_" + side + "_Blade_Cassette", (x * 1.28, -0.04, 2.78), (0.28, 0.42, 0.86), steel, 0.045)
    box("ODM_" + side + "_Cassette_Latch", (x * 1.28, -0.275, 2.82), (0.14, 0.045, 0.18), brass, 0.015)

# Chest and shoulder harness routing; straps are independent geometry guides.
strap("ODM_Chest_Strap_Left", (-0.62, -0.49, 4.72), (-0.46, -0.49, 3.68))
strap("ODM_Chest_Strap_Right", (0.62, -0.49, 4.72), (0.46, -0.49, 3.68))
strap("ODM_Waist_To_Hip_Left", (-0.62, -0.47, 3.65), (-0.78, -0.42, 3.1))
strap("ODM_Waist_To_Hip_Right", (0.62, -0.47, 3.65), (0.78, -0.42, 3.1))

# Sword grips and trigger handles near the hands, separated for later detailing.
for side, x in (("Left", -1.0), ("Right", 1.0)):
    grip = cylinder("ODM_" + side + "_Sword_Grip", (x, -0.34, 2.95), 0.075, 0.5, leather, rotation=(1.1, 0, 0))
    box("ODM_" + side + "_Trigger_Handle", (x, -0.47, 3.1), (0.16, 0.12, 0.28), steel, 0.025)
    box("ODM_" + side + "_Guard", (x, -0.36, 3.2), (0.28, 0.08, 0.08), brass, 0.018)

# Blade placeholder objects: deliberately blunt visual guides, not functional weapons.
for side, x in (("Left", -0.78), ("Right", 0.78)):
    blade = box("ODM_" + side + "_Replaceable_Blade_Placeholder", (x * 1.28, -0.31, 2.05), (0.12, 0.055, 0.82), edge, 0.012)
    blade.rotation_euler[1] = -0.08 if side == "Left" else 0.08

# Studio presentation floor, camera and lighting.
floor_mat = material("Studio_floor", (0.055, 0.06, 0.07))
bpy.ops.mesh.primitive_plane_add(size=12, location=(0, 0, 0.08))
floor = bpy.context.object
floor.name = "Presentation_Floor"
floor.data.materials.append(floor_mat)
move(floor, root)

bpy.ops.object.camera_add(location=(7, -11, 6.2))
cam = bpy.context.object
cam.name = "ODM_Blockout_Camera"
cam.rotation_euler = (Vector((0, 0, 3.0)) - cam.location).to_track_quat("-Z", "Y").to_euler()
cam.data.lens = 55
scene.camera = cam
bpy.ops.object.light_add(type="AREA", location=(0, -5, 8))
light = bpy.context.object
light.name = "ODM_Key_Light"
light.data.energy = 1500
light.data.shape = "DISK"
light.data.size = 6
light.rotation_euler = (Vector((0, 0, 3)) - light.location).to_track_quat("-Z", "Y").to_euler()

scene.render.engine = "BLENDER_EEVEE_NEXT"
scene.render.resolution_x = 1200
scene.render.resolution_y = 1200
scene.render.resolution_percentage = 100
scene.world.color = (0.12, 0.12, 0.12)

print("ODM gear visual blockout created. Fit every component to a real standard R15 avatar before Roblox export.")
