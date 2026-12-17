# Uniform Pack 01 — R15 Model Specification

Status: design specification; 3D meshes and Roblox-ready models are not yet delivered.

## Hard requirements

- All wearer characters use the standard Roblox R15 rig and standard R15 body-part/joint layout.
- Uniforms are separate equippable assets; they must not replace, re-rig, or deform the character skeleton.
- Uniform geometry must follow the R15 body parts and remain aligned during standard R15 idle, walk, run, jump, and turn animations.
- Keep ODM equipment separate from the uniform pack so it can be attached and removed independently.
- Build for multiplayer use and mobile performance; avoid excessive small Parts when a combined mesh is appropriate.
- Do not invent Roblox asset IDs. Uploaded texture, image, mesh, and animation IDs must be recorded only after they exist.

## Shared uniform construction

Each uniform set should contain:

1. Jacket or tunic geometry fitted to the R15 torso and upper arms.
2. Trousers fitted to the R15 lower torso/upper legs/lower legs as appropriate.
3. Separate harness straps, belt, and buckles as R15-compatible accessories or fitted geometry.
4. Boots fitted to the R15 feet/lower legs.
5. Regiment insignia as texture/decal details.

Use Roblox classic Shirt/Pants or layered clothing only where they provide the desired fit. Use separate 3D accessory/mesh components for raised harness straps, buckles, belts, boots, and insignia. Do not use a custom humanoid rig.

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

## Validation checklist

- [ ] Tested on a standard R15 rig in Roblox Studio.
- [ ] No custom skeleton, custom joints, or R6 conversion.
- [ ] No visible gaps at shoulders, waist, hips, knees, or ankles during animation.
- [ ] Harness straps and buckles remain attached during movement.
- [ ] All three variants can be equipped and removed independently.
- [ ] Performance checked with multiple characters visible.
- [ ] Final Roblox asset IDs recorded after upload.

## Current state

This document records the agreed scope and model constraints. It is not a claim that the finished 3D uniform models have already been created. The next production step is to build and test the actual geometry in Blender or Roblox Studio, then commit the source and Roblox-ready deliverables here.