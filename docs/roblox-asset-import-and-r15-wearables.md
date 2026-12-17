# Roblox Asset Import and R15 Wearable Pipeline

## Purpose
A repeatable process for moving finished Blender assets into Roblox Studio without replacing the standard R15 avatar skeleton.

## Before export from Blender
- Apply object transforms where appropriate; verify scale and origin/pivot.
- Separate wearable items and rigid props into logical objects.
- Keep deforming garment meshes separate from rigid buckles, canisters, blades, and decorative hardware.
- Fit deforming garments to a genuine R15 reference avatar and author suitable skin weights.
- Name source files and objects consistently; include asset family and variant.
- Check normals, topology, UVs, material slots, texture resolution, and polygon budgets.
- Keep editable Blender source files; export delivery meshes separately.

## Roblox Studio import
1. Open Asset Manager / 3D Importer.
2. Import exported mesh files and inspect the preview.
3. Confirm scale, orientation, pivots, mesh separation, and material/texture assignment.
4. Create Models for grouped equipment and props.
5. For rigid wearable parts, create Accessories with a BasePart named Handle and the correct R15 Attachment inside the Handle.
6. Match the attachment name and position from the standard R15 body part. Do not create a custom skeleton.
7. For deforming clothing, use Roblox's supported layered clothing workflow where appropriate; validate cage/deformation behavior.
8. Set collision deliberately. Most decorative wearable parts should not obstruct movement.
9. Test on multiple standard R15 body proportions and in motion.

## Equipment placement guidance
- ODM belt/housings: align to waist/hip area and ensure they do not block torso/leg movement.
- Sword grips and blade cassettes: keep as separate accessories/props where possible; check hand pose and clearance.
- Pouches and straps: use suitable attachment points or properly authored clothing geometry; do not rigidly bridge elbow/knee joints.
- Titan models: keep as NPC Models with their own tested Humanoid/R15 hierarchy; do not use player accessories as a substitute for a Titan rig.

## Validation
Use roblox/ServerScriptService/AOT_WearableAssetValidator.lua as a ModuleScript. It checks Accessory, Handle, unanchored/collision review, and expected attachment presence. It is a structural check only; it does not prove fit, position, deformation, or replication.

## Multiplayer test
- Equip/unequip repeatedly.
- Test respawn and character replacement.
- Test two or more clients simultaneously.
- Confirm server-owned equipment state and no duplicate accessories after respawn.
- Check latency, collision, camera clipping, and mobile performance.

## Current project status
Current Blender scripts create blockouts and guide geometry. Do not mark an item production-ready until it has been fitted to a real R15 avatar, imported, and tested in Studio.
