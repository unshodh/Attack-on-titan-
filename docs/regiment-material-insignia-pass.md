# Garrison and Military Police Material / Insignia Pass

## Run
1. Generate the three-regiment uniform blockout scene.
2. Run `blender/uniforms/regiment_material_insignia_pass.py` in that same scene.
3. Inspect the new collections `Garrison_Insignia_Guides` and `Military_Police_Insignia_Guides`.
4. Reposition patch geometry against the real standard R15 reference avatar and fitted jackets.

## Included
- Garrison muted burgundy cloth and red patch guide.
- Military Police pale cloth and dark green patch guide.
- Shared dark leather material preset for harness, straps, belts, and boots.
- Separate simplified emblem geometry that can be replaced with final insignia decals or meshes.

## Status
**Visual material and patch guides only.** The script does not guarantee it has matched every generated uniform object name, does not create final textures, and does not validate clothing fit. Patch positions are approximate scene coordinates.

## Completion requirements
Use a real standard Roblox R15 reference avatar. Preserve all standard R15 body parts and joints. Check jacket and trouser deformation at every joint, then import into Roblox Studio and test on multiple avatar proportions. Animation production remains deferred until the model set is complete.
