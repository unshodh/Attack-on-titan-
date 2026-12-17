# ODM Gear R15 Model Blockout

## Included components
The Blender generator creates separate visual components for:
- Waist belt, front buckle, rear support plate.
- Left/right hip housings.
- Left/right gas canisters with caps and bases.
- Left/right thigh blade cassettes and latch plates.
- Chest and waist-to-hip harness strap guides.
- Left/right sword grips, trigger-handle placeholders, guards, and replaceable blade placeholders.

## Run
1. Open Blender and select the Scripting workspace.
2. Open `blender/odm/odm_gear_r15_blockout.py`.
3. Run the script.
4. Save the scene as `AOT_ODM_Gear_R15_Blockout.blend`.
5. Inspect the equipment from front, side, and back views.

## Status and R15 requirements
**Status: visual blockout only.** The included mannequin is an approximate placement guide, not a Roblox R15 rig. This script does not create a Humanoid, Motor6D joints, attachments, functional grappling hooks, physics, blade combat, or multiplayer code.

Before finalizing:
- Fit against a real standard Roblox R15 avatar and preserve the standard R15 body parts and joints.
- Convert rigid pieces to properly placed Accessories using valid R15 attachment points where appropriate.
- Keep straps and equipment clear of shoulder, elbow, wrist, waist, hip, knee, and ankle movement.
- Check the equipment while idle, walking, running, jumping, turning, and using all intended ODM animations.
- Optimize part counts and collision settings for multiplayer.
- Import into Roblox Studio and test on multiple standard R15 avatar proportions.

The later gameplay phase must implement grappling, gas consumption, retraction, blade handling, cooldowns, server authority, and anti-exploit validation. This blockout is not evidence that those systems work.
