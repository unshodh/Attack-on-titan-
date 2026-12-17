# Roblox Studio ODM Import Audit

## Placement
Put `AOT_ODMStudioImportAudit.server.lua` in `ServerScriptService` in a disposable test place.

## Expected import location
Import the reviewed assets under:

`ServerStorage/AOT_ServerAssets/ODM`

Each direct child is treated as one imported asset (Accessory or Model). The script reports BasePart counts, anchored parts, collision/query flags for review, embedded scripts, and missing Model PrimaryParts.

## Manual R15 test still required
1. Use a genuine standard R15 avatar.
2. Equip each wearable/accessory using verified standard R15 attachment names and positions.
3. Test idle, walk, run, jump, torso turn, shoulder/elbow movement, hip/knee movement, and crouch if supported.
4. Inspect intersections, clipping, scale, and joint clearance from front, back, and both sides.
5. Test with at least two clients to verify server replication.
6. Review collision and query settings intentionally; the audit flags them for inspection rather than assuming one setting fits every part.

This script is a structural import audit only. It does not automatically attach gear, certify visual fidelity, measure animation clearance, or validate gameplay. Do not treat a clean output as final approval.
