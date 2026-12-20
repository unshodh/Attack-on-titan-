-- AOT Titan AI tuning values.
-- ModuleScript: ReplicatedStorage/AOT_Shared/AOT_TitanConfig
-- Used by AOT_TitanBuilder, AOT_TitanController and AOT_TitanService.
-- Distances in studs, speeds in studs/second, times in seconds.

local Config = {
	-- Spawning --------------------------------------------------------------
	SpawnTag = "AOT_TitanSpawn", -- tag a part; Titans spawn on it
	-- Optional attributes on a spawn part (defaults below):
	--   TitanType: "Pure", "Abnormal" or "Random"
	--   MaxAlive: how many Titans this spawn keeps alive
	--   RespawnSeconds: delay before replacing a dead Titan
	--   WanderRadius: how far Titans wander from the spawn when idle
	DefaultTitanType = "Pure",
	DefaultMaxAlive = 1,
	DefaultRespawnSeconds = 15,
	DefaultWanderRadius = 70,

	-- Imported Titan models go in ServerStorage/AOT_ServerAssets/Titans, named
	-- after the type ("Pure", "Abnormal"). They must be R15 Humanoid models
	-- with a "Nape" part. When missing, a placeholder R15 giant is generated.
	TemplateFolderPath = { "AOT_ServerAssets", "Titans" },
	ShowPlaceholderNape = false, -- tint the placeholder nape box (players see a white diamond marker instead)

	-- AI ---------------------------------------------------------------------
	TickSeconds = 0.1, -- decision rate for every Titan
	StuckSeconds = 2.5, -- no progress for this long while chasing = stuck
	DespawnSeconds = 8, -- steam-and-fade time after death

	-- Pathfinding through streets. Titans walk straight at goals closer than
	-- PathDirectRange, or when no path exists (e.g. target on a rooftop).
	UsePathfinding = true,
	PathDirectRange = 35,
	PathRecomputeSeconds = 1.5,
	PathGoalMoveThreshold = 20, -- recompute early if the goal moved this far
	PathAgentRadiusFraction = 0.2, -- × Height; streets must be wider than 2× this
	PathWaypointReach = 6, -- studs; advance to the next waypoint inside this

	-- Default R15 animations (Roblox's standard ones) until Titan animations
	-- exist. Replace the ids with custom Titan animations later.
	IdleAnimationId = "rbxassetid://507766388",
	WalkAnimationId = "rbxassetid://507777826",

	-- Attributes shared with the ODM and combat systems ------------------------
	GrabbedAttribute = "AOT_Grabbed", -- set on a player character while held
	TitansEnabledAttribute = "AOT_TitansEnabled", -- on Workspace; false pauses spawning
	TitanCountMultiplierAttribute = "AOT_TitanCountMultiplier", -- on Workspace; scales MaxAlive
	TitanTypeAttribute = "AOT_TitanType",
	CrippledUntilAttribute = "AOT_CrippledUntil", -- set by combat (server time)
	DisarmedUntilAttribute = "AOT_DisarmedUntil",
	DeadAttribute = "AOT_Dead",
	NapeMaxHealthAttribute = "AOT_NapeMaxHealth",
	NapeHealthAttribute = "AOT_NapeHealth",
	TitanTag = "AOT_Titan",
	NapePartName = "Nape",
}

-- Per-type behaviour. Grab distances scale with Height.
Config.Types = {
	Pure = {
		Height = 30,
		WalkSpeed = 10,
		DetectionRange = 160,
		NapeHealth = 100,
		SkinColor = Color3.fromRGB(214, 170, 140),
		BodyWidth = 1.0, -- HumanoidDescription.WidthScale for the placeholder

		GrabTriggerFraction = 0.6, -- start a grab when the target is this × Height away
		GrabRadiusFraction = 0.22, -- caught if within this × Height of the hand
		GrabReachFraction = 1.05, -- can't reach targets higher than this × Height
		GrabWindup = 0.8, -- telegraph time: the arm rises before it closes
		GrabCooldown = 3,
		HoldSeconds = 3, -- time a teammate has to cut the arm
		EatDamage = 100, -- damage when the hold ends; 100 kills a default player

		IgnoreNearestChance = 0, -- Abnormals sometimes pick a random target
		RetargetSeconds = 4,
		ChargeSpeed = nil, -- nil = never charges
	},
	Abnormal = {
		Height = 36,
		WalkSpeed = 18,
		DetectionRange = 220,
		NapeHealth = 130,
		SkinColor = Color3.fromRGB(196, 150, 125),
		BodyWidth = 0.75,

		GrabTriggerFraction = 0.6,
		GrabRadiusFraction = 0.22,
		GrabReachFraction = 1.1,
		GrabWindup = 0.5,
		GrabCooldown = 2,
		HoldSeconds = 2.5,
		EatDamage = 100,

		IgnoreNearestChance = 0.4,
		RetargetSeconds = 6,
		ChargeSpeed = 40,
		ChargeSeconds = 2.5,
		ChargeCooldown = 8,
		ChargeMinDistance = 50, -- only charges at targets further than this
	},
}

return Config
