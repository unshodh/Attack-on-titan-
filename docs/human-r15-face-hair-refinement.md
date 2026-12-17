# Human R15 Face and Hair Refinement Guides

## Run order
1. `human_character_r15_blockouts.py`
2. `human_character_face_hair_refinement.py`

## Included
- Face-plane, nose, chin, ear and eye placeholders.
- Brow guides and separate hair cap/back/front-lock silhouettes.
- Neck tendon transition landmarks.
- Three neutral regiment archetype stations with distinct hair material presets.

## Limitations
All placements are approximate scene coordinates. The guide geometry is not automatically fitted to the existing blockout heads. It is not a Roblox R15 character rig, does not include a Humanoid or Motor6D joints, and has no skin weights. Adjust the guides against a genuine standard R15 reference avatar and the actual character blockouts.

## Before Roblox delivery
- Preserve the standard R15 body parts, attachments, Motor6D joints, and Humanoid.
- Build final hair as suitable Roblox Accessories with correct R15 attachment placement.
- Fit face details to the head without z-fighting or eye clipping.
- Keep neck details clear of head/torso movement.
- Test head rotation, idle, walk, run, jump, and multiplayer replication in Studio.
