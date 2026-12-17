# Roblox Studio Integration Foundation

This is the first Studio-side setup layer for imported art assets. It creates an organized hierarchy and a read-only player R15 audit. It does not import Blender files, create meshes, equip ODM gear, spawn Titans, or add gameplay.

## Files
- `roblox/ServerScriptService/AOT_AssetHierarchySetup.server.lua`
- `roblox/ServerScriptService/AOT_R15CharacterAudit.server.lua`

## Studio installation
1. Open the Roblox place in Studio.
2. In Explorer, create/open `ServerScriptService`.
3. Add a Script named `AOT_AssetHierarchySetup`; paste the matching Lua file.
4. Run the place once. Confirm the `AOT_Assets`, `AOT_ServerAssets`, and `AOT_World` folders appear in Explorer.
5. Add a second Script named `AOT_R15CharacterAudit`; paste the matching Lua file.
6. In Game Settings / Avatar, configure the experience to use R15. Test with Play and inspect Output.

## Created hierarchy
- ReplicatedStorage/AOT_Assets: Uniforms, ODM, Weapons, Accessories, Shared
- ServerStorage/AOT_ServerAssets: Titans, HumanNPCs, EnvironmentModules, PrivateAssets
- Workspace/AOT_World: Districts, Walls, Gates, SpawnLocations, Runtime

Keep server-only Titan/NPC templates in ServerStorage until a server script clones them. Only put assets clients need to inspect/use in ReplicatedStorage.

## R15 acceptance
The audit checks the player's Humanoid RigType, the 15 standard body-part names, and a minimum Motor6D count. It is a quick structural check, not a certification of animation quality or accessory fit. It does not replace testing shoulder, elbow, wrist, waist, hip, knee, and ankle movement.

## Import pipeline
1. In Blender, finish and validate each model against a genuine standard R15 reference avatar.
2. Export supported meshes from Blender.
3. Import through Studio's 3D Importer / Asset Manager.
4. Rebuild wearable items as appropriate Accessories with correct R15 attachment points; preserve the character's standard body parts and joints.
5. Put assets into the matching folders above.
6. Check scale, pivot, materials, collision, texture budgets, and mobile performance.
7. Run a multiplayer Studio test before adding gameplay.

## Current limitation
The Blender files in this repository are blockout generators, detail guides, and audits. They are not finished exported Roblox assets. This Studio foundation is ready for organization and R15 checking, but the actual models still need production fitting and import validation.
