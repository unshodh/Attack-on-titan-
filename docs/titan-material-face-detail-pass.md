# Titan Material and Facial Detail Pass

## Run order
1. `titan_family_r15_blockouts.py`
2. `titan_anatomy_detail_pass.py`
3. `titan_material_face_detail_pass.py`

## Included
- Reusable skin, exposed-muscle, hair, tooth, and eye material presets.
- Conservative name-based material assignment for matching mesh objects.
- Separate eye placeholder spheres positioned from detected head-object bounds.
- A Blender text report of assignments and generated placeholders.

## Review
The face-forward direction and eye positions are assumptions based on the blockout scene. Inspect every Titan head and reposition or replace the eye guides. The material presets are viewport starting points, not finished texture maps.

## Status and R15 requirements
**Visual blockout refinement only.** The Titan family still requires actual standard R15 hierarchy, Humanoid, Motor6Ds, skin weights, and Roblox Studio validation. Custom anatomy must deform around the standard R15 skeleton; it must not replace it. No animations are included.
