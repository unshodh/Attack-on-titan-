# ODM FBX Export Preparation

## Run
1. Open the reviewed ODM Blender scene.
2. Run the geometry QA script and resolve errors.
3. Save a copy of the .blend file before exporting.
4. Run `blender/odm/odm_gear_fbx_export.py`.
5. Find the FBX files and `odm_export_manifest.json` in the scene-relative `exports/odm_fbx/` folder.

## Export behavior
The helper exports mesh objects from each named collection as a separate FBX. It restores the prior Blender selection after export. It does not apply destructive mesh edits to the source scene.

## Important limitations
- It exports only mesh objects. Cable guide curves are listed as omitted; they need a deliberate conversion/rebuild decision.
- It does not create Roblox Accessories, set R15 attachments, rig equipment, or validate scale/fit.
- It does not guarantee correct pivots or orientation for every Roblox import workflow.
- Inspect every FBX in a clean test scene and import into Roblox Studio before use.
- Do not export the fit-guide mannequin as wearable gear.
- Keep the .blend source and export manifest with the review renders.
