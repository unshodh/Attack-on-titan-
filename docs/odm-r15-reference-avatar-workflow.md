# ODM R15 Reference Avatar Workflow

## Purpose

Use a real Roblox-generated R15 avatar as the fit reference for the ODM model. A generic Blender mannequin is useful for proportion blockouts, but it is not proof of Roblox attachment compatibility.

## 1. Generate the reference in Roblox Studio

1. Open the project in Roblox Studio.
2. Insert a standard R15 rig using **Avatar > Rig Builder**.
3. Keep the rig at its intended game scale. Do not resize individual body parts.
4. Confirm the rig contains the standard R15 body parts:
   - LowerTorso
   - UpperTorso
   - LeftHand and RightHand
   - LeftUpperLeg, LeftLowerLeg, LeftFoot
   - RightUpperLeg, RightLowerLeg, RightFoot
5. Inspect the actual body attachments in Explorer. For the current ODM layout, verify:
   - LowerTorso: WaistCenterAttachment, LeftHipAttachment, RightHipAttachment
   - UpperTorso: BodyBackAttachment
   - LeftHand: LeftGripAttachment
   - RightHand: RightGripAttachment
6. If an attachment is absent on the selected avatar/package, do not invent a replacement offset. Record the avatar/package and resolve the intended attachment before modeling against it.

## 2. Export the reference for Blender

1. Export or otherwise transfer the R15 rig from Studio using a workflow supported by the current Studio version.
2. Preserve the rig's original scale and relative body-part transforms.
3. Import the reference into a dedicated Blender scene or collection named `R15_REFERENCE`.
4. Keep the reference separate from production geometry. Do not apply transforms to the reference body parts.
5. Save the reference scene as a separate working file before adding ODM geometry.

The exact export menu and supported formats can change between Studio versions. Confirm the exported file opens correctly before treating it as the source of truth.

## 3. Model and fit ODM against the reference

- Position the belt around the waist without burying the buckle or intersecting the torso.
- Position the paired hip mechanisms symmetrically and leave clearance for hip rotation.
- Keep gas canisters and feed details clear of the upper arm and torso swing.
- Position grips at the hands only if the intended gameplay animation actually keeps the handles there; otherwise model them as separate hand-held equipment.
- Keep blade cassettes clear of thigh movement and knee flexion.
- Keep all production meshes in their own named collections, separate from the reference avatar.
- Use the actual R15 proportions as the fit authority; anime reference images remain the visual-design authority.

## 4. Required review poses

Review the complete equipment set against the same R15 reference in:

1. Neutral standing pose.
2. Arms raised forward.
3. Arms spread sideways.
4. Torso rotated left and right.
5. Hip flexion and knee bend.
6. Deep crouch.
7. Running pose.
8. Jump/fall pose.

Inspect front, back, both sides, and three-quarter views. Look for clipping, floating straps, asymmetry, blocked joints, and silhouette drift from the anime reference.

## 5. Roblox Studio acceptance

After export and import, test on a fresh standard R15 rig in Studio:

- Each Accessory Handle contains the expected named Attachment.
- The Handle attachment aligns with the intended body attachment.
- Handles are unanchored and non-collidable.
- No imported scripts are embedded in the asset.
- The equipment remains stable during idle, walk, run, jump, crouch, and torso/limb movement.
- Test with two clients to confirm all players see the same equipped set.

The repository's `AOT_ODMFitAudit` can check structural attachment alignment. It cannot judge visual clipping, anime accuracy, or animation clearance; those require the pose review above.

## Completion evidence

Do not mark the ODM model complete until the repository contains:

- The editable Blender project.
- Exported mesh/accessory files.
- Front, back, left, right, and three-quarter renders.
- Screenshots or notes from the R15 pose review.
- Roblox Studio import and two-client test results.

A written workflow or passing structural audit is not evidence that the actual model has been built.
