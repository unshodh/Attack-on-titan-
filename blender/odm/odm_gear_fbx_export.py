"""
Non-destructive ODM FBX export helper.
Run after geometry QA in Blender. Exports mesh objects from each named ODM
collection into separate FBX files. It does not create or validate Roblox assets.
Cable guide curves are intentionally reported separately and must be converted
to mesh or rebuilt as Roblox attachments/cables in a reviewed export pass.
"""
import bpy
import os
import json

EXPORT_COLLECTIONS = [
    "ODM_Harness",
    "ODM_Left_Housing",
    "ODM_Right_Housing",
    "ODM_Back_Unit",
    "ODM_Gas_Canisters",
    "ODM_Blade_Cassettes",
    "ODM_Blades",
    "ODM_Handles",
    "ODM_Cable_Guides",
    "ODM_Fasteners",
]
OUTPUT_DIR = bpy.path.abspath("//exports/odm_fbx/")

def export_odm_fbx():
    os.makedirs(OUTPUT_DIR, exist_ok=True)
    view_layer = bpy.context.view_layer
    previous_selected = list(bpy.context.selected_objects)
    previous_active = view_layer.objects.active
    report = {
        "output_directory": OUTPUT_DIR,
        "exports": [],
        "omitted_non_mesh_objects": [],
        "missing_collections": [],
    }

    try:
        bpy.ops.object.select_all(action="DESELECT")
        for collection_name in EXPORT_COLLECTIONS:
            col = bpy.data.collections.get(collection_name)
            if col is None:
                report["missing_collections"].append(collection_name)
                continue
            meshes = [o for o in col.objects if o.type == "MESH"]
            non_mesh = [o.name for o in col.objects if o.type != "MESH"]
            report["omitted_non_mesh_objects"].extend(non_mesh)
            if not meshes:
                continue

            bpy.ops.object.select_all(action="DESELECT")
            for obj in meshes:
                obj.select_set(True)
            view_layer.objects.active = meshes[0]

            filepath = os.path.join(OUTPUT_DIR, collection_name + ".fbx")
            bpy.ops.export_scene.fbx(
                filepath=filepath,
                use_selection=True,
                object_types={"MESH"},
                apply_unit_scale=True,
                apply_scale_options="FBX_SCALE_UNITS",
                add_leaf_bones=False,
                bake_anim=False,
                path_mode="AUTO",
                use_mesh_modifiers=True,
                mesh_smooth_type="FACE",
            )
            report["exports"].append({
                "collection": collection_name,
                "file": filepath,
                "mesh_count": len(meshes),
                "objects": [o.name for o in meshes],
            })
    finally:
        bpy.ops.object.select_all(action="DESELECT")
        for obj in previous_selected:
            if obj.name in bpy.data.objects:
                obj.select_set(True)
        if previous_active and previous_active.name in bpy.data.objects:
            view_layer.objects.active = previous_active

    report_path = os.path.join(OUTPUT_DIR, "odm_export_manifest.json")
    with open(report_path, "w", encoding="utf-8") as f:
        json.dump(report, f, indent=2)
    print("ODM FBX export report:")
    print(json.dumps(report, indent=2))
    return report

export_odm_fbx()
