# ODM R15 Fit Audit and Validation

## Installation
Create a Script named `AOT_ODMFitAudit` in ServerScriptService and paste `roblox/ServerScriptService/AOT_ODMFitAudit.server.lua`.

Run the experience with the ODM equip service enabled and inspect Output after character spawn.

## What it checks
- Character has a Humanoid configured as R15.
- Each expected ODM Accessory is present.
- Each Accessory has a BasePart named Handle.
- Each Handle contains the project attachment name expected for its slot.
- Handles are not Anchored and do not have CanCollide enabled.
- A matching attachment name exists somewhere on the character.

## What it cannot prove
- Correct spatial offset or orientation.
- Whether the chosen attachment is on the intended body part.
- Clipping during run, jump, crouch, turning, or other movement.
- Correct weight/deformation of straps and clothing.
- Multiplayer replication or performance.

## Manual fit test
1. Use a standard Roblox R15 avatar.
2. Inspect front, back, left, right, and three-quarter views.
3. Test idle, walk, run, jump, and fast direction changes.
4. Check both housings against thighs and elbows; check grips against hands.
5. Confirm the belt and back canister do not intersect torso movement.
6. Repeat with more than one R15 body proportion.
7. Use Studio's Start Server with at least two clients to verify replication and respawn behavior.

## Important
The attachment names in this project are conventions for asset authoring. Verify the actual attachment names and locations on the chosen standard R15 avatar. This audit is structural, not a fit certification.
