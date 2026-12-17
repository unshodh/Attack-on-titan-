"""
AOT-inspired weapons and field-equipment Blender blockout pack.
Run in Blender > Scripting > Run Script.

Creates separate static visual study objects for:
- Replaceable ODM blade pair and grips
- Thunder spear launcher pair (non-functional display blockout)
- Signal flare pistol and flare canisters
- Utility canister / field pouch set
- Simple sword display stand

This is a modeling blockout only. No firing, explosions, projectiles, damage,
physics, scripts, animation, or Roblox-ready attachments are included.
"""

import bpy
from mathutils import Vector

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
for c in list(bpy.data.collections):
    if c.name != "Collection":
        bpy.data.collections.remove(c)

scene = bpy.context.scene
root = bpy.data.collections.get("Collection")
root.name = "AOT_Weapons_Equipment_Blockouts"
weapons = bpy.data.collections.new("Weapons_Static_Blockouts")
scene.collection.children.link(weapons)

def mat(name, color, metallic=0.0, roughness=0.55):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    return m

steel = mat("Weapon steel | brushed", (0.42, 0.47, 0.51), .82, .28)
dark = mat("Weapon housing | gunmetal", (0.12, 0.15, 0.18), .72, .34)
leather = mat("Weapon grips | dark leather", (0.10, 0.045, 0.022), .05, .72)
brass = mat("Hardware | aged brass", (0.48, 0.31, 0.11), .75, .32)
wood = mat("Signal pistol grip | walnut", (0.20, 0.10, 0.045), .08, .62)
red = mat("Signal flare marker | red", (0.48, 0.045, 0.025), .15, .4)
floor_mat = mat("Display floor", (0.055, 0.06, 0.07))

def move(obj, col=weapons):
    for c in list(obj.users_collection):
        c.objects.unlink(obj)
    col.objects.link(obj)

def cube(name, loc, dims, material, bevel=.025):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o = bpy.context.object
    o.name = name
    o.dimensions = dims
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel:
        b = o.modifiers.new("Edge_bevel", "BEVEL")
        b.width = bevel
        b.segments = 3
        o.modifiers.new("Weighted_normals", "WEIGHTED_NORMAL")
    o.data.materials.append(material)
    move(o)
    return o

def cyl(name, loc, radius, depth, material, rotation=(0, 0, 0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=radius, depth=depth,
                                        location=loc, rotation=rotation)
    o = bpy.context.object
    o.name = name
    o.data.materials.append(material)
    b = o.modifiers.new("Rounded_edges", "BEVEL")
    b.width = .018
    b.segments = 2
    o.modifiers.new("Weighted_normals", "WEIGHTED_NORMAL")
    move(o)
    return o

def blade(name, x, y, z, length=2.2):
    # Narrow, blunt-edged display silhouette. Final blade profile is a separate sculpt pass.
    body = cube(name+"_Blade_Blockout", (x, y, z), (.13, .055, length), steel, .012)
    body.rotation_euler[1] = -.035
    cube(name+"_Tang", (x, y, z-length*.53), (.18, .09, .26), dark, .018)
    cube(name+"_Guard", (x, y, z-length*.40), (.36, .10, .09), brass, .018)
    cyl(name+"_Grip", (x, y, z-length*.60), .075, .48, leather, rotation=(1.5708, 0, 0))

# Replaceable ODM-style sword set.
for i, x in enumerate((-3.3, -2.35)):
    blade("ODM_Sword_"+str(i+1), x, 0, 1.65, 2.1)

# Thunder spear display pair: launcher body, grip, tube and placeholder head.
for i, x in enumerate((-.75, .55)):
    cube("Thunder_Spear_"+str(i+1)+"_Launcher_Body", (x, 0, 1.65), (.34, .42, 1.15), dark, .06)
    cyl("Thunder_Spear_"+str(i+1)+"_Tube", (x, -.02, 2.35), .12, .95, steel)
    cube("Thunder_Spear_"+str(i+1)+"_Grip", (x, -.28, 1.35), (.18, .16, .42), leather, .025)
    cube("Thunder_Spear_"+str(i+1)+"_Trigger_Block", (x, -.30, 1.58), (.12, .10, .16), brass, .015)
    cyl("Thunder_Spear_"+str(i+1)+"_Tip_Display", (x, -.02, 2.88), .075, .22, brass)

# Signal pistol.
cube("Signal_Pistol_Slide", (2.15, 0, 1.9), (.72, .22, .22), dark, .045)
cube("Signal_Pistol_Frame", (2.12, 0, 1.72), (.55, .20, .12), steel, .025)
cube("Signal_Pistol_Grip", (2.28, .015, 1.48), (.20, .19, .46), wood, .04)
cyl("Signal_Pistol_Muzzle", (2.15, 0, 2.03), .07, .12, dark, rotation=(1.5708, 0, 0))
cube("Signal_Pistol_Sight", (2.15, 0, 2.045), (.10, .08, .05), brass, .01)

# Three signal flare canisters with color-coded end caps.
for i, x in enumerate((3.25, 3.65, 4.05)):
    cyl("Signal_Flare_Canister_"+str(i+1), (x, 0, 1.75), .11, .72, steel)
    cyl("Signal_Flare_Cap_"+str(i+1), (x, 0, 2.13), .115, .09, red)

# Field pouches / spare gas canister display.
for i, x in enumerate((5.0, 5.65, 6.3)):
    cube("Field_Pouch_"+str(i+1), (x, 0, 1.55), (.42, .28, .48), leather, .05)
    cube("Field_Pouch_Flap_"+str(i+1), (x, -.16, 1.76), (.44, .07, .16), dark, .02)
    cube("Field_Pouch_Buckle_"+str(i+1), (x, -.205, 1.72), (.08, .035, .08), brass, .01)

# Simple product-display floor, camera and lighting.
bpy.ops.mesh.primitive_plane_add(size=22, location=(1.5, 0, .25))
floor = bpy.context.object
floor.name = "Weapons_Display_Floor"
floor.data.materials.append(floor_mat)
move(floor, root)

bpy.ops.object.camera_add(location=(7.5, -13, 7))
cam = bpy.context.object
cam.name = "Weapons_Blockout_Camera"
cam.rotation_euler = (Vector((1.5, 0, 1.5)) - cam.location).to_track_quat("-Z", "Y").to_euler()
cam.data.lens = 52
scene.camera = cam
bpy.ops.object.light_add(type="AREA", location=(1.5, -7, 9))
light = bpy.context.object
light.name = "Weapons_Display_Softbox"
light.data.energy = 1900
light.data.shape = "DISK"
light.data.size = 9
light.rotation_euler = (Vector((1.5, 0, 1.5)) - light.location).to_track_quat("-Z", "Y").to_euler()

scene.render.engine = "BLENDER_EEVEE_NEXT"
scene.render.resolution_x = 1600
scene.render.resolution_y = 900
scene.render.resolution_percentage = 100
scene.world.color = (.12, .12, .12)

print("Weapon and field equipment static blockouts created. No gameplay functionality is included.")
