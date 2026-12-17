# Weapons and Field Equipment — Static Model Blockouts

## Included
`blender/weapons/weapons_field_equipment_blockouts.py` creates separate Blender objects for:
- Two ODM sword/blade display studies with grips and guards.
- Two Thunder Spear launcher display studies.
- One signal flare pistol.
- Three signal flare canisters.
- Three field pouches with flap and buckle details.

## Run
1. Open Blender and select the Scripting workspace.
2. Open `blender/weapons/weapons_field_equipment_blockouts.py`.
3. Run the script.
4. Save the scene as `AOT_Weapons_Field_Equipment_Blockouts.blend`.
5. Inspect each object and collection; replace the primitive silhouettes with detailed production meshes during the refinement pass.

## Status and safety
**Static visual blockouts only.** These are stylized game-prop models, not functional weapons or gameplay systems. The Thunder Spear and flare items are inert display geometry; no explosive, firing, projectile, damage, or physics behavior is implemented.

## Roblox/R15 integration requirements
- Mount wearable props using appropriate standard R15 attachment points or rigged accessories.
- Preserve standard R15 joints and animations.
- Keep equipment clear of hands, wrists, elbows, hips, and legs during movement.
- Use low-poly collision proxies and sensible CanCollide/CanTouch settings in Roblox Studio.
- Validate multiplayer replication and server-authoritative gameplay separately.
- Animation work remains deferred until the model set is complete.
