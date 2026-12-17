# ODM Gear Material and Component Organization

## Run
1. Generate the ODM blockout using `odm_gear_r15_blockout.py`.
2. Run `odm_gear_r15_material_organization.py`.
3. Review the `ODM_Gear` collection hierarchy and `ODM_Material_Organization_Report.txt`.
4. Manually resolve unmatched object names and inspect all material assignments.

## Component collections
- Belt and harness
- Rear assembly
- Hip housings
- Gas canisters
- Blade cassettes
- Hand grips
- Blades and guards

## Material presets
The script assigns simple leather, steel, gunmetal, brass, and gas-cylinder material presets by object-name keywords. These are starting viewport materials, not final PBR texture maps.

## Safety and limitations
The script reorganizes matching mesh objects into named collections. It does not modify geometry, transforms, origins, parenting, rigging, or attachment positions. Review collection membership before export. It does not establish R15 compatibility or create functional ODM gameplay.

## Roblox target
Keep the gear as separate components intended to attach to standard R15 body parts/attachments. Do not replace the player's R15 skeleton. Validate clearance at waist, hips, hands, elbows, and knees in Roblox Studio before marking the gear production-ready.
