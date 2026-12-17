# Anime-Accurate ODM Gear Redesign — Roblox R15 Production Brief

## Design target
Replace the earlier simple rectangular ODM blockout direction with a recognizable recreation of the Attack on Titan anime Omni-Directional Mobility (ODM) equipment, translated into realistic Roblox game-asset quality.

This is a production brief for Blender/Roblox work. It is not a finished model, mesh, rig, or Roblox asset.

## Non-negotiable character constraints
- Fit a genuine standard Roblox R15 reference avatar.
- Do not replace, rename, or modify the R15 skeleton, Humanoid, Motor6D joints, or standard body parts.
- Do not include a mannequin in the final wearable gear package.
- Keep equipment components separate and wearable.
- Use actual R15 attachment locations verified in Roblox Studio; do not assume project-specific attachment names are standard.
- Check clearance during torso rotation, shoulder/elbow movement, hip/knee movement, walking, running, jumping, and crouching if supported.

## Anime-recognizable equipment silhouette
### Waist and harness
- Brown leather-like waist belt with a substantial central buckle.
- Shoulder/chest straps routed cleanly to the waist assembly.
- Thigh straps and metal buckles.
- Realistic strap thickness, edge finishing, stitching, and metal fittings.
- Avoid rigid geometry bridging joints or restricting R15 movement.

### Hip-mounted mechanical housings
- Distinct left and right mechanical housings at the hips.
- Angular layered casings with softened edges, inset panels, fasteners, hinges, and access covers.
- Visible mechanical cable routing and cable guide points.
- Housing silhouette should read as ODM equipment, not generic rectangular armor.

### Gas and propulsion components
- Proper cylindrical gas canisters positioned behind/along the waist assembly according to the chosen anime reference.
- Rounded end caps, collars, valves, connectors, pressure fittings, and connecting pipes.
- Keep canisters as separate components for material and fit adjustments.

### Blade storage and swords
- Two elongated blade-storage/sheath assemblies positioned along the outer thighs.
- Separate removable blade assets.
- Distinct handles, guards, grips, locking features, and cassette details.
- Keep blade edges and geometry suitable for Roblox gameplay scale and safe collision.

### Grappling and cable system
- Separate left/right launcher or cable outlet components.
- Cable reels/spools, guide rings, visible outlet geometry, and anchor attachment points.
- Geometry should support later Roblox grappling scripts, but this brief does not implement the grappling gameplay.
- Do not fake a functional cable system with decorative static lines.

## Materials and finish
- Brown leather-like straps with restrained grain and stitching.
- Dark steel and gunmetal housings.
- Brushed metal fittings and fasteners.
- Subtle painted metal surfaces and controlled edge wear.
- Keep material complexity suitable for Roblox performance and texture budgets.

## Blender scene organization
Use named collections:
- ODM_Harness
- ODM_Left_Housing
- ODM_Right_Housing
- ODM_Gas_Canisters
- ODM_Blade_Cassettes
- ODM_Blades
- ODM_Handles
- ODM_Cable_Guides
- ODM_Fasteners
- ODM_R15_Fit_References

Use consistent object names and apply transforms before export. Place pivots at useful attachment or hinge points. Keep source geometry non-destructive where practical.

## Required review renders
Produce:
1. Front orthographic view on standard R15 reference avatar.
2. Back orthographic view.
3. Left side orthographic view.
4. Right side orthographic view.
5. Three-quarter view.
6. Close-up of each hip housing.
7. Close-up of gas canisters and connectors.
8. Close-up of blade cassette, blade, and handle.

Renders must show the actual Blender scene and actual gear geometry, not concept art.

## Roblox deliverables
- Blender source .blend file.
- Exported component meshes.
- Separate wearable Roblox Accessory/Model assets as appropriate.
- Verified R15 attachment placement.
- Texture maps and material notes.
- Roblox Studio test place or reproducible import instructions.
- Fit audit notes and screenshots.

## Acceptance checklist
- [ ] Recognizable anime ODM silhouette.
- [ ] No generic box-only equipment shapes.
- [ ] Left/right housings are distinct and correctly positioned.
- [ ] Gas canisters, valves, and connectors are modeled.
- [ ] Blade cassettes and removable blades are modeled.
- [ ] Handles and grappling outlets are modeled.
- [ ] Harness routes cleanly and does not bridge moving joints.
- [ ] Standard R15 skeleton remains unchanged.
- [ ] Gear is checked during movement and animation poses.
- [ ] Components are organized and export-ready.
- [ ] Actual Blender and Studio renders are captured.

## Status and handoff
The previous scripts remain historical blockout generators. Do not describe them as the final anime-accurate ODM gear. Claude should build this new design direction in a separate scene/version, then replace the old blockout only after review. Do not mark any checklist item complete without evidence from the actual Blender/Studio asset.
