# Project-Wide Anime-Accurate Roblox Art Bible

## Project rule
All visual assets must be modeled from the Attack on Titan anime's recognizable designs and proportions, then adapted to Roblox technical constraints. Do not replace distinctive anime equipment, uniforms, Titans, architecture, weapons, or props with generic fantasy/sci-fi substitutes.

The goal is not a loose inspiration pass. Every asset must have a reference-backed design review before it is approved.

## Roblox constraints
- Human player characters use the standard Roblox R15 rig.
- Preserve the standard R15 body parts, Humanoid, Motor6D joints, and animation compatibility.
- Wearables must fit the standard R15 avatar and remain separate equippable assets where appropriate.
- Titan variants must use the project's agreed R15 skeleton requirement where applicable; do not silently introduce a custom skeleton.
- Build for third-person multiplayer and Roblox performance.
- Separate visual meshes from simple collision geometry.
- Use modular, reusable assets for buildings and equipment.

## Reference-first modeling workflow
For every asset:
1. Identify the exact anime reference design and the view(s) needed.
2. Record silhouette, proportions, component placement, materials, colors, and distinctive details.
3. Build a greybox/blockout that matches the reference silhouette before adding detail.
4. Compare front, back, side, and three-quarter views against the reference.
5. Refine geometry and materials; do not hide proportion errors with extra detail.
6. Fit to the standard R15 avatar or agreed world scale.
7. Export and test in Roblox Studio.
8. Capture actual Blender and Studio review renders.
9. Mark the asset approved only after the acceptance checklist passes.

## Asset-specific accuracy requirements

### Uniforms and humans
- Preserve the recognizable cut, layering, colors, straps, insignia placement, boots, and accessories of each regiment.
- Model clothing to move with R15 joints; do not use rigid pieces that bridge elbows, knees, shoulders, or hips.
- Hairstyles and face details should match the selected character/archetype references while remaining performant and wearable.

### ODM gear
- Preserve the anime's recognizable waist assembly, paired hip housings, gas canisters, harness routing, blade cassettes, sword handles, and cable/launcher outlets.
- Use separate components and correct proportions; avoid box-only placeholder geometry.
- Do not label static decorative cables as functional grappling equipment.
- Verify fit and clearance throughout R15 movement.

### Titans and shifters
- Match each Titan type's distinctive silhouette, proportions, facial structure, muscle layout, posture, and surface appearance.
- Keep Pure, Abnormal, Crawler, Intelligent, and shifter forms visually distinct.
- Preserve the agreed rig constraints and verify deformations before animation.

### Weapons and field equipment
- Match recognizable blade profiles, handles, sheaths, Thunder Spear assemblies, flare pistols, and field equipment.
- Separate moving/replaceable parts where gameplay needs them.
- Keep visual detail while controlling polygon count and collision complexity.

### Districts, walls, and buildings
- Use the anime's recognizable walled-city architecture, gate proportions, rooftops, street widths, materials, and district layout.
- Build modular wall, gate, roof, facade, interior, and rubble assets.
- Destruction states should preserve the original structure's design and create believable anime-style breaches.

### UI, audio, story, and effects
- UI typography, insignia, menus, sound design, effects, and missions should support the same world and visual language.
- Use original or properly licensed audio; do not assume anime soundtrack rights.
- Keep story content clearly labeled as original or anime-inspired where it is not an adaptation.

## Approval checklist (required for every asset)
- [ ] Exact reference source/view recorded.
- [ ] Silhouette and proportions reviewed before detail pass.
- [ ] Front/back/side/three-quarter comparisons captured.
- [ ] Distinctive anime components present and correctly placed.
- [ ] Materials and colors reviewed.
- [ ] Standard R15 fit/skeleton constraints respected.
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
