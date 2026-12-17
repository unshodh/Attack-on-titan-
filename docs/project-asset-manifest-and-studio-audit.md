# Project Asset Manifest and Studio Integration Audit

## Purpose
This pass creates a single source of truth for the intended Roblox asset hierarchy and a read-only audit script. It does not generate missing meshes, accessories, rigs, or maps.

## Install
1. Create `ReplicatedStorage/AOT_Shared`.
2. Add a ModuleScript named `AOT_ProjectAssetManifest` and paste the manifest source.
3. Create `ServerStorage/AOT_ServerAssets` and the six asset category folders listed in the manifest.
4. Add `AOT_StudioIntegrationAudit.server.lua` as a Script in ServerScriptService.
5. Run a Studio test session and inspect Output.

## Asset categories
Uniforms, ODM, Titans, Humans, Weapons, and Architecture. Architecture is further divided into Walls, Gates, Buildings, and Rubble.

## Audit scope
The audit checks expected folders, warns when asset categories are empty, and checks player characters for an R15 Humanoid and the standard 15 R15 body-part names.

## Important limitations
A passing structural audit does not prove that meshes fit, accessories attach correctly, Motor6D joints deform properly, animations work, or multiplayer gameplay is complete. The manifest's template lists remain empty until actual Roblox assets are imported and tested.
