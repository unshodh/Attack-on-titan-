# Titan Family — R15 Segment Blockouts

## Included model studies
The Blender generator creates four static silhouettes:
1. **Pure Titan** — broad, upright base anatomy.
2. **Abnormal Titan** — taller, longer-limbed proportions.
3. **Crawling Titan** — low horizontal body layout with reaching arms.
4. **Intelligent Titan / shifter base form** — more balanced humanoid proportions.

Each figure is assembled from separate objects named after the standard R15 body-part family (UpperTorso, LowerTorso, Head, UpperArm, LowerArm, Hand, UpperLeg, LowerLeg, and Foot). This naming is a modeling aid only; it does not create a real R15 rig.

## Run
1. Open Blender and select the Scripting workspace.
2. Open `blender/titans/titan_family_r15_blockouts.py`.
3. Run the script.
4. Save the scene as `AOT_Titan_Family_R15_Blockouts.blend`.
5. Inspect each collection separately and render the presentation camera.

## Status: static visual blockouts
These are not final Titan meshes or Roblox-ready character models. The script does not create:
- Roblox Humanoids, Motor6D joints, attachments, or skin weights.
- A validated standard R15 skeleton or animation controller.
- Titan AI, pathfinding, attacks, damage, ragdoll, or multiplayer replication.
- Final sculpted anatomy, UVs, texture maps, or optimized LODs.

## Required production conversion
- Preserve a standard Roblox R15 skeleton and its expected joints/body-part hierarchy.
- Build and skin custom Titan body geometry to the standard R15 parts; do not replace the skeleton with a custom one.
- Keep joints clear and deformation clean at shoulders, elbows, wrists, waist, hips, knees, and ankles.
- Test all body proportions and scaling in Roblox Studio.
- Check collision geometry, part count, texture memory, and network performance.
- Keep Titan variants as separate models/configurations so gameplay can choose them later.

## Animation hold
No animation work is included in this milestone. Rig validation and model construction come first; animation work is intentionally deferred until the model set is complete, as requested.
