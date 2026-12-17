# Claude Task: Build the User-Approved R15 Character, Survey Corps Uniform, and ODM Review Model

## Mandatory approved character reference

Read `docs/USER_APPROVED_R15_CHARACTER_REFERENCE.md`. The user explicitly approved the block-style Roblox character shown in their Blender screenshot. Match its visible body shape and proportions. Do not use the earlier stylized human models or realistic humanoid proportions.

Preserve standard R15 body-part/joint compatibility for the in-game character and verify it in Roblox Studio. The screenshot is the visual body reference; it is not by itself proof of a Studio rig test.

## Goal

Build the character presentation in the correct order: the approved block-style R15 character, then its Survey Corps uniform, then the user's referenced ODM gear fitted over the uniform. Deliver actual Blender source, Roblox-ready exports, and real renders.

## Read first

1. `docs/USER_APPROVED_R15_CHARACTER_REFERENCE.md`
2. `docs/CLAUDE_START_HERE_ODM.md`
3. `docs/claude-odm-visual-build-instructions.md`
4. `docs/odm-r15-reference-avatar-workflow.md`
5. `docs/ODM_ANIME_REFERENCE_REGISTER.md`
6. `docs/CLAUDE_ODM_BUILD_ACCEPTANCE_CHECKLIST.md`
7. `docs/CLAUDE_ODM_DELIVERY_REPORT_TEMPLATE.md`

## Phase A — Establish a reproducible baseline

Run the repository's Blender review pipeline:

```bash
blender --background --python blender/odm/build_odm_review.py
```

If Blender is not on PATH, use the full path to the installed Blender executable. Fix errors and rerun; do not report success merely because the command launched.

## Phase B — Build the correct character and uniform

1. Recreate or import the user-approved block-style character proportions from the supplied screenshot.
2. Preserve standard Roblox R15 body-part and joint compatibility for the in-game rig.
3. Build the Survey Corps uniform for this exact body shape: jacket, shirt layers, trousers, boots, insignia, belts, and harness straps.
4. Render front and back views of the uniformed character before adding ODM gear.
5. Validate articulation and clothing clearance at shoulders, elbows, wrists, hips, knees, and ankles.

## Phase C — Fit the user's ODM design over the uniform

1. Fit the belt and harness over the uniform.
2. Add the paired mechanical hip housings.
3. Add the rear gas canisters and feed routing.
4. Add blade cassettes and release system.
5. Add hand controls, grips, cable outlets, and visible cable fittings.
6. Match the user's supplied ODM reference image's recognizable silhouette and component arrangement; use anime references for detail and proportion checks.
7. Keep moving components and wearable components organized in named collections.

Do not use the earlier generic proxy character as the final fit authority.

## Phase D — Render and verify

Render actual Blender output showing:
- Uniform-only front and back.
- Full ODM-equipped character: front, back, left, right, and three-quarter.
- Close-ups of paired hip mechanisms, gas assembly, blade cassette, and hand grips.

Save renders in `assets/odm/review/` using the filenames in that folder's README. Run geometry QA, but do not treat it as proof of anime accuracy or R15 fit.

## Phase E — Export and Studio test

Export the character wearables and equipment. Import them into Roblox Studio and validate on the corresponding standard R15 rig. Record attachment alignment, movement poses, clipping, equip/unequip, and two-client behavior.

## Commit requirements

Commit the editable Blender source, Roblox-ready exports, actual renders, updated reference register, and a delivery report with evidence paths and unresolved issues. Do not commit temporary files, personal machine paths, credentials, or unlicensed reference images.

## Report back

Provide the commit SHA and direct repository paths for source, renders, exports, and report. State exactly what was tested and what remains incomplete.

**Status rule:** Until actual model files, renders, exports, and Studio test evidence are committed, label the work as a prototype or in progress. Never claim completion based on documentation or unexecuted scripts.
