-- AOT sound settings: every sound slot in the game.
-- ModuleScript: ReplicatedStorage/AOT_Shared/AOT_SoundConfig
-- Used by AOT_SoundClient.
--
-- Id formats: "rbxassetid://123456" (Creator Store / uploaded audio) or
-- "rbxasset://sounds/..." (files bundled with the Roblox client).
-- Empty Id = the slot is silent until you fill it.
-- Placeholders below use only sounds bundled with the Roblox client; replace
-- them with proper audio from the Creator Store (Toolbox > Audio) or your own
-- uploads. If a placeholder ever fails to load, Output shows a warning and the
-- slot stays silent.
--
-- Fields: Id, Volume (0-10, default 0.5), Pitch (default 1),
-- PitchVariance (random ±, one-shots only), RollOff (max hearing distance in
-- studs for 3D sounds; default 200).

local BUNDLED = {
	wind = "rbxasset://sounds/action_falling.ogg",
	land = "rbxasset://sounds/action_jump_land.mp3",
	slash = "rbxasset://sounds/swordslash.wav",
	lunge = "rbxasset://sounds/swordlunge.wav",
	unsheath = "rbxasset://sounds/unsheath.wav",
	ping = "rbxasset://sounds/electronicpingshort.wav",
}

local Config = {
	-- Mixer (SoundGroups created on each client)
	SFXVolume = 1,
	MusicVolume = 0.35,
	UIVolume = 0.6,
	MusicFadeSeconds = 2,

	Sounds = {
		-- ODM gear (3D, every player) ----------------------------------------
		GasBoostLoop = { Id = BUNDLED.wind, Volume = 0.35, Pitch = 1.9, RollOff = 140 }, -- placeholder: wind pitched up as a hiss
		ReelLoop = { Id = "", Volume = 0.4, RollOff = 120 }, -- cable winch whirr
		HookImpact = { Id = BUNDLED.land, Volume = 0.6, Pitch = 1.6, PitchVariance = 0.15, RollOff = 180 }, -- placeholder thunk
		HookFireLocal = { Id = "", Volume = 0.5, PitchVariance = 0.08 }, -- your own hook launching (2D)

		-- Blades ------------------------------------------------------------------
		Slash = { Id = BUNDLED.slash, Volume = 0.55, PitchVariance = 0.12, RollOff = 120 }, -- every accepted swing (3D)
		NapeHit = { Id = BUNDLED.lunge, Volume = 0.8, Pitch = 0.8, PitchVariance = 0.08 }, -- your nape hits (2D)
		NapeKill = { Id = BUNDLED.lunge, Volume = 1.2, Pitch = 0.6 }, -- your kill (2D); use a heavy flesh cut
		LimbHit = { Id = BUNDLED.lunge, Volume = 0.6, Pitch = 1.1, PitchVariance = 0.1 },
		BladeBroken = { Id = "", Volume = 0.6 }, -- metal snap
		Reloaded = { Id = BUNDLED.unsheath, Volume = 0.6 },
		Resupplied = { Id = BUNDLED.unsheath, Volume = 0.6, Pitch = 0.9 },

		-- Movement (local) ------------------------------------------------------------
		WindLoop = { Id = BUNDLED.wind, Volume = 0.0 }, -- volume/pitch driven by speed; see WindMaxVolume

		-- Titans (3D) -------------------------------------------------------------
		TitanFootstep = { Id = BUNDLED.land, Volume = 2.5, Pitch = 0.3, PitchVariance = 0.05, RollOff = 320 }, -- placeholder: landing thud pitched way down
		TitanDeathSteam = { Id = "", Volume = 1, RollOff = 250 }, -- long steam hiss
		TitanGrabRoar = { Id = "", Volume = 1.5, RollOff = 300 }, -- when a titan grabs someone
		PlayerGrabbedLocal = { Id = "", Volume = 0.8 }, -- 2D sting when you are grabbed

		-- UI / round flow (2D) -----------------------------------------------------
		MissionStart = { Id = BUNDLED.ping, Volume = 0.6, Pitch = 0.8 },
		MissionComplete = { Id = BUNDLED.ping, Volume = 0.7, Pitch = 1.2 },
		MissionFailed = { Id = BUNDLED.ping, Volume = 0.7, Pitch = 0.6 },
		RankUp = { Id = BUNDLED.ping, Volume = 0.8, Pitch = 1.5 },
	},

	-- Wind rush while flying (uses Sounds.WindLoop)
	WindStartSpeed = 40, -- studs/s
	WindMaxVolume = 0.8,
	WindMinPitch = 0.8,
	WindMaxPitch = 1.4,

	-- Music: one looping track per phase; empty = silence. Fades between phases.
	Music = {
		Intermission = "",
		Mission = "",
		Success = "",
		Failed = "",
	},

	-- Titan footstep timing (matches AOT_VFXClient): stride ≈ 0.35 × height
	FootstepRange = 400, -- skip footstep sounds beyond this distance from the camera
}

return Config
