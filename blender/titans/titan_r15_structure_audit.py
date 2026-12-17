"""
Titan R15 hierarchy and scale audit.

Run in Blender after opening the Titan family blockout scene. This is a
read-only structural audit. It reports expected R15-style part names and
checks that Titan meshes are kept as separate objects. It does not create
Humanoids, Motor6Ds, skin weights, animations, or Roblox-ready rigs.
"""

import bpy

EXPECTED = (
    "HumanoidRootPart", "LowerTorso", "UpperTorso", "Head",
    "LeftUpperArm", "LeftLowerArm", "LeftHand",
    "RightUpperArm", "RightLowerArm", "RightHand",
    "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
    "RightUpperLeg", "RightLowerLeg", "RightFoot",
)

objects = {o.name: o for o in bpy.context.scene.objects}
present = [n for n in EXPECTED if n in objects]
missing = [n for n in EXPECTED if n not in objects]
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]

lines = [
    "TITAN R15 STRUCTURE AUDIT",
    f"Scene: {bpy.context.scene.name}",
    f"Mesh objects: {len(meshes)}",
    f"Expected standard R15-named parts found: {len(present)}/{len(EXPECTED)}",
    "",
    "FOUND",
]
lines.extend("- " + n for n in present)
lines += ["", "MISSING"]
lines.extend("- " + n for n in missing)
lines += [
    "",
    "REQUIRED BEFORE ROBLOX INTEGRATION",
    "- Build the actual standard R15 hierarchy and preserve standard joint names.",
    "- Add a Humanoid and Motor6D joints in Roblox Studio or a verified rig pipeline.",
    "- Keep Titan proportions as mesh/part geometry around the standard R15 skeleton.",
    "- Skin and weight deforming meshes to the matching R15 bones.",
    "- Keep face, hair, teeth, and surface details separate where practical.",
    "- Verify every joint through full movement poses and multiplayer replication.",
    "",
    "This audit only checks Blender object names in the active scene.",
    "It does not prove a valid R15 rig or Roblox compatibility."
]
name = "Titan_R15_Structure_Audit.txt"
txt = bpy.data.texts.get(name) or bpy.data.texts.new(name)
txt.clear()
txt.write("\n".join(lines))
print("\n".join(lines))
