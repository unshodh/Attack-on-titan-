"""
ODM gear material and component organization pass.

Run after odm_gear_r15_blockout.py. It creates named collections for major
gear families and assigns simple material presets by object-name keywords.
It moves existing objects into collections but does not alter geometry,
transforms, origins, parenting, or rigging.

Review the generated collection placement before export.
"""

import bpy

def collection(name):
    c = bpy.data.collections.get(name)
    if c is None:
        c = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(c)
    return c

def material(name, color, roughness=.55, metallic=0.0):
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

mats = {
    "leather": material("ODM | dark harness leather", (.075, .035, .018), .68),
    "steel": material("ODM | brushed steel", (.34, .37, .40), .31, .78),
    "gunmetal": material("ODM | dark gunmetal", (.075, .085, .095), .38, .72),
    "brass": material("ODM | aged brass hardware", (.38, .27, .10), .36, .68),
    "gas": material("ODM | muted steel gas cylinder", (.23, .27, .29), .42, .62),
    "grip": material("ODM | wrapped grip", (.12, .065, .035), .82),
}

families = {
    "01_Belt_and_Harness": ("belt", "strap", "harness", "buckle"),
    "02_Rear_Assembly": ("rear", "back_plate", "backplate"),
    "03_Hip_Housings": ("housing", "hip"),
    "04_Gas_Canisters": ("canister", "gas"),
    "05_Blade_Cassettes": ("cassette", "blade_case"),
    "06_Hand_Grips": ("grip", "handle", "trigger"),
    "07_Blades_and_Guards": ("blade", "guard"),
}

family_collections = {k: collection("ODM_Gear/" + k) for k in families}
assigned = []
unmatched = []

for obj in list(bpy.context.scene.objects):
    if obj.type != "MESH":
        continue
    n = obj.name.lower()
    family = None
    for family_name, tokens in families.items():
        if any(token in n for token in tokens):
            family = family_name
            break
    if family is None:
        unmatched.append(obj.name)
        continue

    target = family_collections[family]
    if target not in obj.users_collection:
        for old in list(obj.users_collection):
            old.objects.unlink(obj)
        target.objects.link(obj)
    assigned.append((obj.name, family))

    if any(k in n for k in ("strap", "harness", "belt")):
        chosen = mats["leather"]
    elif any(k in n for k in ("canister", "gas")):
        chosen = mats["gas"]
    elif any(k in n for k in ("grip", "handle")):
        chosen = mats["grip"]
    elif any(k in n for k in ("blade", "guard")):
        chosen = mats["steel"]
    elif any(k in n for k in ("buckle", "connector")):
        chosen = mats["brass"]
    elif any(k in n for k in ("housing", "rear", "cassette")):
        chosen = mats["gunmetal"]
    else:
        chosen = mats["gunmetal"]

    if obj.data.materials:
        obj.data.materials[0] = chosen
    else:
        obj.data.materials.append(chosen)

lines = [
    "ODM MATERIAL / ORGANIZATION REPORT",
    f"Objects organized: {len(assigned)}",
    f"Objects not matched by naming rules: {len(unmatched)}",
    "",
    "ASSIGNED OBJECTS",
]
lines.extend([f"- {name} -> {family}" for name, family in assigned])
lines += ["", "UNMATCHED OBJECTS (review manually)"]
lines.extend([f"- {name}" for name in unmatched])
lines += [
    "",
    "This pass uses simple viewport/material presets, not final texture maps.",
    "Inspect collection hierarchy and material assignments before export.",
    "No R15 fit, attachment, rig, or Roblox import validation is performed."
]
report_name = "ODM_Material_Organization_Report.txt"
txt = bpy.data.texts.get(report_name)
if txt is None:
    txt = bpy.data.texts.new(report_name)
else:
    txt.clear()
txt.write("\n".join(lines))
print("\n".join(lines))
