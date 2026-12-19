# ODM R15 Attachment and Equip Foundation

## Files
- `roblox/ServerScriptService/AOT_ODMAttachmentLayout.lua` — slot-to-R15 attachment mapping and structural checks.
- `roblox/ServerScriptService/AOT_ODMEquipmentService.server.lua` — server-side accessory equip example.

## Required asset templates
Place Accessory instances under `ServerStorage/AOT_ServerAssets/ODM`:
- `ODM_Belt` with Handle attachment `WaistCenter`
- `ODM_LeftHousing` with Handle attachment `LeftHip`
- `ODM_RightHousing` with Handle attachment `RightHip`
- `ODM_LeftGrip` with Handle attachment `LeftHand`
- `ODM_RightGrip` with Handle attachment `RightHand`
- `ODM_BackCanister` with Handle attachment `BodyBack`

These attachment names are an authoring convention for this project. Confirm each target attachment exists on the actual standard R15 avatar body part in Studio. If it does not, use the correct standard R15 attachment or an explicitly designed weld/constraint approach; do not invent a custom player skeleton.

## Installation
1. Create ModuleScript `AOT_ODMAttachmentLayout` in ServerScriptService and paste the module.
2. Create Script `AOT_ODMEquipmentService` in ServerScriptService and paste the service.
3. Create the six Accessory templates above in ServerStorage/AOT_ServerAssets/ODM.
4. Test with a standard R15 avatar and inspect all attachment offsets.
5. Confirm accessories do not collide with limbs, block movement, or duplicate after respawn.

## Scope and limitations
This is an attachment/equip foundation, not a complete ODM system. It does not implement grappling, gas consumption, propulsion, blade deployment, combat, animations, camera effects, or multiplayer physics. Those are separate gameplay tasks after the models are fitted and imported. Grapple movement, reeling, swinging, gas and boost are now in [the ODM movement system](odm-movement-system.md).

The script equips the full set on character spawn. Disable or replace that behavior if equipment should be unlocked or selected through progression later.
