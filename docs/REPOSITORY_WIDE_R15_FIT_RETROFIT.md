# Repository-Wide R15 Fit Retrofit

## User requirement
The user asked that the entire repository be corrected so every relevant asset fits the exact block-style Roblox character shown in their supplied Blender screenshot. The user explicitly confirmed that screenshot is the correct model.

The authoritative visual and technical rules are:
- `docs/USER_APPROVED_R15_CHARACTER_REFERENCE.md`
- `docs/project-wide-anime-accurate-roblox-art-bible.md`

## Scope
Audit and retrofit every human-character dependency in the repository:
- Base human character and reference proportions.
- Survey Corps, Garrison, and Military Police uniforms.
- ODM harness, paired housings, canisters, blade cassettes, handles, and cable fittings.
- Swords, blades, Thunder Spears, flare pistols, pouches, and all hand-held/wearable equipment.
- Hair, faces, heads, and accessories that attach to the human avatar.
- Blender generators, fit proxies, camera setups, QA scripts, export scripts, Roblox attachment layouts, import audits, and documentation.

Titan models and maps/buildings are not required to copy the human avatar proportions. Preserve their separate design requirements, but ensure any human-scale reference characters, doors, stairs, props, and traversal clearances remain coherent with the approved avatar scale.

## Required retrofit process
1. Inventory all relevant source files and classify each as current, proxy, superseded, or unrelated.
2. Identify every hard-coded human dimension, body-part assumption, attachment offset, fit proxy, camera target, export transform, and QA tolerance.
3. Establish one documented scale convention from the approved R15 reference rig. Do not guess scale from the screenshot alone; obtain/verify a real standard R15 rig in Studio.
4. Replace generic torso/leg proxy fitting with the approved block-style R15 body proportions.
5. Rebuild/resize all uniforms and wearables against that body. Uniform first, ODM over uniform.
6. Resize hand-held weapons and accessories to the approved hands and body.
7. Update attachment names/positions and Roblox import scripts only after validating actual R15 attachment locations in Studio.
8. Update camera and render scripts so gallery images show the approved character, not earlier stylized or generic proxies.
9. Re-run geometry QA, then perform actual Roblox Studio fit, pose, equip/unequip, and multiplayer tests.
10. Preserve old prototypes for history, but label them superseded/proxy and make sure no production task treats them as approved fit assets.

## Deliverables
- A retrofit inventory with file paths and status.
- Updated Blender source generators and reusable fit reference.
- Updated uniform and equipment meshes/accessories.
- Updated Roblox attachment/import/fit validation scripts.
- Actual Blender renders showing uniform-only and full equipment on the approved character.
- Roblox Studio test evidence and an unresolved-issues list.
- A commit report listing exactly what changed and what was actually tested.

## Acceptance criteria
- No human asset is presented as final while fitted to the old stylized/custom human proxies.
- All human wearables fit the approved block-style R15 proportions.
- R15 body-part/joint/animation compatibility is preserved.
- Uniforms do not clip during movement.
- ODM and weapons do not clip or obstruct joints/hands.
- No fake renders, guessed tests, or documentation-only claims of completion.
- Titans and environment assets retain their own correct proportions and are not blindly reshaped to match the human avatar.

## Execution note
This task requires Blender and Roblox Studio execution on a machine with those applications. Documentation commits alone do not complete the retrofit. Commit actual model source, exports, renders, and test evidence as each phase is completed.
