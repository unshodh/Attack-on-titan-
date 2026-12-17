# Uniform Pack 01 — Standard R15-Fitted Model Specification

Status: production requirements and design specification. The current Blender scripts are modeling guides only; finished Roblox-ready uniform models have not yet been delivered.

## Non-negotiable rig requirement

- The playable character must remain the standard Roblox R15 character with its normal body parts, Humanoid, Motor6D joints, and attachments.
- Every uniform must be built and fitted against an actual standard R15 reference avatar imported or recreated from Roblox Studio. The approximate Blender proxy is not an acceptable final fitting target.
- Uniforms must be separate equippable assets. They must never replace, re-rig, or modify the character's skeleton.
- Do not create an R6 version, a custom humanoid skeleton, or a substitute rig.
- The finished uniform should be delivered as a Roblox Studio Model/accessory set that equips onto a standard R15 character. Clothing may use supported Roblox clothing/layered-clothing workflows where appropriate; rigid details should use Accessories with correct R15 attachment points; deforming garment geometry must be properly skinned/weighted to the relevant standard R15 body parts.
- Keep every moving garment section compatible with its corresponding R15 body segment and joints. Do not bridge elbows or knees with rigid geometry that prevents bending.
- Test fit at the target avatar's supported body proportions and scale settings. Document any limits if the design cannot support every body scale combination.

## Required fitting workflow

1. Obtain a real standard R15 reference avatar from Roblox Studio, using the intended body package and scale settings.
2. Bring that reference into Blender with its body-part proportions and joint locations preserved as the fitting source.
3. Model the uniform around that exact reference. Keep the avatar's original body parts and joint layout as the source of truth.
4. Split garment geometry at moving joints where needed; use appropriate skin weights for deforming clothing and proper attachment points for rigid accessories.
5. Export and import into Roblox Studio using a supported clothing/accessory workflow.
6. Equip the uniform on a fresh standard R15 character and test idle, walk, run, jump, crouch/turn if used, and direction changes.
7. Inspect shoulder, elbow, wrist, waist, hip, knee, and ankle intersections. Fix clipping, gaps, floating straps, and deformation before calling the asset complete.
8. Test with multiple players/characters and on supported device classes. Record the tested avatar scale configuration.

## Hard requirements

- Uniform geometry must follow the R15 body parts and remain aligned during standard R15 animations.
- Keep ODM equipment separate from the uniform pack so it can be attached and removed independently.
- Build for multiplayer use and mobile performance; avoid excessive small Parts when a combined mesh is appropriate.
- Do not invent Roblox asset IDs. Uploaded texture, image, mesh, and animation IDs must be recorded only after they exist.
- Keep Blender source files and export settings in GitHub alongside the Roblox-ready files.

## Shared uniform construction

Each uniform set should contain:

1. Jacket or tunic geometry fitted to the R15 torso and upper arms.
2. Trousers fitted to the R15 lower torso/upper legs/lower legs as appropriate.
3. Separate harness straps, belt, and buckles as R15-compatible accessories or fitted geometry.
4. Boots fitted to the R15 feet/lower legs.
5. Regiment insignia as texture/decal details.

Use Roblox classic Shirt/Pants or layered clothing only where they provide the desired fit. Use separate 3D accessory/mesh components for raised harness straps, buckles, belts, boots, and insignia. Choose the implementation per garment section based on correct R15 deformation and reliable equip/unequip behavior.

## Regiment variants

### Survey Corps
- Brown cropped military jacket.
- Light shirt and white trousers.
- Brown leather harness and belt.
- Brown boots.
- Wings of Freedom insignia.

### Garrison
- Garrison-specific jacket and trouser color treatment based on the approved visual reference.
- Garrison regiment insignia.
- Shared harness and boot construction, recolored only where appropriate.

### Military Police
- White and green uniform color treatment based on the approved visual reference.
- Military Police insignia.
- Shared harness and boot construction, adapted to the regiment design.

## Required model deliverables

For each regiment, deliver:

- A Roblox Studio Model or Accessory set that can be inserted into a standard R15 character.
- Source mesh files for any custom geometry.
- Texture maps and material notes for fabric, leather, and metal.
- A preview screenshot from Roblox Studio.
- A short installation/equip guide.
- R15 animation checks and multiplayer test notes.
- A clear status label: blockout, prototype, or tested final.

## Validation checklist

- [ ] Fitted against an actual standard R15 reference avatar, not only the approximate Blender proxy.
- [ ] Tested on a standard R15 rig in Roblox Studio.
- [ ] No custom skeleton, custom joints, or R6 conversion.
- [ ] No visible gaps or clipping at shoulders, waist, hips, knees, or ankles during animation.
- [ ] Harness straps and buckles remain attached during movement.
- [ ] All three variants can be equipped and removed independently.
- [ ] Tested at documented avatar body proportions and scale settings.
- [ ] Performance checked with multiple characters visible.
- [ ] Final Roblox asset IDs recorded after upload.

## Current state

The existing scripts create early visual blockouts and detail guides using approximate proportions. They are not fitted, skinned, or validated Roblox R15 clothing. Do not export or describe them as finished uniform models. The next production step is to use a real standard R15 avatar as the fitting reference, build the actual garment geometry around it, and validate the imported assets in Roblox Studio.
