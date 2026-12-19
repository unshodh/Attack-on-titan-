-- AOT blade combat tuning values.
-- ModuleScript: ReplicatedStorage/AOT_Shared/AOT_CombatConfig
-- Shared by AOT_CombatServer, AOT_CombatClient and AOT_TrainingDummyService.

local Config = {
	-- Targets ---------------------------------------------------------------
	-- Any Model with this CollectionService tag can be cut. It needs a BasePart
	-- named "Nape" (the kill zone). Other parts take limb hits.
	TitanTag = "AOT_Titan",
	NapePartName = "Nape",
	DefaultNapeHealth = 100, -- override per Titan with attribute AOT_NapeMaxHealth
	NapeRegenDelay = 3, -- seconds after the last nape hit before healing starts
	NapeRegenPerSecond = 15,

	-- Slash -----------------------------------------------------------------
	SlashRange = 10, -- reach from the HumanoidRootPart to the closest point of a part
	SlashCooldown = 0.35,
	-- The server allows extra reach for latency: fixed studs plus a share of
	-- the attacker's speed (fast flybys are where latency matters most).
	SlashServerTolerance = 4,
	SlashServerSpeedTolerance = 0.12, -- seconds of travel at current speed

	-- Damage = BaseDamage + relative speed * SpeedDamageFactor.
	-- With ODM MaxSpeed 165: standing cut = 30, full-speed cut = 120 (one-shots
	-- a default 100-health nape). This makes speed the core skill, as in the anime.
	BaseDamage = 30,
	SpeedDamageFactor = 0.55,
	SpeedCap = 165, -- relative speed counted for damage never exceeds this

	-- Limb hits don't kill. They set timestamps that Titan AI can read later.
	LimbEffectSeconds = 6,
	CrippledUntilAttribute = "AOT_CrippledUntil", -- leg/foot hits
	DisarmedUntilAttribute = "AOT_DisarmedUntil", -- arm/hand hits

	-- Blades ----------------------------------------------------------------
	BladeDurability = 8, -- successful hits per blade pair
	SpareBladeSets = 4, -- reloads carried; refilled on respawn and at supply stations
	ReloadSeconds = 1.1,
	SupplyRefillSeconds = 1.5, -- time standing at a supply station to restock blades

	-- Equipment ---------------------------------------------------------------
	-- When true, cutting requires the ODM_Belt accessory (see AOT_ODMConfig).
	RequireEquippedGear = false,
	RequiredGearAccessoryName = "ODM_Belt",

	-- Training dummies ----------------------------------------------------------
	DummySpawnTag = "AOT_DummySpawn", -- tag a part; a dummy is built on top of it
	DummyHeight = 28, -- studs, roughly a small Titan
	DummyNapeHealth = 100,
	DummyRespawnSeconds = 5,

	-- Names shared by client and server ---------------------------------------
	RemotesFolderName = "AOT_Remotes",
	SlashRemote = "Combat_Slash",
	ReloadRemote = "Combat_Reload",
	FeedbackRemote = "Combat_Feedback",
	ServerEventsFolderName = "AOT_ServerEvents", -- in ServerStorage
	TitanKilledEvent = "TitanKilled", -- BindableEvent(killer: Player, titan: Model)

	DurabilityAttribute = "AOT_BladeDurability", -- on the character
	BladeMaxAttribute = "AOT_BladeMax", -- on the character: durability including rank perk
	SlashAttribute = "AOT_SlashAt", -- on the character: server time of the last accepted swing (slash effects)
	SpareBladesAttribute = "AOT_SpareBlades",
	ReloadingAttribute = "AOT_Reloading",
	NapeHealthAttribute = "AOT_NapeHealth", -- on the Titan model
	NapeMaxHealthAttribute = "AOT_NapeMaxHealth",
	DeadAttribute = "AOT_Dead",
	TrainingDummyAttribute = "AOT_TrainingDummy",
	GrabbedAttribute = "AOT_Grabbed", -- set by Titan AI; held players cannot cut
}

-- Rank perk attributes on the Player, set by AOT_ProgressionService.
Config.Perks = {
	ExtraBladeDurability = "AOT_PerkExtraBladeDurability",
	ExtraSpareBlades = "AOT_PerkExtraSpareBlades",
	ReloadMultiplier = "AOT_PerkReloadMultiplier",
	DamageMultiplier = "AOT_PerkDamageMultiplier",
}

-- Feedback kinds sent to the attacking client.
Config.Feedback = {
	NapeKill = "NapeKill",
	NapeHit = "NapeHit",
	LimbHit = "LimbHit",
	BodyHit = "BodyHit",
	BladeBroken = "BladeBroken",
	NoBlades = "NoBlades",
	Reloaded = "Reloaded",
	Resupplied = "Resupplied",
}

return Config
