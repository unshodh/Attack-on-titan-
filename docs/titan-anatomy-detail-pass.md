# Titan Anatomy Detail Pass

## Purpose
This optional second Blender pass adds separate sculpting-guide forms to the Titan family blockout scene. It provides raised muscle masses, neck tendons, pectorals, abdominal groups, obliques, limb volume guides, and simple hair silhouettes.

## Run order
1. Run `blender/titans/titan_family_r15_blockouts.py`.
2. Without clearing or replacing the scene, run `blender/titans/titan_anatomy_detail_pass.py`.
3. Save the result as `AOT_Titan_Family_R15_Detail_Blockout.blend`.

## Status
**Static detail guides only.** These forms are separate Blender objects and are not sculpted/retopologized final meshes. They are not weighted to a standard R15 skeleton and are not ready for Roblox export. The crawling Titan receives additional shoulder, forearm, thigh, and calf volume guides.

## Next model-quality pass
- Replace primitive guides with cohesive sculpted anatomy.
- Retopologize and UV unwrap production meshes.
- Bake or author texture maps and material masks.
- Skin the final meshes to the standard R15 body-part hierarchy without replacing the R15 skeleton.
- Validate joints and body-scale limits in Roblox Studio.
- Keep animation work deferred until the complete model set is ready.
