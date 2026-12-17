"""Build the ODM v2 gear, review cameras, QA, review renders and FBX exports.

Run from Blender with:
  blender --background --python blender/odm/build_odm_review.py

Uses odm_gear_v2_redesign.py, the version matched to the owner's reference
picture. Set AOT_RENDER_ENGINE=CYCLES to render on a machine without a GPU.

This is a repeatable review pipeline, NOT final acceptance. The R15 figure
uses standard R15 part sizes, not the genuine avatar mesh. A real
standard R15 avatar and approved anime references must be fitted by the artist
before this asset can pass acceptance.
"""
import os
from pathlib import Path
import bpy

SCRIPT_DIR = Path(__file__).resolve().parent
REPO_ROOT = SCRIPT_DIR.parents[1]
OUTPUT_DIR = REPO_ROOT / "assets" / "odm" / "review"
BLEND_DIR = REPO_ROOT / "assets" / "odm" / "source"
BLEND_PATH = BLEND_DIR / "AOT_ODM_Gear_v2.blend"

PIPELINE = [
    SCRIPT_DIR / "odm_gear_v2_redesign.py",
    SCRIPT_DIR / "odm_gear_review_cameras.py",
    SCRIPT_DIR / "odm_gear_geometry_qa.py",
]

def run_script(path):
    if not path.is_file():
        raise FileNotFoundError("Required pipeline script missing: " + str(path))
    source = path.read_text(encoding="utf-8")
    namespace = {"__file__": str(path), "__name__": "__main__"}
    exec(compile(source, str(path), "exec"), namespace)
    return namespace

def main():
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    BLEND_DIR.mkdir(parents=True, exist_ok=True)

    namespaces = []
    for script in PIPELINE:
        print("\n=== Running " + script.name + " ===")
        namespaces.append(run_script(script))

    qa_namespace = namespaces[-1]
    qa_passed = qa_namespace["audit_odm_scene"]()
    if not qa_passed:
        raise RuntimeError("ODM geometry QA reported errors; review the Blender console and QA text block.")

    # Save before rendering so the FBX export path (//exports/) is next to the .blend.
    bpy.ops.wm.save_as_mainfile(filepath=str(BLEND_PATH))
    engine = os.environ.get("AOT_RENDER_ENGINE")
    if engine:
        bpy.context.scene.render.engine = engine
        if engine == "CYCLES":
            bpy.context.scene.cycles.device = "CPU"
            bpy.context.scene.cycles.samples = 48

    camera_namespace = namespaces[1]
    render_function = camera_namespace["render_review_set"]
    render_function(str(OUTPUT_DIR) + "/")

    run_script(SCRIPT_DIR / "odm_gear_fbx_export.py")
    bpy.ops.wm.save_as_mainfile(filepath=str(BLEND_PATH))
    print("\nODM v2 review pipeline finished.")
    print("Blend source: " + str(BLEND_PATH))
    print("Review renders: " + str(OUTPUT_DIR))
    print("Reminder: proxy proportions only; real R15 fit and anime-reference review remain mandatory.")

if __name__ == "__main__":
    main()
