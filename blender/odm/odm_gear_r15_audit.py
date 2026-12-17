"""
ODM gear blockout validation and export-prep audit.

Run after odm_gear_r15_blockout.py in the same Blender scene.
This is a non-destructive audit: it does not apply transforms, join meshes,
rename objects, or export files automatically.

It checks for expected named component families, mesh transforms, missing
materials, and objects that should be reviewed against a standard R15 avatar.
It cannot certify fit, attachment placement, Roblox import success, or gameplay.
"""

import bpy
from mathutils import Vector

EXPECTED_FAMILIES = {
    "waist_belt": ("belt", "waist"),
    "rear_assembly": ("rear", "back_plate", "backplate"),
    "hip_housings": ("housing", "hip"),
    "gas_canisters": ("canister", "gas"),
    "blade_cassettes": ("cassette", "blade_case"),
    "harness_straps": ("strap", "harness"),
    "grips": ("grip", "handle"),
    "blade_geometry": ("blade",),
}

R15_REFERENCE_NAMES = {
    "HumanoidRootPart", "LowerTorso", "UpperTorso",
    "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg",
    "LeftHand", "RightHand",
}

scene_objects = list(bpy.context.scene.objects)
mesh_objects = [o for o in scene_objects if o.type == "MESH"]
lower_names = {o.name.lower(): o for o in mesh_objects}

family_report = {}
for family, tokens in EXPECTED_FAMILIES.items():
    matches = [o.name for o in mesh_objects if any(t in o.name.lower() for t in tokens)]
    family_report[family] = matches

missing_materials = [o.name for o in mesh_objects if len(o.data.materials) == 0]
non_unit_scale = []
unapplied_rotation = []
bounds = []

for o in mesh_objects:
    if any(abs(v - 1.0) > 1e-4 for v in o.scale):
        non_unit_scale.append((o.name, tuple(round(v, 4) for v in o.scale)))
    rot = tuple(round(v, 4) for v in o.rotation_euler)
    if any(abs(v) > 1e-4 for v in rot):
        unapplied_rotation.append((o.name, rot))
    corners = [o.matrix_world @ Vector(corner) for corner in o.bound_box]
    if corners:
        mins = [min(v[i] for v in corners) for i in range(3)]
        maxs = [max(v[i] for v in corners) for i in range(3)]
        bounds.append((o.name, mins, maxs))

r15_present = sorted(name for name in R15_REFERENCE_NAMES if name in bpy.data.objects)
r15_missing = sorted(R15_REFERENCE_NAMES - set(r15_present))

lines = [
    "ODM GEAR BLOCKOUT AUDIT",
    f"Scene: {bpy.context.scene.name}",
    f"Mesh objects inspected: {len(mesh_objects)}",
    "",
    "COMPONENT FAMILY CHECK",
]
for family, matches in family_report.items():
    lines.append(f"{family}: {len(matches)} match(es)")
    lines.extend([f"  - {n}" for n in matches])
    if not matches:
        lines.append("  REVIEW: no object matched this family; check object names or missing geometry.")

lines += [
    "",
    "MATERIAL CHECK",
    f"Meshes without materials: {len(missing_materials)}",
]
lines.extend([f"  - {n}" for n in missing_materials])
lines += [
    "",
    "TRANSFORM REVIEW (non-destructive; values are not changed)",
    f"Objects with non-unit scale: {len(non_unit_scale)}",
]
lines.extend([f"  - {n}: scale={s}" for n, s in non_unit_scale])
lines.append(f"Objects with unapplied rotation: {len(unapplied_rotation)}")
lines.extend([f"  - {n}: rotation={r}" for n, r in unapplied_rotation])
lines += [
    "",
    "R15 REFERENCE CHECK",
    f"Recognized standard R15 reference objects: {len(r15_present)}",
]
lines.extend([f"  PRESENT: {n}" for n in r15_present])
lines.extend([f"  MISSING: {n}" for n in r15_missing])
lines += [
    "",
    "MANUAL ACCEPTANCE GATES",
    "- Position belt and rear assembly against the actual R15 waist/torso.",
    "- Fit left and right hip housings without blocking hip joints.",
    "- Verify canisters and blade cassettes do not collide with thighs or hands.",
    "- Verify grips align with standard R15 hand attachments.",
    "- Check shoulder, elbow, wrist, waist, hip, knee, and ankle movement.",
    "- Test scale and attachment offsets on more than one standard R15 avatar.",
    "- Export/import to Roblox Studio and inspect the actual result.",
    "",
    "LIMITATION: this audit reports scene structure only. It does not prove",
    "R15 compatibility, attachment correctness, deformation, or Roblox readiness."
]

report_name = "ODM_Gear_Blockout_Audit.txt"
txt = bpy.data.texts.get(report_name)
if txt is None:
    txt = bpy.data.texts.new(report_name)
else:
    txt.clear()
txt.write("\n".join(lines))
print("\n".join(lines))
