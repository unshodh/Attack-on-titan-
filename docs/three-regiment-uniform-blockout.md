# Three-Regiment R15 Uniform Blockout

## Included
`blender/uniforms/three_regiment_r15_blockouts.py` creates a side-by-side Blender presentation of:
- Survey Corps: cropped brown jacket, light shirt, off-white trousers, leather harness and dark boots.
- Garrison: muted olive jacket variant with shared uniform construction.
- Military Police: pale jacket variant with shared uniform construction.

The script uses separate Blender collections for each regiment and keeps jacket, shirt, trousers, boots, straps, buckles, and patch plates as separate objects for iteration.

## Run
1. Open Blender.
2. Go to the Scripting workspace.
3. Open `three_regiment_r15_blockouts.py` from this repository.
4. Run the script.
5. Save the scene as `AOT_Three_Regiment_R15_Blockouts.blend`.
6. Render the camera view to review the three silhouettes and colorways.

## Important status
**Status: visual blockout only.** The generated mannequins are approximate proportion guides. They are not Roblox R15 rigs and do not contain a Humanoid, Motor6D joints, skin weights, or verified Roblox body geometry. The uniform pieces have not been tested on a live R15 avatar.

Before calling any uniform production-ready:
- Fit against a real standard Roblox R15 reference avatar.
- Preserve the standard R15 body parts, joints, and animation behavior.
- Weight flexible garment sections to the appropriate body parts; use rigid accessories only at valid R15 attachment points.
- Keep elbows and knees free to bend.
- Test idle, walk, run, jump, and all intended combat/ODM animations.
- Test multiplayer replication and body-scale limits in Roblox Studio.
- Export and import the finished Roblox assets and record the Studio test results.

## Design notes
The regiment patch plates are placeholder color markers, not final insignia artwork. Replace them with approved custom textures/decals. ODM gear is a separate asset pack and is intentionally not included in this uniform blockout.
