"""
R15 human character refinement guides for the AOT project.

Run after human_character_r15_blockouts.py. Adds separate static face,
hair, ear, and neck-detail guide meshes for the three regiment archetypes.
These are visual guides only: not a real R15 rig, not skinned, and not
ready to import as finished Roblox characters.
"""
import bpy
from math import radians

COLLECTION = "Human_R15_Face_Hair_Refinement_Guides"
col = bpy.data.collections.get(COLLECTION)
if col is None:
    col = bpy.data.collections.new(COLLECTION)
    bpy.context.scene.collection.children.link(col)

def material(name, color, rough=.78):
    m=bpy.data.materials.get(name)
    if m is None:
        m=bpy.data.materials.new(name)
        m.diffuse_color=(*color,1)
        m.use_nodes=True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value=(*color,1)
    m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value=rough
    return m

skin=material("Human Guide | skin",(.62,.39,.29))
hair_dark=material("Human Guide | dark hair",(.055,.035,.025))
hair_brown=material("Human Guide | brown hair",(.16,.075,.035))
hair_blond=material("Human Guide | blond hair",(.55,.36,.12))
eye=material("Human Guide | eye",(.10,.16,.18),.35)
brow=material("Human Guide | brow",(.10,.065,.045))

def put(o):
    for c in list(o.users_collection): c.objects.unlink(o)
    col.objects.link(o)
    return o

def ellipsoid(name, loc, scale, mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=12,location=loc)
    o=bpy.context.object;o.name=name;o.scale=scale
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.data.materials.append(mat)
    for p in o.data.polygons:p.use_smooth=True
    return put(o)

def capsule(name,a,b,r,mat):
    from mathutils import Vector
    a,b=Vector(a),Vector(b);d=b-a
    o=ellipsoid(name,(a+b)/2,(r,r,d.length/2+r*.25),mat)
    o.rotation_euler=d.to_track_quat("Z","Y").to_euler()
    return o

# Approximate head stations for the existing three-archetype lineup.
# Adjust X/Z offsets to match the generated human blockout scene.
archetypes=[
    ("Survey_Corps",-2.4,hair_dark),
    ("Garrison",0.0,hair_brown),
    ("Military_Police",2.4,hair_blond),
]
for name,x,hair in archetypes:
    z=5.25
    # Face planes and ears.
    ellipsoid(name+"_Face_Plane",(x,-.12,z),(.34,.27,.43),skin)
    for side,sgn in (("L",-1),("R",1)):
        ellipsoid(name+f"_Ear_{side}",(x+sgn*.35,-.08,z+.02),(.075,.09,.13),skin)
        ellipsoid(name+f"_Eye_{side}",(x+sgn*.13,-.385,z+.08),(.045,.025,.035),eye)
        capsule(name+f"_Brow_{side}",(x+sgn*.06,-.39,z+.16),(x+sgn*.22,-.37,z+.17),.025,brow)
    ellipsoid(name+"_Nose_Bridge",(x,-.39,z-.01),(.055,.07,.14),skin)
    ellipsoid(name+"_Chin",(x,-.28,z-.30),(.19,.10,.10),skin)
    # Hair cap and distinct silhouette locks.
    ellipsoid(name+"_Hair_Cap",(x,.015,z+.29),(.37,.30,.22),hair)
    ellipsoid(name+"_Hair_Back",(x,.17,z+.08),(.34,.22,.31),hair)
    capsule(name+"_Hair_Front_Lock_L",(x-.20,-.20,z+.30),(x-.16,-.28,z+.03),.075,hair)
    capsule(name+"_Hair_Front_Lock_R",(x+.20,-.20,z+.30),(x+.16,-.28,z+.03),.075,hair)
    # Neck tendon / collar transition landmarks.
    capsule(name+"_Neck_Tendon_L",(x-.10,-.06,z-.32),(x-.08,-.08,z-.62),.025,skin)
    capsule(name+"_Neck_Tendon_R",(x+.10,-.06,z-.32),(x+.08,-.08,z-.62),.025,skin)

print("Human face/hair guide pass created. Reposition all guides to the actual R15 blockout heads.")
