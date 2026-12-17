"""
R15 uniform fitting audit for Blender.

Use this AFTER importing a real standard Roblox R15 reference avatar and the
uniform blockout objects into the same scene. The script checks for expected
R15 body-part object names, reports dimensions and uniform-object bounds, and
flags obvious missing reference parts.

It does NOT infer correct fit, generate skin weights, create Roblox joints,
or certify an asset. Visual inspection and Roblox Studio animation testing
are still required.
"""

import bpy
from mathutils import Vector

EXPECTED_R15_PARTS = [
    "HumanoidRootPart",
    "LowerTorso",
    "UpperTorso",
    "Head",
    "LeftUpperArm",
    "LeftLowerArm",
    "LeftHand",
    "RightUpperArm",
    "RightLowerArm",
    "RightHand",
    "LeftUpperLeg",
    "LeftLowerLeg",
    "LeftFoot",
    "RightUpperLeg",
    "RightLowerLeg",
    "RightFoot",
]

UNIFORM_KEYWORDS = (
    "jacket", "shirt", "trouser", "pants", "boot", "harness",
    "belt", "strap", "uniform", "insignia", "cuff", "collar"
)

def world_bounds(obj):
    corners = [obj.matrix_world @ Vector(corner) for corner in obj.bound_box]
    mins = [min(v[i] for v in corners) for i in range(3)]
    maxs = [max(v[i] for v in corners) for i in range(3)]
    return mins, maxs

def fmt_vec(v):
    return "(" + ", ".join(f"{x:.4f}" for x in v) + ")"

scene_objects = list(bpy.context.scene.objects)
by_name = {obj.name: obj for obj in scene_objects}
missing = [name for name in EXPECTED_R15_PARTS if name not in by_name]
found = [name for name in EXPECTED_R15_PARTS if name in by_name]

uniform_objects = [
    obj for obj in scene_objects
    if any(k in obj.name.lower() for k in UNIFORM_KEYWORDS)
]

lines = []
lines.append("AOT PROJECT — STANDARD R15 UNIFORM FITTING AUDIT")
lines.append("=" * 58)
lines.append("")
lines.append("REFERENCE AVATAR")
lines.append(f"Expected named R15 reference objects: {len(EXPECTED_R15_PARTS)}")
lines.append(f"Found: {len(found)}")
lines.append(f"Missing: {len(missing)}")
if missing:
    lines.append("MISSING PARTS: " + ", ".join(missing))
else:
    lines.append("All expected body-part names are present.")
lines.append("")
lines.append("FOUND BODY-PART BOUNDS (Blender world units)")
for name in found:
    obj = by_name[name]
    lo, hi = world_bounds(obj)
    lines.append(f"{name}: min={fmt_vec(lo)} max={fmt_vec(hi)}")
lines.append("")
lines.append("UNIFORM OBJECTS")
lines.append(f"Detected by name: {len(uniform_objects)}")
for obj in sorted(uniform_objects, key=lambda o: o.name.lower()):
    lo, hi = world_bounds(obj)
    lines.append(f"{obj.name}: min={fmt_vec(lo)} max={fmt_vec(hi)}")
lines.append("")
lines.append("IMPORTANT LIMITATIONS")
lines.append("- This is a name/bounds inventory, not an automatic fit certification.")
lines.append("- Confirm the imported reference is a genuine standard Roblox R15 avatar.")
lines.append("- Check garment skinning/attachments and all joint clearances manually.")
lines.append("- Test idle, walk, run, jump, crouch/turn if supported, and multiplayer.")
lines.append("- Do not label the uniform Roblox-ready until imported and tested in Studio.")

report = "\n".join(lines)
text_block = bpy.data.texts.get("AOT_R15_Uniform_Fit_Audit.txt")
if text_block is None:
    text_block = bpy.data.texts.new("AOT_R15_Uniform_Fit_Audit.txt")
else:
    text_block.clear()
text_block.write(report)

print(report)
if missing:
    print("\nAUDIT RESULT: INCOMPLETE — import/rename the missing standard R15 reference parts.")
else:
    print("\nAUDIT RESULT: REFERENCE PART NAMES FOUND — proceed to manual fit and deformation review.")
