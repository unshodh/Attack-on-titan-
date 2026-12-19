-- AOT mission and round settings.
-- ModuleScript: ReplicatedStorage/AOT_Shared/AOT_MissionConfig
-- Used by AOT_MissionService (server), AOT_Missions and AOT_MissionClient.

local Config = {
	-- Round flow ------------------------------------------------------------
	IntermissionSeconds = 25, -- on the Wall between missions
	FirstIntermissionSeconds = 15,
	ResultSeconds = 8,
	MinPlayers = 1,

	-- Squad lives: each death during a mission costs one; 0 = mission failed.
	BaseLives = 3,
	LivesPerExtraPlayer = 1,

	-- Mission order. "Random" picks any mission except the last one played.
	Rotation = "Random", -- or "InOrder"

	-- Mission definitions. Counts scale with the number of players at start.
	Missions = {
		Extermination = {
			Title = "Titan Extermination",
			Briefing = "Titans are flooding the district. Kill them before they overrun us.",
			ObjectiveLabel = "Titans killed",
			TimeLimit = 360,
			TitanMultiplier = 1.5,
			BaseGoal = 5,
			GoalPerExtraPlayer = 2,
		},
		SealBreach = {
			Title = "Seal the Breach",
			Briefing = "Engineers are sealing the outer gate. Hold the breach: titans near the repair site stop the work.",
			ObjectiveLabel = "Repairs",
			ProgressAsPercent = true,
			TimeLimit = 300,
			TitanMultiplier = 1.3,
			RepairPercentPerSecond = 0.8, -- with one defender
			RepairBonusPerExtraDefender = 0.25, -- +25% speed per extra defender
			DefendRadius = 60, -- players this close count as defenders
			BlockRadius = 45, -- a living titan this close pauses repairs
		},
		Rescue = {
			Title = "Rooftop Rescue",
			Briefing = "Soldiers are stranded on rooftops across the district. Reach them before the titans do.",
			ObjectiveLabel = "Soldiers rescued",
			TimeLimit = 300,
			TitanMultiplier = 1.2,
			BaseGoal = 3,
			GoalPerTwoExtraPlayers = 1,
			MaxGoal = 6,
			RescueRadius = 10,
			MinDistanceFromSpawn = 200, -- don't place soldiers right next to the Wall spawns
		},
	},

	-- Names shared by client and server -----------------------------------------
	StateFolderName = "AOT_MissionState", -- Folder in ReplicatedStorage; state lives in its attributes
	BreachTag = "AOT_MissionBreach",
}

-- Phases (the StateFolder's "Phase" attribute).
Config.Phases = {
	Intermission = "Intermission",
	Active = "Active",
	Result = "Result",
}

return Config
