""" 
AOT ODM anime-detail geometry generator.
Run in Blender's Scripting workspace. Creates a separate, editable gear study
with named collections and multi-part mechanical forms. This is still a
reference-fit prototype: position/scale must be checked against the approved
anime sheets and a genuine Roblox R15 avatar before export.
"""
import bpy
from mathutils import Vector
from math import radians

# Start a dedicated clean scene so this pass cannot overwrite other assets.
scene = bpy.context.scene
for obj in list(bpy.data.objects):
    bpy.data.objects.remove(obj, do_unlink=True)
for col in list(bpy.data.collections):
    if col.name != scene.collection.name:
        bpy.data.collections.remove(col)

def collection(name):
    c = bpy.data.collections.new(name)
    scene.collection.children.link(c)
    return c

COL = {
    "harness": collection("ODM_Harness"),
    "left": collection("ODM_Left_Housing"),
    "right": collection("ODM_Right_Housing"),
    "gas": collection("ODM_Gas_Canisters"),
    "blades": collection("ODM_Blade_Cassettes"),
    "handles": collection("ODM_Handles"),
    "cables": collection("ODM_Cable_Guides"),
    "detail": collection("ODM_Fasteners"),
    "fit": collection("ODM_R15_Fit_References_NOT_A_RIG"),
    "stage": collection("ODM_Studio_Presentation"),
}

def mat(name, color, metallic=0.0, rough=0.5):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    m.use_nodes = True
    bs = m.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value = (*color, 1)
    bs.inputs["Metallic"].default_value = metallic
    bs.inputs["Roughness"].default_value = rough
    return m

LEATHER = mat("ODM | dark chestnut leather", (0.105, 0.045, 0.023), 0.05, 0.72)
EDGE = mat("ODM | leather edge", (0.035, 0.018, 0.012), 0.0, 0.78)
STEEL = mat("ODM | blued gunmetal", (0.105, 0.125, 0.15), 0.82, 0.3)
PANEL = mat("ODM | dark machined panels", (0.055, 0.067, 0.078), 0.72, 0.34)
SILVER = mat("ODM | brushed steel fittings", (0.42, 0.46, 0.49), 0.86, 0.27)
BRASS = mat("ODM | aged brass details", (0.42, 0.27, 0.105), 0.76, 0.32)
BLADE = mat("ODM | blade steel", (0.62, 0.68, 0.72), 0.9, 0.2)
RUBBER = mat("ODM | grip rubber", (0.025, 0.029, 0.032), 0.05, 0.86)
GUIDE = mat("Fit guide | neutral grey", (0.28, 0.31, 0.34), 0.0, 0.8)
FLOOR = mat("Studio | charcoal", (0.025, 0.03, 0.038), 0.0, 0.9)

def put(obj, col, material=None):
    for old in list(obj.users_collection):
        old.objects.unlink(obj)
    col.objects.link(obj)
    if material:
        obj.data.materials.append(material)
    return obj

def bevel(obj, width=0.025, segments=3):
    mod = obj.modifiers.new("Small_radius_edge_breaks", "BEVEL")
    mod.width, mod.segments = width, segments
    obj.modifiers.new("Weighted_corner_normals", "WEIGHTED_NORMAL")
    return obj

def cube(name, loc, dims, material, col, radius=0.025, rot=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o = bpy.context.object
    o.name = name
    o.dimensions = dims
    if rot:
        o.rotation_euler = rot
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    bevel(o, radius)
    return put(o, col, material)

def cyl(name, loc, radius, depth, material, col, axis="Z", vertices=48):
    rot = (0, 0, 0) if axis == "Z" else ((radians(90), 0, 0) if axis == "Y" else (0, radians(90), 0))
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=loc, rotation=rot)
    o = bpy.context.object
    o.name = name
    bevel(o, 0.012, 2)
    return put(o, col, material)

def torus(name, loc, major, minor, material, col, axis="Z"):
    rot = (0, 0, 0) if axis == "Z" else ((radians(90), 0, 0) if axis == "Y" else (0, radians(90), 0))
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, major_segments=48, minor_segments=12, location=loc, rotation=rot)
    o = bpy.context.object
    o.name = name
    return put(o, col, material)

def beam(name, a, b, width, depth, material, col, radius=0.012):
    a, b = Vector(a), Vector(b)
    mid, delta = (a+b)/2, b-a
    o = cube(name, mid, (width, depth, delta.length), material, col, radius)
    o.rotation_euler = delta.to_track_quat("Z", "Y").to_euler()
    return o

def pipe(name, points, radius, material, col):
    curve = bpy.data.curves.new(name + "_Path", "CURVE")
    curve.dimensions = "3D"
    curve.resolution_u = 16
    curve.bevel_depth = radius
    curve.bevel_resolution = 4
    spline = curve.splines.new("POLY")
    spline.points.add(len(points)-1)
    for p, co in zip(spline.points, points):
        p.co = (*co, 1)
    obj = bpy.data.objects.new(name, curve)
    col.objects.link(obj)
    curve.materials.append(material)
    return obj

def strap(name, a, b, width=0.075, depth=0.035):
    return beam(name, a, b, width, depth, LEATHER, COL["harness"], 0.01)

def rivet(name, loc, r=0.025):
    return cyl(name, loc, r, 0.018, BRASS, COL["detail"], "Y", 24)

# Neutral proportions only: replace/align this guide with a real R15 avatar.
cube("Fit_LowerTorso", (0, 0, 3.35), (1.35, .72, .78), GUIDE, COL["fit"], .06)
cube("Fit_UpperTorso", (0, 0, 4.2), (1.58, .78, .94), GUIDE, COL["fit"], .06)
for side, x in (("L", -.34), ("R", .34)):
    cube("Fit_UpperLeg_"+side, (x, 0, 2.28), (.54, .62, 1.12), GUIDE, COL["fit"], .05)
    cube("Fit_LowerLeg_"+side, (x, 0, 1.15), (.46, .54, .94), GUIDE, COL["fit"], .05)

# Waist belt, buckle, rear load-bearing plate and belt loops.
cube("Harness_Waist_Belt", (0, -.015, 3.62), (1.82, .92, .17), LEATHER, COL["harness"], .055)
cube("Harness_Buckle_Frame", (0, -.49, 3.62), (.29, .055, .23), BRASS, COL["harness"], .025)
cube("Harness_Buckle_Inset", (0, -.525, 3.62), (.19, .018, .13), STEEL, COL["harness"], .012)
cube("Harness_Rear_Cross_Plate", (0, .47, 3.62), (.72, .12, .38), STEEL, COL["harness"], .035)
for x in (-.67, -.38, .38, .67):
    cube("Harness_Belt_Loop", (x, -.49, 3.62), (.075, .045, .22), BRASS, COL["detail"], .012)

# Anime-style shoulder/chest straps and rear crossed braces.
for s, x in (("L", -.57), ("R", .57)):
    strap("Harness_Shoulder_"+s, (x, -.43, 4.62), (x*.72, -.43, 3.68), .085)
    strap("Harness_Thigh_Drop_"+s, (x*.92, -.42, 3.55), (x*1.05, -.34, 2.88), .075)
strap("Harness_Back_Diagonal_L", (-.55, .40, 4.55), (.45, .42, 3.68), .075)
strap("Harness_Back_Diagonal_R", (.55, .40, 4.55), (-.45, .42, 3.68), .075)

# Twin sculpted hip mechanisms: layered wedge-like casing, inset face plates,
# service covers, bolt rows and separate lower launcher outlet.
for side, x, col in (("Left", -.78, COL["left"]), ("Right", .78, COL["right"])):
    cube("ODM_"+side+"_Main_Casing", (x, -.13, 3.48), (.49, .53, .59), STEEL, col, .09, (0, radians(-7 if x<0 else 7), 0))
    cube("ODM_"+side+"_Outer_Armor_Cheek", (x*1.13, -.19, 3.49), (.12, .48, .48), PANEL, col, .045)
    cube("ODM_"+side+"_Inset_Front_Panel", (x, -.414, 3.49), (.31, .035, .34), PANEL, col, .035)
    cube("ODM_"+side+"_Service_Cover", (x, -.44, 3.62), (.22, .025, .09), STEEL, col, .012)
    for z in (3.34, 3.62):
        for dx in (-.115, .115):
            rivet("ODM_"+side+"_Panel_Rivet", (x+dx, -.466, z), .018)
    cyl("ODM_"+side+"_Launcher_Muzzle", (x, -.49, 3.22), .105, .12, SILVER, col, "Y")
    torus("ODM_"+side+"_Muzzle_Rim", (x, -.56, 3.22), .078, .012, BRASS, col, "Y")
    # Visible cable outlet guide and reel drum.
    cyl("ODM_"+side+"_Cable_Reel", (x, .20, 3.46), .16, .19, STEEL, col, "Y")
    torus("ODM_"+side+"_Reel_Rim", (x, .30, 3.46), .13, .018, SILVER, col, "Y")

# Paired cylindrical gas bottles with collars, caps, valve stems and pipework.
for side, x in (("Left", -.58), ("Right", .58)):
    col = COL["gas"]
    cyl("Gas_"+side+"_Bottle", (x, .36, 3.56), .145, .78, SILVER, col)
    for z in (3.19, 3.28, 3.88, 3.96):
        torus("Gas_"+side+"_Collar", (x, .36, z), .145, .022, STEEL, col)
    cyl("Gas_"+side+"_Top_Cap", (x, .36, 4.00), .105, .09, BRASS, col)
    cyl("Gas_"+side+"_Valve_Stem", (x, .36, 4.08), .035, .10, STEEL, col)
    cyl("Gas_"+side+"_Base_Cap", (x, .36, 3.12), .12, .07, STEEL, col)
    pipe("Gas_"+side+"_Feed_Pipe", [(x, .27, 3.98), (x, .12, 4.04), (x, -.02, 3.91), (x, -.02, 3.70)], .025, BRASS, col)

# Outer-thigh blade cassette rails, locking latches and separate replaceable blades.
for side, x in (("Left", -.48), ("Right", .48)):
    col = COL["blades"]
    xx = x*1.75
    cube("Blade_"+side+"_Cassette_Shell", (xx, -.02, 2.78), (.28, .40, .83), STEEL, col, .055, (0, radians(-5 if x<0 else 5), 0))
    cube("Blade_"+side+"_Front_Rail", (xx, -.235, 2.78), (.075, .025, .65), SILVER, col, .012)
    cube("Blade_"+side+"_Locking_Latch", (xx, -.26, 2.93), (.16, .035, .12), BRASS, col, .012)
    for dz in (-.28, .28):
        rivet("Blade_"+side+"_Cassette_Fastener", (xx, -.263, 2.78+dz), .018)
    cube("Blade_"+side+"_Exposed_Blade", (xx, -.32, 2.04), (.12, .035, .62), BLADE, col, .012, (0, radians(-4 if x<0 else 4), 0))
    cube("Blade_"+side+"_Tang", (xx, -.32, 2.38), (.16, .045, .13), STEEL, col, .012)

# Separate sword/trigger grips with guard, trigger loop and pommel.
for side, x in (("Left", -.92), ("Right", .92)):
    col = COL["handles"]
    cyl("Handle_"+side+"_Grip", (x, -.48, 3.00), .055, .42, RUBBER, col, "Z")
    cyl("Handle_"+side+"_Pommel", (x, -.48, 2.77), .075, .07, BRASS, col, "Z")
    cube("Handle_"+side+"_Guard", (x, -.48, 3.23), (.29, .075, .055), BRASS, col, .018)
    beam("Handle_"+side+"_Trigger", (x, -.54, 3.19), (x, -.54, 3.04), .035, .035, SILVER, col)
    torus("Handle_"+side+"_Trigger_Loop", (x, -.54, 3.10), .075, .012, SILVER, col, "Y")

# Short visible cable runs only as routing guides; not functional grapples.
for side, x in (("Left", -.78), ("Right", .78)):
    pipe("CableGuide_"+side+"_Visible_Run",
         [(x, .20, 3.46), (x*1.08, .12, 3.22), (x*1.18, -.02, 3.05)],
         .018, SILVER, COL["cables"])
    torus("CableGuide_"+side+"_Fairlead", (x*1.18, -.02, 3.05), .07, .014, BRASS, COL["cables"], "Y")

# Studio floor and camera. Use Blender render to capture the real generated scene.
bpy.ops.mesh.primitive_plane_add(size=12, location=(0, 0, .55))
put(bpy.context.object, COL["stage"], FLOOR).name = "Presentation_Ground"
bpy.ops.object.camera_add(location=(6.8, -10.5, 5.4))
cam = bpy.context.object
cam.name = "ODM_ThreeQuarter_Review_Camera"
cam.rotation_euler = (Vector((0, 0, 3.0))-cam.location).to_track_quat("-Z", "Y").to_euler()
cam.data.lens = 58
scene.camera = cam
bpy.ops.object.light_add(type="AREA", location=(0, -5, 7))
key = bpy.context.object
key.name = "ODM_Key_Area_Light"
key.data.energy = 1800
key.data.shape = "DISK"
key.data.size = 5
key.rotation_euler = (Vector((0, 0, 3))-key.location).to_track_quat("-Z", "Y").to_euler()
scene.render.engine = "BLENDER_EEVEE_NEXT"
scene.render.resolution_x = 1400
scene.render.resolution_y = 1400
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.world.color = (.08, .08, .08)
print("ODM detailed geometry prototype created. Align to anime reference sheets and a genuine R15 avatar; this is not yet approved/export-ready.")
