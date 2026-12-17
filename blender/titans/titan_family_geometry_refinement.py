"""
Titan family geometry refinement pass.

Run after titan_family_r15_blockouts.py and titan_anatomy_detail_pass.py.
Adds static guide details for face planes, jaw/teeth, hands, feet, and crawler
limb landmarks. Objects are organized separately for review.

This is not a final sculpt, not a real R15 rig, and not animation-ready.
Fit all geometry against the intended Titan proportions before export.
"""

import bpy
from math import radians

COLLECTION = "Titan_Family_Geometry_Refinement_Guides"
col = bpy.data.collections.get(COLLECTION)
if col is None:
    col = bpy.data.collections.new(COLLECTION)
    bpy.context.scene.collection.children.link(col)

def mat(name, color, rough=.78):
    m=bpy.data.materials.get(name)
    if m is None:
        m=bpy.data.materials.new(name)
        m.diffuse_color=(*color,1)
        m.use_nodes=True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value=(*color,1)
    m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value=rough
    return m

skin=mat("Titan Guide | warm flesh",(.48,.25,.20))
muscle=mat("Titan Guide | exposed muscle",(.34,.075,.065))
teeth=mat("Titan Guide | ivory teeth",(.78,.70,.52),.42)
shadow=mat("Titan Guide | deep mouth shadow",(.045,.012,.012),.95)

def put(o):
    for c in list(o.users_collection): c.objects.unlink(o)
    col.objects.link(o)
    return o

def sphere(name, loc, scale, material):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=12,location=loc)
    o=bpy.context.object
    o.name=name
    o.scale=scale
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.data.materials.append(material)
    for p in o.data.polygons:p.use_smooth=True
    return put(o)

def capsule(name,a,b,r,material):
    from mathutils import Vector
    a,b=Vector(a),Vector(b)
    d=b-a
    o=sphere(name,(a+b)/2,(r,r,d.length/2+r*.35),material)
    o.rotation_euler=d.to_track_quat("Z","Y").to_euler()
    return o

# Named guide placement uses a centered lineup convention; adjust to the scene.
# Four family stations align with the Titan blockout generator's presentation row.
stations = [
    ("Pure_Titan", -4.5, 0.0, 5.2),
    ("Abnormal_Titan", -1.5, 0.0, 5.2),
    ("Intelligent_Titan", 1.5, 0.0, 5.2),
]
for prefix,x,y,z in stations:
    # Facial planes: brow, cheek, jaw and mouth interior.
    sphere(prefix+"_Brow_Ridge_L",(x-.22,y-.27,z+.30),(.22,.11,.09),skin)
    sphere(prefix+"_Brow_Ridge_R",(x+.22,y-.27,z+.30),(.22,.11,.09),skin)
    sphere(prefix+"_Cheek_Plane_L",(x-.25,y-.22,z-.02),(.18,.12,.20),muscle)
    sphere(prefix+"_Cheek_Plane_R",(x+.25,y-.22,z-.02),(.18,.12,.20),muscle)
    sphere(prefix+"_Mouth_Shadow",(x,y-.31,z-.24),(.22,.035,.10),shadow)
    for i in range(5):
        tx=x-.16+i*.08
        sphere(prefix+f"_Upper_Tooth_{i}",(tx,y-.35,z-.19),(.025,.025,.055),teeth)
        sphere(prefix+f"_Lower_Tooth_{i}",(tx,y-.35,z-.29),(.025,.025,.045),teeth)
    # Simplified hand landmarks on each side.
    for side,sign in (("L",-1),("R",1)):
        hx=x+sign*1.0
        sphere(prefix+f"_Palm_Guide_{side}",(hx,y-.02,z-1.45),(.19,.10,.22),skin)
        for finger in range(4):
            fx=hx+sign*(finger-1.5)*.075
            capsule(prefix+f"_Finger_{side}_{finger}",(fx,y-.03,z-1.58),(fx,y-.04,z-1.82),.035,skin)
        sphere(prefix+f"_Thumb_{side}",(hx-sign*.19,y-.06,z-1.53),(.06,.06,.15),skin)

# Crawler-specific limb landmarks, positioned as a separate guide set.
for side,sign in (("L",-1),("R",1)):
    sphere(f"Crawler_Shoulder_Landmark_{side}",(sign*1.1,0,1.7),(.30,.30,.30),muscle)
    capsule(f"Crawler_Forelimb_Landmark_{side}",(sign*1.1,0,1.7),(sign*1.6,-.15,.8),.20,muscle)
    sphere(f"Crawler_Palm_Landmark_{side}",(sign*1.6,-.15,.8),(.20,.16,.12),skin)

print("Titan geometry refinement guide objects created. Adjust station offsets to actual blockout meshes.")
