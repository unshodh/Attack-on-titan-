# Claude Build Instructions — Anime-Accurate ODM Gear

**Build the actual asset, not another written plan or blockout.** Use the Blender project and scripts already in this repository as starting material only. Create a new, clearly named production scene and preserve earlier prototypes.

## Read these first

1. `docs/project-wide-anime-accurate-roblox-art-bible.md`
2. `docs/odm-anime-accurate-roblox-redesign.md`
3. `docs/odm-r15-reference-avatar-workflow.md`
4. `docs/odm-fbx-export-preparation.md`

## Visual guides

### Front view
![ODM front construction layout](../assets/reference/odm-front-build-guide.svg)

### Rear view
![ODM rear construction layout](../assets/reference/odm-back-build-guide.svg)

These are placement schematics, not final design references. Use approved Attack on Titan anime reference images to establish the exact silhouette, proportions, panel shapes, straps, hardware, and details. Do not copy the schematic's simplified shapes as finished geometry.

## Required build order

1. **Reference and scale:** import a genuine standard Roblox R15 reference avatar. Preserve its proportions and transforms. Keep it in a separate `R15_REFERENCE` collection.
2. **Waist harness:** build the belt, buckle, front/rear straps, side connectors, and leg straps around the reference avatar.
3. **Hip mechanisms:** build left and right assemblies as separate detailed meshes. Match the anime silhouette and make the pair symmetrical where the source design is symmetrical.
4. **Gas system:** build the canisters, collars, valves, caps, feed pipes, and attachment hardware. Match the source design; do not invent extra tanks.
5. **Blade system:** build the blade cassettes, rails, release details, grips, guards, triggers, and replaceable blades as distinct named objects.
6. **Cable / grappling details:** model visible cable guides and fittings as separate objects. Keep the geometry exportable and document any curves that require conversion to mesh for FBX.
7. **Materials:** use realistic Roblox-ready metal, leather, painted steel, and fabric materials. Keep material IDs organized and textures optimized.
8. **Fit review:** check neutral, arms raised, arms spread, torso twist, hip flexion, knee bend, crouch, run, and jump poses.
9. **Export:** export separate logical accessory groups with correct scale/orientation and named Handle attachments. Do not export the reference avatar as ODM equipment.

## Required Blender collections

- `R15_REFERENCE`
- `ODM_BELT`
- `ODM_HIP_LEFT`
- `ODM_HIP_RIGHT`
- `ODM_GAS_SYSTEM`
- `ODM_BLADE_CASSETTES`
- `ODM_HAND_CONTROLS`
- `ODM_CABLE_DETAILS`

Use clear object names. Avoid joining the entire gear into one mesh; preserve logical components for Studio assembly and adjustment.

## Required review images

Render the actual model—not the diagrams—against the R15 reference:
- Front
- Back
- Left side
- Right side
- Three-quarter
- Close-up of hip mechanism
- Close-up of gas system and blade release

Use neutral lighting and a plain background. Include at least one image showing the full avatar with the equipment.

## Required deliverables

Commit to this repository:
- Editable `.blend` project
- Exported mesh files grouped by accessory
- Actual review renders
- A short build note listing dimensions, scale, materials, attachment names, and any known issues
- R15 pose review results

## Non-negotiable acceptance rules

- Anime accuracy is judged against the approved anime references, not against these simplified diagrams.
- Standard R15 human rig compatibility is mandatory.
- Do not replace the R15 rig with a custom skeleton.
- Do not claim completion based on scripts, blockouts, or these diagrams.
- Do not invent reference images or pretend a render exists if Blender has not produced it.
- If a required anime reference is unavailable, report exactly which view/detail is missing rather than guessing.
- Do not move to gameplay scripting until the model has been reviewed and accepted.
