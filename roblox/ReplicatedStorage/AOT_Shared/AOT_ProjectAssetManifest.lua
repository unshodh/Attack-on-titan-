-- AOT project asset manifest.
-- Place as a ModuleScript in ReplicatedStorage/AOT_Shared.
-- Paths describe the intended Studio hierarchy; missing templates are reported
-- by the integration audit and are not silently generated as fake assets.

local Manifest = {
	Version = 1,

	RootFolders = {
		ReplicatedStorage = { "AOT_Shared", "AOT_Remotes" },
		ServerStorage = { "AOT_ServerAssets" },
		Workspace = { "AOT_World" },
	},

	AssetFolders = {
		"Uniforms",
		"ODM",
		"Titans",
		"Humans",
		"Weapons",
		"Architecture",
	},

	ArchitectureFolders = {
		"Walls",
		"Gates",
		"Buildings",
		"Rubble",
	},

	RequiredR15Parts = {
		"HumanoidRootPart",
		"Head",
		"UpperTorso",
		"LowerTorso",
		"LeftUpperArm",
		"LeftLowerArm",
		"LeftHand",
		"RightUpperArm",
		"RightLowerArm",
		"RightHand",
		"LeftUpperLeg",
		"LeftLowerLeg",
		"LeftFoot",
		"RightUpperLeg",
		"RightLowerLeg",
		"RightFoot",
	},

	-- Add template names only after the corresponding Roblox models are imported.
	Templates = {
		Uniforms = {},
		ODM = {},
		Titans = {},
		Humans = {},
		Weapons = {},
		Architecture = {},
	},
}

return Manifest
