-- AOT ODM movement tuning values.
-- ModuleScript: ReplicatedStorage/AOT_Shared/AOT_ODMConfig
-- Shared by the server (validation, gas) and the client (physics, input, HUD).
-- Distances are in studs, times in seconds, speeds in studs/second.

local Config = {
	-- Hooks -----------------------------------------------------------------
	MaxHookRange = 220, -- furthest a hook can anchor
	MinHookRange = 4, -- closer than this is ignored (prevents self-snagging)
	HookTravelSpeed = 650, -- hook flight speed; anchors after distance / speed
	HookCooldown = 0.2, -- per-side minimum time between fire requests
	-- Extra reach the server allows on the client's requested point (latency).
	HookServerTolerance = 6,
	-- Hooks always fly out, even when nothing is in range: a miss flies to full
	-- range and winds back in. The hook attaches to the first thing on the line
	-- from your hips toward the crosshair (a ledge in the way catches it).
	HookRetractSpeedMultiplier = 1.6, -- a missed hook winds back this much faster
	-- Nape assist: aim within this many degrees of a titan's nape (and within
	-- range) and the hook goes for the nape.
	NapeAssistEnabled = true,
	NapeAssistDegrees = 5,
	TitanTag = "AOT_Titan",
	NapePartName = "Nape",
	-- Print why a hook request was refused to the Output window (Studio only).
	DebugHookRejections = true,
	-- Parts carrying this CollectionService tag (or a descendant of a model
	-- carrying it) can never be hooked.
	NoHookTag = "ODM_NoHook",

	-- Rope and reel ---------------------------------------------------------
	ReelSpeed = 70, -- how fast the rope shortens while a hook is held and gas remains
	MinRopeLength = 3,
	ReelPullAcceleration = 95, -- pull toward the anchor while reeling
	-- Extra acceleration toward the anchor when the rope is stretched past its
	-- length. The hard constraint removes outward velocity; this keeps it taut.
	RopeTensionStiffness = 30,

	-- Steering while hooked --------------------------------------------------
	-- With a hook attached and in the air, the move keys steer around the
	-- anchor: forward (W) swings up, back (S) swings down, left/right (A/D)
	-- circle sideways. No key: the rope just reels you straight in.
	SteerAcceleration = 75,
	-- While steering, the straight-in reel pull is weakened to this fraction so
	-- the swing wins (the rope still shortens).
	ReelPullWhileSteering = 0.3,

	-- Gas dash (Left Shift / B) -------------------------------------------------
	-- A burst of speed toward the camera's look; hold back (S) for a backward
	-- dash. Works in the air or while hooked. Costs gas; the server checks it.
	DashSpeed = 70, -- added to your velocity (total still capped at MaxSpeed)
	DashGasCost = 8,
	DashCooldown = 0.9,

	-- Reel In launch (F / left stick click) -----------------------------------
	-- While hooked: a free snap toward your hooks. No gas, own cooldown.
	-- Stronger when you trigger it while moving away from the anchor.
	ReelInSpeed = 60,
	ReelInAwayBonus = 0.6, -- × your speed away from the anchor, added on top
	ReelInCooldown = 2,

	-- Gas -------------------------------------------------------------------
	MaxGas = 100,
	GasPerSecondPerHook = 4, -- drain while each hook is attached and reeling
	BoostGasPerSecond = 18, -- extra drain while boosting
	BoostAcceleration = 120, -- thrust along the camera's look direction
	-- Gas recovery while standing on the ground. 0 makes gas a real resource:
	-- refill at supply stations (AOT_SupplyStations). Raise it for testing in
	-- places without stations.
	GroundGasRegenPerSecond = 5,
	SupplyGasPerSecond = 35, -- refill rate near a supply station

	-- Movement limits -------------------------------------------------------
	MaxSpeed = 165, -- client clamps total speed to this
	AirDrag = 0.15, -- fraction of speed lost per second while grappling
	-- Server only warns about players above this for longer than the window;
	-- it never kicks. Tune before acting on the warnings.
	ServerSpeedWarnMultiplier = 1.6,
	ServerSpeedWarnSeconds = 1.5,

	-- Feel ------------------------------------------------------------------
	BaseFieldOfView = 70,
	MaxFieldOfView = 92, -- reached at MaxSpeed
	FieldOfViewLerpPerSecond = 6,

	-- Equipment ---------------------------------------------------------------
	-- When true, hooks only work while the character wears the ODM_Belt
	-- accessory from AOT_ODMEquipmentService. Leave false until the ODM
	-- Accessory templates are imported, so movement can be tested now.
	RequireEquippedGear = false,
	RequiredGearAccessoryName = "ODM_Belt",

	-- Cable visuals -----------------------------------------------------------
	-- Drawn on every client by AOT_HookVisualsClient: a thin steel wire.
	CableWidth = 0.12,
	CableColor = Color3.fromRGB(66, 68, 74),
	-- Where the cables leave from: the hip launchers (falls back to the hands).
	LeftCableAttachment = "AOT_LeftCableOrigin", -- on the hip launcher; added by AOT_CharacterBuilder
	LeftCableBodyPart = "LowerTorso",
	RightCableAttachment = "AOT_RightCableOrigin",
	RightCableBodyPart = "LowerTorso",

	-- Names shared by client and server ---------------------------------------
	RemotesFolderName = "AOT_Remotes",
	FireHookRemote = "ODM_FireHook",
	ReleaseHookRemote = "ODM_ReleaseHook",
	BoostRemote = "ODM_Boost",
	DashRemote = "ODM_Dash",
	StateFolderName = "ODM_State", -- lives under the character
	GasAttribute = "ODM_Gas",
	MaxGasAttribute = "ODM_MaxGas", -- per character: MaxGas × rank perk
	BoostingAttribute = "ODM_Boosting", -- per character, for gas-puff effects on every client
	GasPerkAttribute = "AOT_PerkGasMultiplier", -- on the Player, set by AOT_ProgressionService
	GrabbedAttribute = "AOT_Grabbed", -- set by Titan AI while a Titan holds the player
}

Config.Sides = { "Left", "Right" }

return Config
