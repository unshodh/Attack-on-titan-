# Studio tools

Part-building scripts from the project owner, to run in Roblox Studio's
Command Bar **in this order** (the order they were sent):

1. `1_WallArcGenerator.lua`: wall arc
2. `2_TitanRigGenerator.lua`: titan rig
3. `3_ODMGearModel.lua`: ODM gear
4. `4_SurveyCorpsCloak.lua`: Survey Corps cloak
5. `5_TitanAINapeKill.lua`: titan AI and nape kill (run after the titan rig)
6. `6_ODMBladeSystemHUD.lua`: ODM blade tool, resupply and gas/blade HUD
7. `7_ODMSwingPhysics.lua`: ODM grapple swing (right-click), shared gas

Full notes: [`BUILD_NOTES.md`](BUILD_NOTES.md). In the Studio place, copies of
every model and the ODMBlade tool are kept in `ServerStorage/AssetLibrary`.
