"""Run the current ODM prototype, review-camera setup, QA, and renders.

Run from Blender with:
  blender --background --python blender/odm/build_odm_review.py

This is a repeatable prototype-review pipeline, NOT a production asset builder.
The current geometry generator still uses approximate proxy proportions. A real
standard R15 avatar and approved anime references must be fitted by the artist
before this asset can pass acceptance.
"""
from pathlib import Path
import bpy

SCRIPT_DIR = Path(__file__).resolve().parent
REPO_ROOT = SCRIPT_DIR.parents[1]
OUTPUT_DIR = REPO_ROOT / "assets" / "odm" / "review"
BLEND_DIR = REPO_ROOT / "assets" / "odm" / "source"
BLEND_PATH = BLEND_DIR / "AOT_ODM_Review_Prototype.blend"

PIPELINE = [
    SCRIPT_DIR / "odm_gear_anime_detail_prototype.py",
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
        print("\\n=== Running " + script.name + " ===")
        namespaces.append(run_script(script))

    qa_namespace = namespaces[-1]
    qa_passed = qa_namespace["audit_odm_scene"]()
    if not qa_passed:
        raise RuntimeError("ODM geometry QA reported errors; review the Blender console and QA text block.")

    camera_namespace = namespaces[1]
    render_function = camera_namespace["render_review_set"]
    render_function(str(OUTPUT_DIR) + "/")

    bpy.ops.wm.save_as_mainfile(filepath=str(BLEND_PATH))
    print("\\nODM prototype review pipeline finished.")
    print("Blend source: " + str(BLEND_PATH))
    print("Review renders: " + str(OUTPUT_DIR))
    print("Reminder: proxy proportions only; real R15 fit and anime-reference review remain mandatory.")

if __name__ == "__main__":
    main()
