# Standard R15 Uniform Fit Audit

## Purpose
This Blender utility is the next uniform-production checkpoint. It inventories the expected standard R15 body-part names and prints world-space bounds for the reference avatar and detected uniform objects.

## Workflow
1. Import a genuine standard Roblox R15 reference avatar into Blender.
2. Keep its body-part object names intact (for example `UpperTorso`, `LowerTorso`, `LeftUpperArm`, `RightLowerLeg`).
3. Import or generate the uniform pieces into the same scene.
4. Run `blender/uniforms/r15_uniform_fit_audit.py`.
5. Open the Blender Text Editor datablock `AOT_R15_Uniform_Fit_Audit.txt` or read the console output.
6. Resolve missing reference parts and inspect garment bounds against the actual avatar.

## What it checks
- Presence of the expected standard R15 body-part object names.
- World-space bounds for each found reference body part.
- World-space bounds for objects whose names indicate uniform components.

## What it does not check
This is not an automatic clothing fit test. It does not validate the avatar source, calculate skin weights, test Motor6D movement, verify attachment compatibility, or prove the uniform is Roblox-ready.

## Acceptance checklist
- [ ] Reference avatar is a genuine standard Roblox R15 character.
- [ ] Standard R15 body parts and joints remain unchanged.
- [ ] Jacket, shirt, trousers, boots, harness, and insignia are separate usable assets where appropriate.
- [ ] No rigid geometry bridges elbows or knees in a way that blocks bending.
- [ ] Shoulder, elbow, wrist, waist, hip, knee, and ankle clearances are checked.
- [ ] Idle, walk, run, jump, turn, and any intended crouch poses are tested.
- [ ] Roblox Studio import and multiplayer equip tests are complete.

**Status:** validation utility committed; no finished or tested uniform asset is claimed by this script.
