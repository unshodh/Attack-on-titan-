# Roblox Modular Architecture Studio Assembly

## Folder layout
Create this hierarchy in Studio:

- ServerStorage / AOT_ServerAssets / Architecture / Walls, Gates, Buildings, Rubble
- ReplicatedStorage / AOT_Shared / ArchitectureConfig
- Workspace / AOT_World / Districts / District_01 / Walls, Gates, Buildings, Rubble

Keep source templates in ServerStorage. Clone approved modules into Workspace from server code or assemble the map in Studio.

## Model conventions
Use a Model with a deliberate pivot and PrimaryPart where practical. Example names:
- `AOT_Wall_Straight_16_Intact`
- `AOT_Wall_Corner_90_Intact`
- `AOT_Gate_Assembly_Closed`
- `AOT_Building_Wall_Window_Intact`

For destructible modules, keep `Intact` and `Damaged` folders under one Model, tag the Model `AOT_Destructible`, and set `MaxHealth`.

## Import workflow
1. Import one module family at a time.
2. Verify scale against a standard R15 avatar.
3. Check pivot and snap alignment on a temporary grid.
4. Add simple collision geometry.
5. Apply materials and texture maps.
6. Configure destruction folders and attributes.
7. Test in a private place using the server destruction service.
8. Use Start Server with at least two clients.

## Multiplayer safeguards
Server owns health and broken state. Client requests communicate intent only; server validates hits and damage. Avoid replicating tiny debris fragments. Late joiners must see current `Broken` state and matching folder visibility. Persist damage only if the game design requires it.

**Status:** Assembly guide only; this is not an imported Studio map. Models must still be authored, exported, imported, and tested.
