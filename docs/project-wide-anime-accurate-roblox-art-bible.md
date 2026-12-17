# Project-Wide Anime-Accurate Roblox Art Bible

## Project-wide visual authority
The user-approved human character reference is documented in `docs/USER_APPROVED_R15_CHARACTER_REFERENCE.md`. The user explicitly confirmed their supplied Blender screenshot is the correct character model. All human-character work must match that block-style Roblox body silhouette and proportions. Do not substitute the previously created stylized human designs or realistic humanoid proportions.

## Core Roblox constraints
- Human player characters use standard Roblox R15 body-part structure, Humanoid, Motor6D joints, and animation compatibility.
- Match the approved block-style body proportions and silhouette from the user's screenshot.
- Wearables must fit this body shape and remain separate equippable assets where appropriate.
- No R6 rigs and no unrelated custom human skeletons.
- Titan variants may have distinct anatomy, but preserve project rig constraints where applicable; do not force human clothing/equipment proportions onto Titans.
- Build for third-person multiplayer and Roblox performance.
- Separate visual meshes from simple collision geometry.
- Use modular, reusable assets for buildings and equipment.

## Mandatory human-character fitting standard
Every human asset must be modeled, resized, or rebuilt against the approved character reference before it can be marked ready:
1. Base character: same block-style head, torso, upper/lower arms, hands, upper/lower legs, and feet proportions.
2. Uniforms: jacket, shirt layers, trousers, boots, insignia, belts, harnesses, and regiment variants must fit this body. Avoid clipping and do not change the silhouette.
3. ODM: belt, paired hip housings, gas assembly, blade cassettes, handles, cables, and straps must fit over the uniform on this same body.
4. Other equipment: swords, Thunder Spears, flare pistols, pouches, and accessories must be scaled and positioned for the same hands, waist, and torso.
5. Hair, faces, and heads: preserve the approved block-style head scale and attachment positions; do not use stylized realistic-human heads as substitutes.
6. Animation clearance: clothing and rigid equipment must not bridge or obstruct shoulders, elbows, wrists, hips, knees, or ankles.
7. Verify front, back, left, right, three-quarter, and required movement poses on a genuine standard R15 rig in Roblox Studio.

## Reference-first modeling workflow
For every asset:
1. Identify the exact design reference and required views.
2. For human wearables, use the user-approved character reference as the mandatory fit authority.
3. Record silhouette, proportions, component placement, materials, colors, and distinctive details.
4. Build a greybox/blockout that matches the reference silhouette before adding detail.
5. Compare front/back/side/three-quarter views against the reference.
6. Refine geometry and materials; do not hide proportion errors with extra detail.
7. Fit to the approved R15 avatar or agreed world scale.
8. Export and test in Roblox Studio.
9. Capture actual Blender and Studio review renders.
10. Mark the asset approved only after the acceptance checklist passes.

## Asset-specific accuracy requirements

### Uniforms and humans
- Rebuild or resize all existing human/uniform blockouts to the approved block-style R15 proportions.
- Preserve the recognizable cut, layering, colors, straps, insignia placement, boots, and accessories of each regiment.
- Model clothing to move with R15 joints; do not use rigid pieces that bridge elbows, knees, shoulders, or hips.
- Hairstyles and face details should match selected references while remaining wearable and performant on the approved head/body proportions.

### ODM gear
- Preserve the anime's recognizable waist assembly, paired hip housings, gas canisters, harness routing, blade cassettes, sword handles, and cable/launcher outlets.
- Fit the complete equipment set over the approved character's Survey Corps uniform, not directly to an unrelated proxy torso.
- Use separate components and correct proportions; avoid box-only placeholder geometry.
- Do not label static decorative cables as functional grappling equipment.
- Verify fit and clearance throughout R15 movement.

### Titans and shifters
- Match each Titan type's distinctive silhouette, proportions, facial structure, muscle layout, posture, and surface appearance.
- Keep Pure, Abnormal, Crawler, Intelligent, and shifter forms visually distinct.
- Keep Titan-specific body proportions separate from the approved human character reference.

### Weapons and field equipment
- Match recognizable blade profiles, handles, sheaths, Thunder Spear assemblies, flare pistols, and field equipment.
- Scale hand-held items to the approved R15 hands and body.
- Separate moving/replaceable parts where gameplay needs them.
- Keep visual detail while controlling polygon count and collision complexity.

### Districts, walls, and buildings
- Preserve recognizable walled-city architecture, gate proportions, rooftops, street widths, materials, and district layout.
- Build modular wall, gate, roof, facade, interior, and rubble assets.
- Destruction states should preserve the original structure's design and create believable anime-style breaches.
- World geometry is governed by world scale and gameplay traversal, not the human avatar's wearable fitting rules.

### UI, audio, story, and effects
- UI typography, insignia, menus, sound design, effects, and missions should support the same world and visual language.
- Use original or properly licensed audio; do not assume anime soundtrack rights.
- Keep story content clearly labeled as original or anime-inspired where it is not an adaptation.

## Repository-wide retrofit requirement
Existing proxy and blockout files are starting points only. Audit all existing human, uniform, ODM, and hand-held equipment assets/scripts/docs. Update their dimensions, attachment assumptions, camera framing, review renders, and Studio tests to the approved character proportions. Preserve Titan and environment work where it is not a human-fit dependency. Do not delete useful prototypes; clearly mark superseded proxy fit geometry and prevent it from being treated as final.

## Approval checklist (required for every asset)
- [ ] Exact reference source/view recorded.
- [ ] Human asset matches user-approved block-style R15 proportions.
- [ ] Silhouette and proportions reviewed before detail pass.
- [ ] Front/back/side/three-quarter comparisons captured.
- [ ] Distinctive anime components present and correctly placed.
- [ ] Materials and colors reviewed.
- [ ] Standard R15 fit/skeleton constraints respected.
- [ ] Movement and clipping checks completed.
- [ ] Roblox collision/performance checked.
- [ ] Actual Blender source and export saved.
- [ ] Roblox Studio import and movement test completed.
- [ ] Reviewer approval recorded.

## Status language
Use only these labels:
- **Reference brief:** requirements documented, no geometry claimed.
- **Blockout:** rough geometry exists, not approved.
- **Refinement:** geometry/material work in progress.
- **Studio test:** imported and being tested.
- **Approved:** acceptance checklist has evidence and reviewer approval.

Never claim a model is built, anime-accurate, R15-compatible, or Studio-ready based only on a written specification or unexecuted generator script.
