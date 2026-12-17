# ODM Gear Build Acceptance Checklist

This checklist is the required review gate for the first production ODM gear asset. It is intended for the Blender build in this repository and the Roblox Studio import test. A checked box must correspond to an actual file, render, or observed test result; do not check items based on intention.

## 1. Reference and design lock

- [ ] Gather clear anime reference images for front, back, both sides, and three-quarter views.
- [ ] Record which reference image supports each major silhouette and component decision.
- [ ] Compare the model silhouette against the references before adding small details.
- [ ] Keep the anime's recognizable layout: paired hip mechanisms, gas supply on the back/waist assembly, belt and harness routing, blade storage, and hand grips.
- [ ] Do not treat the repository's SVG build guides as anime reference images. They are layout schematics only.

## 2. Blender scene and model structure

- [ ] Save the editable Blender project as an actual `.blend` file in the repository's agreed asset location.
- [ ] Use clearly named collections for belt/harness, left and right hip mechanisms, gas cylinders and plumbing, blade cassettes, blades, grips, guards, and cables/guides.
- [ ] Use descriptive object names; avoid generic names such as Cube.001 for final components.
- [ ] Apply and document scale, orientation, and unit conventions before export.
- [ ] Add suitable materials and inspect them under neutral lighting.
- [ ] Remove temporary guides from the export set while retaining useful non-export review guides in a separate collection.

## 3. R15 fit

- [ ] Use a genuine standard Roblox R15 reference avatar, not a custom-proportioned mannequin as the only fit reference.
- [ ] Confirm belt and hip equipment fit the LowerTorso and do not obstruct hip joints.
- [ ] Confirm back equipment fits the UpperTorso and clears shoulders and neck.
- [ ] Confirm grips align with the hands without replacing or breaking standard R15 joints.
- [ ] Check left/right symmetry where the anime design calls for it; document intentional asymmetry.
- [ ] Review idle, walk, run, jump, crouch, torso rotation, and arm/leg range of motion for clipping.
- [ ] Preserve standard R15 body parts, Motor6Ds, and animation compatibility.

## 4. Review renders and evidence

- [ ] Render front, back, left, right, and three-quarter views from the actual Blender scene.
- [ ] Include at least one full-body R15 fit render and close-ups of the hip mechanisms, gas system, blade storage, and grips.
- [ ] Save renders under the project review-render folder and commit them.
- [ ] Include a short comparison note identifying any remaining differences from the references.
- [ ] Do not use concept art, generated mockups, or the SVG schematics as proof that the Blender model is complete.

## 5. Export and Roblox Studio validation

- [ ] Export the intended mesh components using the repository export workflow.
- [ ] Record exported filenames, scale, forward axis, and any import settings.
- [ ] Import into Roblox Studio and assemble the equipment on a standard R15 avatar.
- [ ] Verify each attachment's position and orientation on the actual R15 rig.
- [ ] Check collision, mass, anchoring, and accessory/handle structure.
- [ ] Test on at least two clients for consistent appearance and equip/unequip behavior.
- [ ] Record any failures and fix them before calling the asset accepted.

## 6. Handoff and status

- [ ] Commit the `.blend` source, exported files, review renders, and updated build notes.
- [ ] Update the asset manifest with real paths and status.
- [ ] State clearly what is complete, what is still a prototype, and what has not been tested.
- [ ] Do not begin the next asset category until the user has reviewed the ODM evidence and accepted the model.

## Acceptance rule

The ODM gear is **not production-ready** until the editable Blender source, actual review renders, exported assets, and R15 Roblox Studio validation evidence are all present. A passing geometry script or attachment audit is useful evidence, but neither proves anime accuracy, visual fit, or animation clearance.
