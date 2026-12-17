"""
Survey Corps uniform material + insignia detail pass.

Run AFTER the Survey Corps uniform blockout scripts in the same Blender scene.
Adds a separate detail collection with a stylized Wings-of-Freedom-inspired
feather emblem guide and assigns practical fabric/leather material presets to
objects by name.

The emblem is an original simplified game prop guide, not a finished decal.
This script does not skin garments, create a real R15 rig, or validate fit.
"""

import bpy
from mathutils import Vector

DETAIL_COLLECTION = "Survey_Corps_Insignia_and_Material_Details"

def get_collection(name):
    c = bpy.data.collections.get(name)
    if c is None:
        c = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(c)
    return c

details = get_collection(DETAIL_COLLECTION)

def make_material(name, color, roughness, metallic=0.0):
    m = bpy.data.materials.get(name)
    if m is None:
        m = bpy.data.materials.new(name)
        m.diffuse_color = (*color, 1)
        m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    return m

materials = {
    "fabric_brown": make_material("Survey Corps | jacket brown twill", (0.19, 0.105, 0.055), .88),
    "shirt_ivory": make_material("Survey Corps | shirt ivory cotton", (0.72, 0.68, 0.57), .92),
    "trouser_white": make_material("Survey Corps | trouser warm white", (0.78, 0.75, 0.66), .9),
    "leather": make_material("Survey Corps | harness leather", (0.105, 0.045, 0.022), .62),
    "metal": make_material("Survey Corps | aged hardware", (0.36, 0.32, 0.24), .38, .62),
    "wing_blue": make_material("Wings emblem | muted blue", (0.08, 0.22, 0.42), .72),
    "wing_white": make_material("Wings emblem | ivory", (0.86, 0.84, 0.73), .72),
}

def assign_by_keywords(obj, mapping):
    n = obj.name.lower()
    for keywords, material in mapping:
        if any(k in n for k in keywords):
            if len(obj.data.materials) == 0:
                obj.data.materials.append(material)
            else:
                obj.data.materials[0] = material
            return material.name
    return None

rules = [
    (("jacket", "coat", "collar", "cuff", "pocket", "hem"), materials["fabric_brown"]),
    (("shirt",), materials["shirt_ivory"]),
    (("trouser", "pants"), materials["trouser_white"]),
    (("boot", "harness", "strap", "belt"), materials["leather"]),
    (("buckle", "button", "connector", "hardware"), materials["metal"]),
]

changed = []
for obj in bpy.context.scene.objects:
    if obj.type != "MESH":
        continue
    result = assign_by_keywords(obj, rules)
    if result:
        changed.append((obj.name, result))

def move_to_details(obj):
    for c in list(obj.users_collection):
        c.objects.unlink(obj)
    details.objects.link(obj)

def plate(name, loc, dims, mat, bevel=.012):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o = bpy.context.object
    o.name = name
    o.dimensions = dims
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    b = o.modifiers.new("Patch_soft_edge", "BEVEL")
    b.width = bevel
    b.segments = 3
    o.data.materials.append(mat)
    move_to_details(o)
    return o

def feather(name, start, end, width, mat):
    a, b = Vector(start), Vector(end)
    d = b-a
    mid = (a+b)/2
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, location=mid)
    o = bpy.context.object
    o.name = name
    o.scale = (width/2, .018, d.length/2)
    o.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(mat)
    for p in o.data.polygons:
        p.use_smooth = True
    move_to_details(o)
    return o

# Approximate back patch guide: centered behind upper torso in the proxy scene.
# Reposition after importing the real R15 avatar and fitted jacket.
plate("SurveyCorps_Back_Emblem_Base_Guide", (0, .435, 4.12), (.66, .055, .82), materials["wing_blue"], .025)

# Two stylized feather fans, deliberately simple separate geometry for later decal/mesh refinement.
for side, sign in (("Left", -1), ("Right", 1)):
    for i in range(5):
        z0 = 4.38 - i*.105
        z1 = 4.78 - i*.075
        x0 = sign*(.04 + i*.018)
        x1 = sign*(.30 + i*.025)
        feather(f"SurveyCorps_{side}_Wing_Feather_{i+1}",
                (x0, .465, z0), (x1, .465, z1), .11 - i*.008, materials["wing_white"])

# Central body and short upper feather accents.
plate("SurveyCorps_Wings_Center_Guide", (0, .475, 4.42), (.12, .025, .52), materials["wing_white"], .012)
for i in range(3):
    feather(f"SurveyCorps_Wing_Top_Feather_{i+1}",
            (-.04, .465, 4.63+i*.035), (.04, .465, 4.84+i*.025), .085, materials["wing_white"])

report = [
    "SURVEY CORPS MATERIAL / INSIGNIA PASS",
    f"Mesh objects assigned a material by name: {len(changed)}",
    "Assigned objects:",
]
report.extend([f"- {name}: {mat}" for name, mat in changed])
report.extend([
    "",
    "Insignia is approximate separate guide geometry at proxy coordinates.",
    "Reposition and resize it against the actual fitted R15 jacket.",
    "This pass is not a final decal, skinned garment, or fit validation."
])
txt = bpy.data.texts.get("Survey_Corps_Material_Insignia_Report.txt")
if txt is None:
    txt = bpy.data.texts.new("Survey_Corps_Material_Insignia_Report.txt")
else:
    txt.clear()
txt.write("\n".join(report))
print("\n".join(report))
