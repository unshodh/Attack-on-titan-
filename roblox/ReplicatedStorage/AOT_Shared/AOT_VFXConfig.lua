-- AOT visual effects settings.
-- ModuleScript: ReplicatedStorage/AOT_Shared/AOT_VFXConfig
-- Used by AOT_VFXClient. Every effect can be switched off or tuned here.
-- Particle counts also scale with each player's Roblox graphics quality.

local Config = {
	-- Gas puffs from the ODM gear (every player, seen by everyone)
	GasPuffs = true,
	GasPuffBoostRate = 60, -- particles/second while boosting
	GasPuffReelRatePerHook = 14, -- while reeling on each hook
	GasPuffColor = Color3.fromRGB(225, 228, 232),

	-- Hook impacts: dust and sparks where a hook bites
	HookImpacts = true,

	-- Blade arcs on every accepted swing (every player)
	BladeArcs = true,
	BladeArcColor = Color3.fromRGB(215, 235, 255),
	BladeArcSeconds = 0.2,

	-- Speed lines around the screen edge for the local player
	SpeedLines = true,
	SpeedLinesStartSpeed = 70, -- studs/s where lines begin to appear
	SpeedLinesCount = 26,

	-- Camera shake (local player)
	CameraShake = true,
	ShakeMaxDegrees = 2.2, -- at full trauma
	ShakeDecayPerSecond = 1.6,
	ShakeOnNapeKill = 0.55, -- trauma added (0-1)
	ShakeOnNapeHit = 0.2,
	ShakeOnHookImpact = 0.08, -- own hooks only

	-- Titan footsteps: dust at the feet and shake for nearby players
	TitanFootsteps = true,
	FootstepShakeRange = 160, -- studs; no shake beyond this
	FootstepShakeAt30Studs = 0.3, -- trauma per step for a 30-stud titan standing next to you
	FootstepEffectRange = 450, -- skip dust for titans further than this

	-- Titans steam from the nape while it regenerates
	NapeSteam = true,

	-- Screen effects (local player)
	KillFlash = true, -- white flash on a nape kill
	GrabVignette = true, -- pulsing red edges while held by a titan
	LowGasVignette = true, -- faint orange edges below LowGasFraction
	LowGasFraction = 0.15,

	-- Names from other systems ---------------------------------------------------
	NapeMarkers = true, -- white diamond over each living Titan's nape
	NapeMarkerDistance = 180, -- studs; hidden beyond this
	TitanTag = "AOT_Titan",
	DummyAttribute = "AOT_TrainingDummy",
	DeadAttribute = "AOT_Dead",
	NapePartName = "Nape",
	NapeHealthAttribute = "AOT_NapeHealth",
	NapeMaxHealthAttribute = "AOT_NapeMaxHealth",
	GrabbedAttribute = "AOT_Grabbed",
}

return Config
