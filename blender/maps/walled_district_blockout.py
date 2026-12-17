"""
Walled district environment blockout generator.

Creates a modular street/district layout with wall segments, gates, roads,
building shells, and simple rooftops. Static environment blockout only:
no interiors, destructible building system, navmesh, streaming, or gameplay.

All dimensions are editable constants. Use this as a Blender layout guide,
then export modular assets for Roblox Studio and optimize for streaming.
"""

import bpy
from math import radians

# Clear only objects in the collection created by this script on rerun.
COLLECTION = "Walled_District_Environment_Blockout"
col = bpy.data.collections.get(COLLECTION)
if col:
    for obj in list(col.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
else:
    col = bpy.data.collections.new(COLLECTION)
    bpy.context.scene.collection.children.link(col)

def material(name, color, rough=.9):
    m = bpy.data.materials.get(name)
    if m is None:
        m = bpy.data.materials.new(name)
        m.diffuse_color = (*color, 1)
        m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*color,1)
    m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = rough
    return m

stone = material("District | pale limestone", (.56,.52,.43))
roof = material("District | terracotta roof", (.25,.095,.055))
timber = material("District | dark timber", (.13,.075,.04))
road = material("District | worn cobblestone", (.25,.24,.21))
gate_mat = material("District | gate iron", (.12,.14,.15), .55)

def move(obj):
    for c in list(obj.users_collection):
        c.objects.unlink(obj)
    col.objects.link(obj)

def cube(name, loc, scale, mat, bevel=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o = bpy.context.object
    o.name = name
    o.dimensions = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(mat)
    if bevel:
        mod = o.modifiers.new("Blockout_edge_bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 2
    move(o)
    return o

# Main rectangular district perimeter: 360 x 360 Blender units.
WALL_H, WALL_T, HALF = 38, 8, 180
for side in (-1,1):
    cube(f"Outer_Wall_EastWest_{side}", (0,side*HALF,WALL_H/2), (360,WALL_T,WALL_H), stone, .6)
    cube(f"Outer_Wall_NorthSouth_{side}", (side*HALF,0,WALL_H/2), (WALL_T,360,WALL_H), stone, .6)

# Four corner towers.
for x in (-HALF, HALF):
    for y in (-HALF, HALF):
        cube(f"Wall_Corner_Tower_{x}_{y}", (x,y,46), (24,24,92), stone, 1.0)

# Main gates in south and north walls, flanked by gate towers.
for y in (-HALF, HALF):
    cube(f"Main_Gate_Leaf_{y}", (0,y,10), (34,5,20), gate_mat, .5)
    for x in (-24,24):
        cube(f"Gate_Tower_{y}_{x}", (x,y,25), (12,14,50), stone, .5)

# Cross-shaped central roads and plaza.
cube("Main_Road_EastWest", (0,0,.1), (330,18,.2), road)
cube("Main_Road_NorthSouth", (0,0,.11), (18,330,.22), road)
cube("Central_Plaza", (0,0,.16), (48,48,.32), road)

# Modular building shells in four districts, leaving main roads clear.
for district_x in (-1,1):
    for district_y in (-1,1):
        for row in range(4):
            for col_idx in range(4):
                x = district_x*(42 + col_idx*27)
                y = district_y*(42 + row*27)
                # Keep central plaza and street corridors open.
                width = 16 + ((row+col_idx)%2)*3
                depth = 16 + ((row*2+col_idx)%2)*3
                height = 13 + ((row+col_idx)%4)*3
                cube(f"Building_{district_x}_{district_y}_{row}_{col_idx}_Shell",
                     (x,y,height/2), (width,depth,height), stone, .35)
                cube(f"Building_{district_x}_{district_y}_{row}_{col_idx}_Roof",
                     (x,y,height+1.2), (width+2,depth+2,2.4), roof, .25)
                # Simple timber facade beam guide.
                cube(f"Building_{district_x}_{district_y}_{row}_{col_idx}_Timber",
                     (x,y-depth/2-.15,height*.58), (width*.72,.3,.55), timber, .06)

# Wall-walk strips.
for side in (-1,1):
    cube(f"Wall_Walk_EW_{side}", (0,side*(HALF-5),WALL_H+1), (360,5,2), road)
    cube(f"Wall_Walk_NS_{side}", (side*(HALF-5),0,WALL_H+1), (5,360,2), road)

print("Generated walled district blockout with perimeter, gates, plaza, roads, and modular building shells.")
print("Static blockout only. Split/optimize modules and build Roblox streaming/destruction separately.")
