--!strict
-- GameConfig: shared constants for Attack on Titan: District Survival
local GameConfig = {}

-- ODM gear
GameConfig.GrappleRange = 260
GameConfig.ReelSpeed = 110            -- max pull speed toward the hook (studs/s)
GameConfig.ReelAccel = 260            -- how fast we approach reel speed
GameConfig.DualReelMultiplier = 1.25
GameConfig.MaxSwingSpeed = 240

-- Gas
GameConfig.GasMax = 100
GameConfig.GasBoostDrain = 9           -- per second while boosting in air
GameConfig.GasGrappleDrain = 1.2       -- per second per active cable
GameConfig.GasBoostAccel = 95          -- studs/s^2 added while boosting
GameConfig.GasBoostMaxSpeed = 190

-- Blades
GameConfig.BladeDurabilityMax = 100
GameConfig.SpareBlades = 3
GameConfig.BladeWearPerSlash = 4
GameConfig.BladeWearPerHit = 6
GameConfig.SlashCooldown = 0.55
GameConfig.SlashRange = 16

-- Player
GameConfig.PlayerMaxHealth = 150

-- Nape kills
GameConfig.NapeKillBaseSpeed = 28      -- studs/s needed for a reliable nape slice
GameConfig.NapeDamageBase = 35
GameConfig.NapeSpeedScale = 1.6        -- extra damage per stud/s above base
GameConfig.AnkleStaggerSeconds = 3.5
GameConfig.AnkleDamage = 10

-- Waves
GameConfig.IntermissionSeconds = 12
GameConfig.FirstWaveDelay = 8
GameConfig.TitanAttackDamage = 35
GameConfig.TitanGrabDamage = 60

-- 1 m = 25/7 studs (a 7m titan is 25 studs). Style picks the look from TitanArt:
-- "Standard" (warm tan, bald), "Grinning" (pale, messy dark hair), "Abnormal" (bronze-red, glowing eyes).
GameConfig.TitanTypes = {
	["7m"] = {
		DisplayName = "7m Titan",
		HeightStuds = 25,
		Health = 100,
		WalkSpeed = 11,
		Score = 100,
		Color = Color3.fromRGB(214, 168, 132),
		Style = "Standard",
		Abnormal = false,
		Weight = 5,
	},
	["10m"] = {
		DisplayName = "10m Titan",
		HeightStuds = 36.4, -- 10.2 m (Titan Standard)
		Health = 150,
		WalkSpeed = 13,
		Score = 150,
		Color = Color3.fromRGB(204, 156, 124),
		Style = "Standard",
		Abnormal = false,
		Weight = 3,
	},
	["Grinning"] = {
		DisplayName = "Grinning Titan",
		HeightStuds = 37.9, -- 10.6 m (Titan Grinning)
		Health = 170,
		WalkSpeed = 13,
		Score = 200,
		Color = Color3.fromRGB(234, 196, 166),
		Style = "Grinning",
		Abnormal = false,
		Weight = 2,
	},
	["15m"] = {
		DisplayName = "15m Titan",
		HeightStuds = 54,
		Health = 240,
		WalkSpeed = 14,
		Score = 250,
		Color = Color3.fromRGB(196, 146, 116),
		Style = "Grinning",
		Abnormal = false,
		Weight = 2,
	},
	["Abnormal"] = {
		DisplayName = "Abnormal Titan",
		HeightStuds = 39.3, -- 11.0 m (Titan Abnormal)
		Health = 200,
		WalkSpeed = 24,
		Score = 400,
		Color = Color3.fromRGB(186, 130, 108),
		Style = "Abnormal",
		Abnormal = true,
		Weight = 1,
	},
}

-- Remotes created by the server in ReplicatedStorage.Remotes
GameConfig.RemoteNames = {
	"SlashRequest",
	"ReloadRequest",
	"ResupplyRequest",
	"HUDUpdate",
	"EffectEvent",
}

return GameConfig
