"""
Weapon and field equipment material/organization pass.

Run after weapons_field_equipment_blockouts.py. Organizes matching mesh objects
into component collections and assigns simple material presets. It does not
add weapon gameplay, projectiles, damage, animations, or network behavior.
"""

import bpy

def get_collection(name):
    c = bpy.data.collections.get(name)
    if c is None:
        c = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(c)
    return c

def mat(name, color, rough=.5, metallic=0):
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

materials = {
    "steel": mat("Weapons | brushed steel", (.38,.40,.42), .3, .8),
    "dark_metal": mat("Weapons | dark gunmetal", (.07,.08,.09), .36, .78),
    "wood": mat("Weapons | dark wood", (.16,.075,.035), .72),
    "leather": mat("Weapons | worn leather", (.09,.04,.02), .7),
    "brass": mat("Weapons | aged brass", (.42,.29,.11), .34, .65),
    "flare": mat("Signal flare | red casing", (.42,.035,.025), .48, .2),
}

rules = [
    ("01_Swords_and_Blades", ("sword","blade","edge","guard"), "steel"),
    ("02_Thunder_Spear_Props", ("thunder","spear","launcher"), "dark_metal"),
    ("03_Flare_Pistol_and_Canisters", ("flare","pistol","signal"), "flare"),
    ("04_Field_Pouches_and_Leather", ("pouch","holster","strap","leather"), "leather"),
    ("05_Handles_and_Wood", ("handle","grip","wood"), "wood"),
    ("06_Hardware", ("buckle","pin","connector","hardware"), "brass"),
]

collections = {name:get_collection("Weapons/" + name) for name,_,_ in rules}
assigned, unmatched = [], []

for obj in list(bpy.context.scene.objects):
    if obj.type != "MESH":
        continue
    n = obj.name.lower()
    matched = None
    for collection_name, tokens, material_key in rules:
        if any(t in n for t in tokens):
            matched = (collection_name, material_key)
            break
    if not matched:
        unmatched.append(obj.name)
        continue
    collection_name, material_key = matched
    target = collections[collection_name]
    for old in list(obj.users_collection):
        old.objects.unlink(obj)
    target.objects.link(obj)
    material = materials[material_key]
    if obj.data.materials:
        obj.data.materials[0] = material
    else:
        obj.data.materials.append(material)
    assigned.append((obj.name, collection_name, material.name))

lines = [
    "WEAPON / FIELD EQUIPMENT ORGANIZATION REPORT",
    f"Organized objects: {len(assigned)}",
    f"Unmatched objects: {len(unmatched)}",
    "",
    "ASSIGNED",
]
lines.extend(f"- {n} -> {c} [{m}]" for n,c,m in assigned)
lines += ["", "UNMATCHED (manual review)"]
lines.extend("- " + n for n in unmatched)
lines += [
    "",
    "Materials are simple visual presets, not final PBR textures.",
    "Review all collection membership and materials before export.",
    "No gameplay, damage, projectiles, animations, or multiplayer logic added."
]
report_name = "Weapon_Equipment_Organization_Report.txt"
txt = bpy.data.texts.get(report_name) or bpy.data.texts.new(report_name)
txt.clear()
txt.write("\n".join(lines))
print("\n".join(lines))
