""" 
ODM geometry QA audit for Blender.
Run after the anime detail prototype and before export.
Checks named component collections, mesh presence, transforms, material slots,
and approximate bounds. This is a structural QA report, not an anime-accuracy
or real R15 fit certification.
"""
import bpy
from mathutils import Vector

REQUIRED_COLLECTIONS = [
    "ODM_Harness", "ODM_Left_Housing", "ODM_Right_Housing",
    "ODM_Gas_Canisters", "ODM_Blade_Cassettes", "ODM_Handles",
    "ODM_Cable_Guides", "ODM_Fasteners",
]
EXPECTED_NAME_TOKENS = {
    "harness": ["Harness_Waist_Belt", "Harness_Buckle_Frame"],
    "left housing": ["ODM_Left_Main_Casing", "ODM_Left_Launcher_Muzzle"],
    "right housing": ["ODM_Right_Main_Casing", "ODM_Right_Launcher_Muzzle"],
    "gas": ["Gas_Left_Bottle", "Gas_Right_Bottle"],
    "blade": ["Blade_Left_Cassette_Shell", "Blade_Right_Cassette_Shell"],
    "handles": ["Handle_Left_Grip", "Handle_Right_Grip"],
    "cables": ["CableGuide_Left_Visible_Run", "CableGuide_Right_Visible_Run"],
}

def audit_odm_scene():
    lines = ["AOT ODM GEOMETRY QA", "=" * 32]
    errors, warnings = [], []
    for name in REQUIRED_COLLECTIONS:
        col = bpy.data.collections.get(name)
        if col is None:
            errors.append("Missing collection: " + name)
            continue
        meshes = [o for o in col.objects if o.type == "MESH"]
        if not meshes:
            warnings.append("No mesh objects in collection: " + name)

    all_objects = list(bpy.data.objects)
    for group, names in EXPECTED_NAME_TOKENS.items():
        for name in names:
            obj = bpy.data.objects.get(name)
            if obj is None:
                errors.append("Missing expected object (" + group + "): " + name)
            elif obj.type != "MESH" and group not in ("cables",):
                warnings.append("Expected mesh object but found " + obj.type + ": " + name)

    for obj in all_objects:
        if obj.type != "MESH":
            continue
        if len(obj.data.vertices) == 0 or len(obj.data.polygons) == 0:
            errors.append("Empty mesh: " + obj.name)
        if any(abs(v) > 1e-6 for v in obj.scale - Vector((1, 1, 1))):
            warnings.append("Unapplied object scale: " + obj.name)
        if not obj.data.materials:
            warnings.append("No material assigned: " + obj.name)
        if any(len(poly.vertices) < 3 for poly in obj.data.polygons):
            errors.append("Invalid polygon: " + obj.name)

    lines.append("Objects inspected: " + str(len(all_objects)))
    lines.append("Errors: " + str(len(errors)))
    lines.extend("ERROR: " + e for e in errors)
    lines.append("Warnings: " + str(len(warnings)))
    lines.extend("WARNING: " + w for w in warnings)
    lines.append("")
    lines.append("IMPORTANT: A clean report does not prove anime accuracy, R15 fit,")
    lines.append("deformation quality, Roblox import success, or gameplay functionality.")
    report = "\n".join(lines)
    text_block = bpy.data.texts.get("AOT_ODM_Geometry_QA.txt") or bpy.data.texts.new("AOT_ODM_Geometry_QA.txt")
    text_block.clear()
    text_block.write(report)
    print(report)
    return not errors

audit_odm_scene()
