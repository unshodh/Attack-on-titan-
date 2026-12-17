"""
Garrison and Military Police uniform material/insignia pass.

Run after the three-regiment uniform blockout scripts in the same Blender scene.
Adds separate patch guide geometry and assigns regiment-specific material
presets by object-name keywords. Patch coordinates are proxy placements and
must be fitted to the actual standard R15 reference avatar.

No rigging, skinning, animation, or fit certification is performed.
"""

import bpy
from mathutils import Vector

def get_collection(name):
    c = bpy.data.collections.get(name)
    if c is None:
        c = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(c)
    return c

def mat(name, color, rough=.82, metallic=0):
    m = bpy.data.materials.get(name)
    if m is None:
        m = bpy.data.materials.new(name)
        m.diffuse_color = (*color, 1)
        m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metallic
    return m

garrison_col = get_collection("Garrison_Insignia_Guides")
mp_col = get_collection("Military_Police_Insignia_Guides")

garrison_cloth = mat("Garrison | muted burgundy jacket cloth", (.24, .075, .055), .88)
garrison_patch = mat("Garrison | emblem muted red", (.48, .12, .08), .76)
mp_cloth = mat("Military Police | pale uniform cloth", (.78, .77, .68), .9)
mp_green = mat("Military Police | dark green trim", (.10, .19, .12), .78)
patch_ivory = mat("Regiment insignia | ivory", (.88, .84, .72), .75)
dark_leather = mat("Regiment shared harness | dark leather", (.09, .04, .02), .66)

# Apply broad color presets to existing objects only when their names identify a piece.
for obj in bpy.context.scene.objects:
    if obj.type != "MESH":
        continue
    n = obj.name.lower()
    chosen = None
    if "garrison" in n and any(k in n for k in ("jacket", "coat", "shirt", "torso")):
        chosen = garrison_cloth
    elif ("military_police" in n or "military police" in n or n.startswith("mp_")) and any(k in n for k in ("jacket", "coat", "shirt", "torso")):
        chosen = mp_cloth
    elif any(k in n for k in ("harness", "strap", "belt", "boot")):
        chosen = dark_leather
    if chosen:
        if obj.data.materials:
            obj.data.materials[0] = chosen
        else:
            obj.data.materials.append(chosen)

def move(obj, col):
    for c in list(obj.users_collection):
        c.objects.unlink(obj)
    col.objects.link(obj)

def cube(name, loc, dims, material, col):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o = bpy.context.object
    o.name = name
    o.dimensions = dims
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    bevel = o.modifiers.new("Patch_edge_soften", "BEVEL")
    bevel.width = .018
    bevel.segments = 3
    o.data.materials.append(material)
    move(o, col)
    return o

def emblem_mark(name, loc, material, col, scale=1.0):
    # Simple geometric crest/wing marks as replaceable visual guides.
    cube(name+"_Center", loc, (.11*scale, .025, .34*scale), material, col)
    for side, sign in (("L", -1), ("R", 1)):
        for i in range(3):
            x = loc[0] + sign*(.12 + i*.07)*scale
            z = loc[2] + (.10 - i*.08)*scale
            cube(name+"_"+side+"_Feather_"+str(i+1),
                 (x, loc[1], z), (.20*scale, .022, .055*scale), material, col).rotation_euler[1] = sign*.22

# Back patch guides at proxy avatar coordinates. Fit them after importing the real R15 avatar.
cube("Garrison_Back_Patch_Base_Guide", (-2.3, .43, 4.12), (.56, .05, .62), garrison_patch, garrison_col)
emblem_mark("Garrison_Back_Emblem_Guide", (-2.3, .47, 4.12), patch_ivory, garrison_col, .85)

cube("Military_Police_Back_Patch_Base_Guide", (2.3, .43, 4.12), (.56, .05, .62), mp_green, mp_col)
emblem_mark("Military_Police_Back_Emblem_Guide", (2.3, .47, 4.12), patch_ivory, mp_col, .85)

print("Garrison and Military Police material/insignia guides added.")
print("Fit all patch guides to real R15 jacket surfaces; proxy coordinates are not validated.")
