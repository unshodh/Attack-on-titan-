"""
AOT three-regiment R15 uniform visual blockout.
Run in Blender's Scripting workspace. Creates three side-by-side presentation
figures: Survey Corps, Garrison, and Military Police.

IMPORTANT:
- This is a visual blockout using approximate box geometry.
- The mannequins are proportion guides, NOT Roblox R15 rigs.
- No Humanoid, Motor6D joints, skin weights, or validated avatar fitting is created.
- Fit final garments against an exported/verified standard Roblox R15 avatar.
"""

import bpy
from mathutils import Vector

# Clear scene
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
for col in list(bpy.data.collections):
    if col.name != "Collection":
        bpy.data.collections.remove(col)

scene = bpy.context.scene
root = bpy.data.collections.get("Collection")
root.name = "AOT_Three_Regiment_R15_Uniform_Blockouts"

def make_collection(name):
    c = bpy.data.collections.new(name)
    scene.collection.children.link(c)
    return c

def mat(name, color, metallic=0.0, roughness=0.78):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    return m

skin = mat("Reference mannequin | neutral", (0.48, 0.34, 0.25))
shirt = mat("Shirt | warm ivory", (0.78, 0.75, 0.66))
trousers = mat("Trousers | off white", (0.78, 0.77, 0.71))
leather = mat("Harness | dark brown leather", (0.105, 0.045, 0.022))
bootmat = mat("Boots | dark leather", (0.075, 0.035, 0.02))
metal = mat("Buckles | aged steel", (0.42, 0.44, 0.46), 0.72, 0.3)
wing = mat("Survey insignia | blue white", (0.55, 0.68, 0.82))
rose = mat("Garrison insignia | muted red", (0.55, 0.12, 0.10))
green = mat("Police insignia | forest green", (0.08, 0.28, 0.17))

def move(obj, collection):
    for old in list(obj.users_collection):
        old.objects.unlink(obj)
    collection.objects.link(obj)

def cube(name, loc, dims, material, collection, bevel=0.045):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o = bpy.context.object
    o.name = name
    o.dimensions = dims
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel:
        b = o.modifiers.new("Soft garment edges", "BEVEL")
        b.width = bevel
        b.segments = 2
        o.modifiers.new("Weighted normals", "WEIGHTED_NORMAL")
    o.data.materials.append(material)
    move(o, collection)
    return o

def figure(label, x, jacket_mat, insignia_mat):
    col = make_collection(label + " | R15 visual blockout")
    def p(name, xyz, size, material, bevel=0.045):
        return cube(label + "_" + name, (x + xyz[0], xyz[1], xyz[2]), size, material, col, bevel)

    # Approximate R15-shaped mannequin guide. Not an actual Roblox rig.
    p("Reference_LowerTorso", (0, 0, 3.35), (1.42, 0.78, 0.82), skin)
    p("Reference_UpperTorso", (0, 0, 4.22), (1.62, 0.82, 0.96), skin)
    p("Reference_Head", (0, 0, 5.18), (0.72, 0.72, 0.78), skin)
    for side, sx in (("L", -0.98), ("R", 0.98)):
        p("Reference_" + side + "_UpperArm", (sx, 0, 4.18), (0.5, 0.56, 0.88), skin)
        p("Reference_" + side + "_LowerArm", (sx, 0, 3.36), (0.44, 0.5, 0.82), skin)
        p("Reference_" + side + "_Hand", (sx, -0.01, 2.86), (0.38, 0.34, 0.34), skin)
        lx = sx * 0.46
        p("Reference_" + side + "_UpperLeg", (lx, 0, 2.24), (0.58, 0.66, 1.16), skin)
        p("Reference_" + side + "_LowerLeg", (lx, 0, 1.13), (0.5, 0.58, 0.98), skin)

        # Trousers and boots remain separate from torso garments.
        p(side + "_Trouser_Upper", (lx, -0.005, 2.2), (0.64, 0.72, 1.2), trousers)
        p(side + "_Trouser_Lower", (lx, -0.005, 1.12), (0.56, 0.64, 0.98), trousers)
        p(side + "_Boot", (lx, -0.13, 0.43), (0.62, 0.94, 0.46), bootmat, 0.07)
        # Separate knee/leg harness bands.
        p(side + "_Thigh_Harness", (lx, -0.39, 2.42), (0.68, 0.09, 0.12), leather, 0.02)
        p(side + "_Knee_Harness", (lx, -0.34, 1.65), (0.58, 0.09, 0.12), leather, 0.02)

    # Shirt and cropped regiment jacket shell.
    p("Shirt_Front", (0, -0.425, 4.18), (0.68, 0.08, 0.9), shirt, 0.025)
    p("Jacket_Back", (0, 0.035, 4.2), (1.78, 0.92, 1.08), jacket_mat, 0.09)
    p("Jacket_Left_Front", (-0.39, -0.445, 4.2), (0.86, 0.12, 1.08), jacket_mat, 0.045)
    p("Jacket_Right_Front", (0.39, -0.445, 4.2), (0.86, 0.12, 1.08), jacket_mat, 0.045)
    for side, sx in (("L", -0.98), ("R", 0.98)):
        p("Jacket_" + side + "_Sleeve", (sx, 0, 4.18), (0.62, 0.66, 0.96), jacket_mat, 0.08)
        p("Jacket_" + side + "_Cuff", (sx, -0.005, 3.73), (0.64, 0.68, 0.12), leather, 0.025)

    # Waist belt, shoulder straps, chest connectors and buckle.
    p("Waist_Belt", (0, -0.015, 3.62), (1.72, 0.9, 0.16), leather, 0.025)
    p("Belt_Buckle", (0, -0.485, 3.62), (0.24, 0.045, 0.18), metal, 0.018)
    for side, sx, angle in (("L", -0.43, -0.22), ("R", 0.43, 0.22)):
        strap = p("Chest_Harness_" + side, (sx, -0.505, 4.17), (0.11, 0.075, 1.22), leather, 0.018)
        strap.rotation_euler[1] = angle
        p("Harness_Connector_" + side, (sx, -0.55, 3.82), (0.18, 0.06, 0.16), metal, 0.015)

    # Regiment patch plates: visual placeholders, not official decal assets.
    p("Chest_Insignia_Plate", (0.56, -0.525, 4.42), (0.27, 0.045, 0.3), insignia_mat, 0.025)
    p("Sleeve_Insignia_Plate", (-1.31, -0.355, 4.34), (0.22, 0.045, 0.26), insignia_mat, 0.02)
    p("Collar_Left", (-0.22, -0.49, 4.67), (0.22, 0.12, 0.18), shirt, 0.02)
    p("Collar_Right", (0.22, -0.49, 4.67), (0.22, 0.12, 0.18), shirt, 0.02)

    # Simple front pockets.
    for side, sx in (("L", -0.57), ("R", 0.57)):
        p("Chest_Pocket_" + side, (sx, -0.525, 4.18), (0.27, 0.045, 0.25), jacket_mat, 0.02)
        p("Chest_Pocket_Flap_" + side, (sx, -0.555, 4.3), (0.29, 0.035, 0.07), leather, 0.012)

    # Nameplate positioned above the figure as a simple scene label.
    bpy.ops.object.text_add(location=(x - 1.0, 0.1, 6.0))
    txt = bpy.context.object
    txt.name = label + "_Display_Label"
    txt.data.body = label.replace("_", " ")
    txt.data.size = 0.3
    txt.data.extrude = 0.002
    txt.data.materials.append(metal)
    move(txt, col)
    return col

survey_jacket = mat("Survey Corps | warm brown jacket", (0.25, 0.12, 0.065))
garrison_jacket = mat("Garrison | muted olive jacket", (0.19, 0.20, 0.13))
police_jacket = mat("Military Police | pale uniform jacket", (0.68, 0.69, 0.62))

figure("Survey_Corps", -4.2, survey_jacket, wing)
figure("Garrison", 0, garrison_jacket, rose)
figure("Military_Police", 4.2, police_jacket, green)

# Neutral studio floor and camera.
floor_mat = mat("Studio floor", (0.055, 0.06, 0.07))
bpy.ops.mesh.primitive_plane_add(size=22, location=(0, 0, 0.08))
floor = bpy.context.object
floor.name = "Presentation_Floor"
floor.data.materials.append(floor_mat)
move(floor, root)

bpy.ops.object.camera_add(location=(10, -19, 8))
cam = bpy.context.object
cam.name = "Three_Regiment_Presentation_Camera"
cam.rotation_euler = (Vector((0, 0, 3.0)) - cam.location).to_track_quat("-Z", "Y").to_euler()
cam.data.lens = 52
scene.camera = cam
bpy.ops.object.light_add(type="AREA", location=(0, -8, 10))
light = bpy.context.object
light.name = "Large_Softbox"
light.data.energy = 1800
light.data.shape = "DISK"
light.data.size = 9
light.rotation_euler = (Vector((0, 0, 3)) - light.location).to_track_quat("-Z", "Y").to_euler()

scene.render.engine = "BLENDER_EEVEE_NEXT"
scene.render.resolution_x = 1800
scene.render.resolution_y = 1000
scene.render.resolution_percentage = 100
scene.world.color = (0.12, 0.12, 0.12)

bpy.ops.object.select_all(action="DESELECT")
print("Created Survey Corps, Garrison, and Military Police visual uniform blockouts. Validate final fit on a real standard R15 avatar.")
