# Weapons and Field Equipment Material Organization

## Run
1. Generate the static props using `weapons_field_equipment_blockouts.py`.
2. Run `weapons_equipment_material_organization.py`.
3. Inspect the `Weapons` collection hierarchy.
4. Read `Weapon_Equipment_Organization_Report.txt` and manually review unmatched names.

## Collections
- Swords and blades
- Thunder Spear props
- Flare pistol and canisters
- Field pouches and leather
- Handles and wood
- Hardware

## Status
**Static prop organization and viewport material pass.** The assets are not functional weapons. There are no firing systems, damage handling, projectiles, reloads, sounds, or animations.

## Roblox integration requirements
Keep equipment as separate assets where practical. Fit wearable pouches and grips to standard R15 body parts/attachments without replacing the standard rig. Test collision, ownership, and replication in multiplayer before gameplay implementation.
