# Titan Family Geometry Refinement Guides

## Run order
1. `titan_family_r15_blockouts.py`
2. `titan_anatomy_detail_pass.py`
3. `titan_material_face_detail_pass.py`
4. `titan_family_geometry_refinement.py`

## Added guide geometry
- Brow and cheek planes.
- Mouth shadow and simplified tooth rows.
- Palm, finger, and thumb landmarks.
- Crawler shoulder, forelimb, and palm landmarks.

## Important
The script uses approximate station coordinates and does not automatically conform to existing mesh surfaces. Review and reposition the guides against the actual Titan blockouts. These objects are static detail guides, not final sculpted anatomy or rigged geometry.

## Production requirements
- Create final high-resolution sculpt and clean retopology.
- Preserve standard R15 body-part naming and skeleton for any Titan variant required to use R15.
- Fit geometry to the intended R15 proportions and author weights to the standard joints.
- Check mouth/teeth intersections and hand/finger proportions.
- Test deformation at shoulders, elbows, wrists, waist, hips, knees, and ankles.
- Do not begin animation work until the complete model family has passed geometry and rig validation.
