# Modular Destruction and Wall-Breach Foundation

## Roblox model contract
Each destructible structure is a Model with:
- `Intact` Folder: intact-state BaseParts.
- `Damaged` Folder: prebuilt broken-state BaseParts, initially hidden.
- Optional numeric `MaxHealth` Model attribute (defaults to 100).
- CollectionService tag `AOT_Destructible`.

Keep both states in the same Model so the server can swap visibility/collision without replacing the instance. Use simple collision geometry; decorative rubble can be non-collidable.

## Server implementation
- `AOT_DestructionService.lua` is a server-only ModuleScript for registration, damage, break-state switching, and repair.
- `AOT_DestructionExample.server.lua` shows the intended call site from trusted server combat code.
- Validate attack state, distance, cooldown, and line of sight before calling `ApplyDamage`.
- Never accept a client-supplied damage amount or let a client call this module directly.

## Suggested modular assets
- Wall: straight segment, corner segment, gate segment, damaged segment, rubble pile.
- Buildings: wall panel, corner panel, floor, roof, support beam, damaged panel, rubble.
- Keep damaged-state parts authored in Studio/Blender as separate geometry under the `Damaged` folder.

## Performance and multiplayer
- Use anchored, low-part-count intact modules.
- Keep decorative rubble non-collidable unless gameplay requires collision.
- Avoid large numbers of loose physics parts; prefer anchored rubble and a small number of controlled debris pieces.
- Test server ownership, replication, collision, and StreamingEnabled behavior with multiple clients.

## Current scope
This is a server-side state-switching foundation, not a complete Titan attack system. No hit detection, cooldown system, wall breach animation, debris physics, or Studio asset models are included yet.
