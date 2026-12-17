# Claude Task: Produce and Submit the First ODM Review Build

## Goal

Run the repository's Blender review pipeline, then replace the proxy fit with a production model fitted to a genuine standard Roblox R15 reference avatar and documented anime references. The pipeline is a starting point, not the finished asset.

## Read first

1. `docs/CLAUDE_START_HERE_ODM.md`
2. `docs/claude-odm-visual-build-instructions.md`
3. `docs/odm-r15-reference-avatar-workflow.md`
4. `docs/ODM_ANIME_REFERENCE_REGISTER.md`
5. `docs/CLAUDE_ODM_BUILD_ACCEPTANCE_CHECKLIST.md`
6. `docs/CLAUDE_ODM_DELIVERY_REPORT_TEMPLATE.md`

## Phase A — Establish a reproducible baseline

From the repository root, run the Blender pipeline:

```bash
blender --background --python blender/odm/build_odm_review.py
```

If the `blender` command is not on PATH, run the same command using the full path to the installed Blender executable. Do not change the script to hide errors.

Expected output locations:

- Editable review scene: `assets/odm/source/AOT_ODM_Review_Prototype.blend`
- Five review renders: `assets/odm/review/`

Inspect the Blender console and output folder. If the pipeline fails, fix the underlying error and rerun it. Do not report success based only on the command being launched.

## Phase B — Replace proxy fit with a real R15 fit

1. Generate a standard R15 rig in Roblox Studio using Rig Builder.
2. Verify the actual body parts and attachments in Studio.
3. Transfer the avatar to Blender using a currently supported Studio workflow.
4. Preserve its original scale and transforms in a dedicated `R15_REFERENCE` collection.
5. Fit all ODM parts against that real reference; do not use the proxy torso/leg blocks as the final fit authority.
6. Check the required poses in the R15 workflow document and record clipping or clearance problems.

If the user has not supplied anime reference images and no approved reference set is available, request or locate permitted references before claiming anime accuracy. Do not substitute the SVG layout diagrams for anime references.

## Phase C — Improve the actual design

Work from silhouette to detail:

1. Match the full-body front/back/side silhouette.
2. Match paired hip mechanism shape, orientation, and relative size.
3. Match the back/waist gas assembly and visible feed routing.
4. Match belt, shoulder, and thigh strap paths.
5. Match blade cassette proportions and blade profile.
6. Match handle, guard, trigger, cable outlets, and small mechanical details.
7. Apply materials only after geometry and placement are close.

Keep geometry editable and components organized in named collections. Separate non-export fit references and presentation objects from production meshes.

## Phase D — Re-render and verify

1. Re-run the five-view review camera script after the production changes.
2. Render the actual Blender scene to `assets/odm/review/`.
3. Add close-ups of both hip mechanisms, gas assembly, blade cassette, and hand grips.
4. Update the anime reference register with the references used and remaining mismatches.
5. Run the geometry QA script and include its report, but do not treat it as visual or R15 certification.

## Phase E — Export and Studio test

Use the repository's FBX export helper only after checking its collection names and export settings against the final scene. Import the exported assets into Roblox Studio and validate on a fresh standard R15 avatar. Record attachment, pose, collision, equip/unequip, and two-client results.

## Commit requirements

Commit all actual deliverables that are appropriate for the repository:

- Editable `.blend` source.
- Roblox-ready exported mesh/accessory files.
- Five actual review renders and detail renders.
- Updated anime reference register.
- Completed delivery report with evidence paths.
- Any fixes to scripts or documentation.

Do not commit temporary files, personal machine paths, credentials, or unlicensed reference images.

## Report back

In your response, provide the commit SHA and direct repository paths for the Blender source, renders, exports, and completed report. State what was actually tested and list anything still incomplete.

**Status rule:** Until the real R15 fit, anime comparison, actual renders, exports, and Studio tests are evidenced, report the work as a prototype or in progress. Never mark it accepted on the user's behalf.
