# Survey Corps Material and Insignia Detail Pass

## Run order
Run these scripts in one Blender scene:
1. `survey_corps_r15_blockout.py`
2. `survey_corps_detail_pass.py`
3. `survey_corps_trousers_boots_guides.py`
4. `survey_corps_material_insignia_pass.py`

## What this pass adds
- Brown twill, ivory cotton, warm-white trouser, dark leather, and aged-metal material presets.
- Name-based material assignment to matching mesh objects.
- A separate back emblem base and simplified feather geometry as a Wings-of-Freedom-inspired insignia guide.
- A text report listing objects that received material assignments.

## Important placement note
The insignia is placed at approximate proxy coordinates for the earlier blockout scene. It must be repositioned and resized after the actual standard R15 reference avatar and fitted jacket are imported. Treat it as guide geometry, not a finished uniform decal.

## Status
**Material and insignia blockout pass.** It does not create final PBR texture maps, garment UVs, skin weights, Roblox accessories, or verified R15 fit. Keep the insignia and material details separate so they can be refined or replaced without changing the R15 skeleton.

## Quality gate
Before calling the Survey Corps uniform complete, inspect the actual R15 avatar from front/back/side, verify jacket and trouser deformation, check every joint through movement poses, and test the imported assets in Roblox Studio. Animation production remains deferred until all model families are complete.
