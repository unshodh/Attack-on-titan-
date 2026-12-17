"""
ODM geometry refinement pass for the AOT project.

Run after odm_gear_r15_blockout.py in the same Blender scene.
Adds non-destructive-looking detail guide geometry: housing plates, nozzle rings,
blade cassette rails, canister bands, cable guide rings, and buckle inset.
This remains a static blockout/detail guide, not a finished rigged/exported asset.
"""

import bpy
from mathutils import Vector

TARGET = "ODM_Gear_Detail_Guides"
col = bpy.data.collections.get(TARGET)
if col is None:
    col = bpy.data.collections.new(TARGET)
    bpy.context.scene.collection.children.link(col)

def mat(name, color, metallic=.4, rough=.42):
    m = bpy.data.materials.get(name)
    if m is None:
        m = bpy.data.materials.new(name)
        m.diffuse_color = (*color,1)
        m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color,1)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = rough
    return m

steel = mat("ODM Detail | satin steel", (.34,.37,.39), .82, .3)
dark = mat("ODM Detail | graphite", (.055,.065,.07), .7, .36)
leather = mat("ODM Detail | dark leather", (.10,.045,.022), .05, .76)
brass = mat("ODM Detail | aged brass", (.38,.25,.09), .72, .34)

def put(obj):
    for old in list(obj.users_collection):
        old.objects.unlink(obj)
    col.objects.link(obj)
    return obj

def cube(name, loc, scale, material, bevel=.025):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o=bpy.context.object
    o.name=name
    o.dimensions=scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(material)
    if bevel:
        b=o.modifiers.new("Soft_edges","BEVEL")
        b.width=bevel
        b.segments=2
    return put(o)

def cylinder(name, loc, radius, depth, material, rotation=(0,0,0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=radius, depth=depth, location=loc, rotation=rotation)
    o=bpy.context.object
    o.name=name
    o.data.materials.append(material)
    b=o.modifiers.new("Edge_bevel","BEVEL")
    b.width=.025
    b.segments=2
    return put(o)

def torus(name, loc, major, minor, material, rotation=(0,0,0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, major_segments=32, minor_segments=8, location=loc, rotation=rotation)
    o=bpy.context.object
    o.name=name
    o.data.materials.append(material)
    return put(o)

# Use the original blockout object names when present; all added pieces are
# intentionally positioned as guides and may need adjustment to the source scene.
for side, x in (("L",-0.72),("R",0.72)):
    cube(f"ODM_{side}_Housing_OuterPlate", (x,-.16,3.72), (.54,.10,.78), steel)
    cube(f"ODM_{side}_Housing_InsetPanel", (x,-.222,3.72), (.37,.025,.55), dark)
    for z in (3.48,3.96):
        cylinder(f"ODM_{side}_Housing_Fastener_{z}", (x,-.25,z), .045,.025,brass,(radians(90),0,0))
    # Twin guide rings near each lower housing edge.
    for z in (3.30,3.38):
        torus(f"ODM_{side}_Cable_Guide_{z}", (x,-.24,z), .105,.022,steel,(radians(90),0,0))
    # Blade cassette side rails.
    for dx in (-.18,.18):
        cube(f"ODM_{side}_BladeCassette_Rail_{dx}", (x+dx,-.28,3.05), (.045,.055,.52), steel)
    cube(f"ODM_{side}_BladeCassette_Latch", (x,-.32,3.30), (.20,.045,.08), brass)

# Gas canister band guides.
for side, x in (("L",-0.50),("R",0.50)):
    for z in (4.02,4.36,4.70):
        torus(f"ODM_{side}_Canister_Band_{z}", (x,.18,z), .19,.025,leather)
    cylinder(f"ODM_{side}_Canister_Cap", (x,.18,4.82), .17,.09,steel)

# Buckle face plate and fasteners.
cube("ODM_Belt_Buckle_Inset", (0,-.31,3.84), (.34,.07,.24), brass)
cube("ODM_Belt_Buckle_Center", (0,-.355,3.84), (.15,.025,.12), dark)
for x in (-.115,.115):
    cylinder(f"ODM_Buckle_Rivet_{x}", (x,-.38,3.84), .025,.02,steel,(radians(90),0,0))

print("Added ODM detail guide geometry. Review placement against the actual R15 reference avatar.")
