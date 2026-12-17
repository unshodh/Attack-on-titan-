"""
Titan anatomy detail pass for the Titan family R15 blockout scene.
Run this AFTER titan_family_r15_blockouts.py in the same Blender scene.

Adds separate sculpting-guide forms for pectorals, abdominal groups, deltoids,
forearms, thighs, calves, neck tendons, and simple hair/ear silhouettes.
It does not apply rigging, weights, joints, animation, or final textures.
"""

import bpy
from mathutils import Vector

scene = bpy.context.scene
detail = bpy.data.collections.get("Titan_Anatomy_Detail_Guides")
if detail is None:
    detail = bpy.data.collections.new("Titan_Anatomy_Detail_Guides")
    scene.collection.children.link(detail)

def mat(name, color, roughness=0.86):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    m.use_nodes = True
    m.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value = (*color, 1)
    m.node_tree.nodes.get("Principled BSDF").inputs["Roughness"].default_value = roughness
    return m

flesh = mat("Titan detail | warm muscle", (0.39, 0.15, 0.12))
flesh_light = mat("Titan detail | raised muscle", (0.58, 0.29, 0.23))
hair_mat = mat("Titan detail | dark hair", (0.075, 0.045, 0.035))
bone = mat("Titan detail | bone", (0.72, 0.65, 0.53))

def move(obj):
    for c in list(obj.users_collection):
        c.objects.unlink(obj)
    detail.objects.link(obj)

def oval(name, loc, dims, material, rotation=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=16, location=loc, rotation=rotation)
    o = bpy.context.object
    o.name = name
    o.scale = (dims[0]/2, dims[1]/2, dims[2]/2)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    for p in o.data.polygons:
        p.use_smooth = True
    o.data.materials.append(material)
    move(o)
    return o

def tapered(name, a, b, radius_a, radius_b, material):
    start, end = Vector(a), Vector(b)
    delta = end - start
    mid = (start + end) / 2
    bpy.ops.mesh.primitive_cone_add(vertices=20, radius1=radius_a, radius2=radius_b,
                                    depth=delta.length, location=mid)
    o = bpy.context.object
    o.name = name
    o.rotation_euler = delta.to_track_quat("Z", "Y").to_euler()
    o.data.materials.append(material)
    bevel = o.modifiers.new("Soft_detail_edges", "BEVEL")
    bevel.width = 0.025
    bevel.segments = 2
    move(o)
    return o

# Upright Titan figure center positions and heights correspond to the base generator.
figures = [
    ("Pure_Titan", -7.0, 7.0, 1.15),
    ("Abnormal_Titan", -2.3, 8.0, 1.0),
    ("Intelligent_Titan_Shifter_Base", 2.3, 7.0, 1.0),
]

for label, cx, height, torso_width in figures:
    s = height / 6.0
    def P(x, y, z):
        return (cx + x*s, y*s, z*s)
    def D(x, y, z):
        return (x*s, y*s, z*s)

    # Neck and clavicle anatomy.
    oval(label+"_Neck_Mass", P(0, -0.02, 4.62), D(.62, .56, .56), flesh)
    for side, x in (("L", -.31), ("R", .31)):
        tapered(label+"_Neck_Tendon_"+side, P(x, -.28, 4.72), P(x*1.5, -.31, 4.15), .055*s, .09*s, flesh_light)
        oval(label+"_Deltoid_"+side, P(x*2.8, -.02, 4.25), D(.42, .52, .48), flesh_light)
        oval(label+"_Pectoral_"+side, P(x*.95, -.36, 4.22), D(.66*torso_width, .22, .42), flesh_light)
        oval(label+"_Forearm_Mass_"+side, P(x*2.0, -.02, 3.35), D(.42, .52, .48), flesh)
        oval(label+"_Thigh_Mass_"+side, P(x*.72, -.03, 2.12), D(.48, .60, .78), flesh_light)
        oval(label+"_Calf_Mass_"+side, P(x*.72, -.02, 1.05), D(.42, .55, .65), flesh)

    # Segmented abdominal muscle guides.
    for row, z in enumerate((3.78, 3.48, 3.18)):
        for side, x in (("L", -.17), ("R", .17)):
            oval(label+f"_Abdominal_{row}_{side}", P(x, -.385, z), D(.27, .12, .22), flesh_light)

    # Rib/oblique forms on both sides of the torso.
    for side, x in (("L", -.50), ("R", .50)):
        for row, z in enumerate((3.88, 3.66, 3.44)):
            oval(label+f"_Oblique_{side}_{row}", P(x, -.20, z), D(.20, .16, .18), flesh)

    # Hair cap and swept-back locks as independent blockout geometry.
    oval(label+"_Hair_Cap", P(0, .035, 5.31), D(.76, .75, .30), hair_mat)
    for i, (dx, dz) in enumerate(((-.25, .12), (-.08, .19), (.12, .16), (.28, .08))):
        tapered(label+f"_Hair_Lock_{i}", P(dx, .12, 5.30+dz), P(dx*1.35, .48, 5.08+dz), .10*s, .018*s, hair_mat)

# Crawler: additional shoulder, back, and limb muscle masses.
crawler = "Crawling_Titan"
for side, x in (("L", 7.15), ("R", 8.85)):
    oval(crawler+"_Shoulder_"+side, (x, -.85, 1.55), (.68, .62, .55), flesh_light)
    oval(crawler+"_Forearm_"+side, (x, -1.78, .82), (.48, .72, .42), flesh)
for side, x in (("L", 7.45), ("R", 8.55)):
    oval(crawler+"_Thigh_"+side, (x, 1.0, 1.32), (.70, .92, .62), flesh_light)
    oval(crawler+"_Calf_"+side, (x, 1.92, .70), (.52, .72, .45), flesh)

print("Titan anatomy detail guides added. These are separate static sculpting aids, not final skinned anatomy.")
