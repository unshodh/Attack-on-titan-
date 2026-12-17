"""
Walled district architecture detail pass.
Run after walled_district_blockout.py in the same Blender scene.
Adds static guide geometry for gatehouses, wall battlements, windows,
doors, roof ridges, and street lamps. Adjust station coordinates to fit
the generated blockout. No destructible gameplay is created here.
"""
import bpy
from math import radians

COLLECTION = "Walled_District_Architecture_Detail_Guides"
col=bpy.data.collections.get(COLLECTION)
if col is None:
    col=bpy.data.collections.new(COLLECTION)
    bpy.context.scene.collection.children.link(col)

def mat(name,color,rough=.82):
    m=bpy.data.materials.get(name)
    if m is None:
        m=bpy.data.materials.new(name);m.diffuse_color=(*color,1);m.use_nodes=True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value=(*color,1)
    m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value=rough
    return m

stone=mat("District Detail | weathered limestone",(.42,.40,.34))
dark=mat("District Detail | dark timber",(.16,.085,.045))
glass=mat("District Detail | muted window glass",(.12,.19,.21),.3)
metal=mat("District Detail | iron",(.09,.095,.09),.45)
roof=mat("District Detail | roof slate",(.20,.22,.22))

def put(o):
    for c in list(o.users_collection):c.objects.unlink(o)
    col.objects.link(o);return o

def cube(name,loc,scale,material,bevel=.025):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc)
    o=bpy.context.object;o.name=name;o.dimensions=scale
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.data.materials.append(material)
    if bevel:
        mod=o.modifiers.new("Soft masonry edges","BEVEL");mod.width=bevel;mod.segments=2
        o.modifiers.new("Weighted corner normals","WEIGHTED_NORMAL")
    return put(o)

def cylinder(name,loc,radius,depth,material,vertices=12):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices,radius=radius,depth=depth,location=loc)
    o=bpy.context.object;o.name=name;o.data.materials.append(material)
    return put(o)

# Wall detail stations assume a rectangular blockout centered at origin.
# Coordinate values are guide defaults; align to actual wall dimensions.
for side in (-1,1):
    for i in range(13):
        x=-12+i*2
        cube(f"Wall_{side}_Battlement_{i}",(x,side*12,5.35),(.9,.55,.65),stone)
        cube(f"Wall_{side}_Walkway_Support_{i}",(x,side*11.55,4.75),(.28,.35,.45),dark)
for side in (-1,1):
    for i in range(9):
        y=-8+i*2
        cube(f"Wall_End_Battlement_{side}_{i}",(side*12,y,5.35),(.55,.9,.65),stone)

# Repeated modular building facade guide set.
for row,y in enumerate((-7.0,-3.0,3.0,7.0)):
    for colidx,x in enumerate((-8.0,-4.0,0.0,4.0,8.0)):
        tag=f"Building_{row}_{colidx}"
        cube(tag+"_Front_Door",(x,y-.56,1.05),(.75,.10,1.75),dark)
        for side in (-1,1):
            cube(tag+f"_Window_{side}",(x+side*.95,y-.57,2.05),(.62,.10,.82),glass)
            cube(tag+f"_Window_Frame_{side}",(x+side*.95,y-.64,2.05),(.72,.07,.92),dark)
        cube(tag+"_Roof_Ridge",(x,y,4.15),(2.5,.16,.18),roof)
        cube(tag+"_Facade_Cornice",(x,y-.62,3.35),(2.8,.16,.12),stone)

# Gatehouse reinforcement details at north/south openings.
for y in (-12,12):
    for side in (-1,1):
        x=side*3.0
        cube(f"Gatehouse_{y}_{side}_Pier",(x,y,3.0),(1.1,1.3,6.0),stone)
        cube(f"Gatehouse_{y}_{side}_Iron_Band",(x,y-.68,3.8),(1.2,.08,.18),metal)
    cube(f"Gatehouse_{y}_Lintel",(0,y,5.7),(7.0,1.3,.55),stone)
    for i in range(5):
        cylinder(f"Gatehouse_{y}_Lintel_Rivet_{i}",(-2+i, y-.72,5.72),.055,.06,metal,10)

# Simple street lamp props as static geometry guides.
for x,y in ((-6,-1),(6,-1),(-6,5),(6,5)):
    cylinder(f"StreetLamp_{x}_{y}_Post",(x,y,1.8),.07,3.6,metal)
    cube(f"StreetLamp_{x}_{y}_Lantern",(x,y,3.65),(.42,.42,.55),glass)
    cube(f"StreetLamp_{x}_{y}_Cap",(x,y,3.98),(.55,.55,.10),metal)

print("District architecture guide pass created. Align guide objects to the actual blockout before export.")
