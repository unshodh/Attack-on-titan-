-- AOT mission service: round flow.
-- Script: ServerScriptService/AOT_MissionService
-- Requires: ServerScriptService/AOT_Missions
--           ReplicatedStorage/AOT_Shared/AOT_MissionConfig
--           ServerStorage/AOT_ServerEvents/TitanKilled (created by AOT_CombatServer)
--
-- Loop: Intermission (on the Wall, no titans) -> Active mission -> Result.
-- State is published as attributes on ReplicatedStorage/AOT_MissionState for
-- AOT_MissionClient to show. Titan spawning is controlled through Workspace
-- attributes read by AOT_TitanService.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage:WaitForChild("AOT_Shared"):WaitForChild("AOT_MissionConfig"))
local Missions = require(script.Parent:WaitForChild("AOT_Missions"))
local Phases = Config.Phases

local TITAN_TAG = "AOT_Titan"
local DEAD_ATTRIBUTE = "AOT_Dead"
local DUMMY_ATTRIBUTE = "AOT_TrainingDummy"
local TITANS_ENABLED_ATTRIBUTE = "AOT_TitansEnabled"
local TITAN_MULTIPLIER_ATTRIBUTE = "AOT_TitanCountMultiplier"

local getProgressEvent -- defined with the server events below

-- Shared state ----------------------------------------------------------------

local state = ReplicatedStorage:FindFirstChild(Config.StateFolderName) or Instance.new("Folder")
state.Name = Config.StateFolderName
state.Parent = ReplicatedStorage

local function publish(values: { [string]: any })
	for key, value in pairs(values) do
		if key ~= "Phase" then
			state:SetAttribute(key, value)
		end
	end
	-- Phase last: clients react to Phase changes and read Result, Status and
	-- MissionTitle then, so those must already be set.
	if values.Phase ~= nil then
		state:SetAttribute("Phase", values.Phase)
	end
end

local phase = Phases.Intermission
local ctx = nil -- current mission context while Active
local lives = 0

-- Titans ----------------------------------------------------------------------

local function setTitans(enabled: boolean, multiplier: number?)
	workspace:SetAttribute(TITANS_ENABLED_ATTRIBUTE, enabled)
	workspace:SetAttribute(TITAN_MULTIPLIER_ATTRIBUTE, multiplier or 1)
end

-- Kill every real titan (dummies stay). Titan AI plays its death steam.
local function clearTitans()
	for _, titan in ipairs(CollectionService:GetTagged(TITAN_TAG)) do
		if titan:IsA("Model") and titan:GetAttribute(DUMMY_ATTRIBUTE) ~= true then
			titan:SetAttribute(DEAD_ATTRIBUTE, true)
		end
	end
end

-- Players ---------------------------------------------------------------------

local function bindPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if not humanoid then
			return
		end
		humanoid.Died:Connect(function()
			if phase == Phases.Active then
				lives = math.max(0, lives - 1)
				publish({ Lives = lives })
			end
		end)
	end)
end

Players.PlayerAdded:Connect(bindPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(bindPlayer, player)
end

-- Server events -----------------------------------------------------------------

-- ProgressEvent(player, kind) is consumed by AOT_ProgressionService. Created
-- here too so missions work even before that service is installed.
function getProgressEvent(): BindableEvent
	local events = ServerStorage:FindFirstChild("AOT_ServerEvents")
	if not events then
		events = Instance.new("Folder")
		events.Name = "AOT_ServerEvents"
		events.Parent = ServerStorage
	end
	local event = events:FindFirstChild("ProgressEvent")
	if not event then
		event = Instance.new("BindableEvent")
		event.Name = "ProgressEvent"
		event.Parent = events
	end
	return event
end


task.spawn(function()
	local titanKilled = ServerStorage:WaitForChild("AOT_ServerEvents"):WaitForChild("TitanKilled")
	titanKilled.Event:Connect(function(killer, titan)
		if phase == Phases.Active and ctx and ctx.mission.OnTitanKilled then
			ctx.mission.OnTitanKilled(ctx, killer, titan)
		end
	end)
end)

-- Mission selection -----------------------------------------------------------

local missionIds = {}
for id in pairs(Config.Missions) do
	if Missions[id] then
		table.insert(missionIds, id)
	else
		warn(("[AOT Mission] %s is configured but has no objective code."):format(id))
	end
end
table.sort(missionIds)

local lastMissionId: string? = nil
local orderIndex = 0

local function nextMissionOrder(): { string }
	local order = {}
	if Config.Rotation == "InOrder" then
		for i = 1, #missionIds do
			table.insert(order, missionIds[(orderIndex + i - 1) % #missionIds + 1])
		end
		orderIndex += 1
	else
		local pool = table.clone(missionIds)
		while #pool > 0 do
			table.insert(order, table.remove(pool, math.random(1, #pool)))
		end
		-- Avoid repeating the last mission unless it's the only option.
		if #order > 1 and order[1] == lastMissionId then
			order[1], order[2] = order[2], order[1]
		end
	end
	return order
end

-- Starts the first mission in `order` that can run on this map.
local function startMission(order: { string }): boolean
	local playerCount = #Players:GetPlayers()
	for _, id in ipairs(order) do
		local def = Config.Missions[id]
		local newCtx = {
			id = id,
			def = def,
			mission = Missions[id],
			playerCount = playerCount,
			progress = 0,
			goal = 0,
			data = {},
		}
		local ok, goal = pcall(newCtx.mission.Start, newCtx)
		if ok and typeof(goal) == "number" and goal > 0 then
			newCtx.goal = goal
			ctx = newCtx
			lastMissionId = id
			return true
		elseif not ok then
			warn(("[AOT Mission] %s failed to start: %s"):format(id, tostring(goal)))
		end
		pcall(newCtx.mission.Cleanup, newCtx)
	end
	return false
end

local function cleanupMission()
	if ctx then
		pcall(ctx.mission.Cleanup, ctx)
		ctx = nil
	end
end

-- Round loop ------------------------------------------------------------------

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

local function runIntermission(seconds: number, preview: string?)
	phase = Phases.Intermission
	setTitans(false)
	clearTitans()
	local previewDef = preview and Config.Missions[preview]
	local endsAt = serverNow() + seconds
	publish({
		Phase = phase,
		MissionTitle = previewDef and previewDef.Title or "",
		Briefing = previewDef and previewDef.Briefing or "",
		ObjectiveLabel = "",
		Status = "Prepare on the Wall. Resupply and practise in the training yard.",
		Progress = 0,
		Goal = 0,
		Lives = 0,
		Result = "",
		PhaseEndsAt = endsAt,
	})
	while serverNow() < endsAt or #Players:GetPlayers() < Config.MinPlayers do
		if #Players:GetPlayers() < Config.MinPlayers then
			endsAt = serverNow() + seconds
			publish({ PhaseEndsAt = endsAt, Status = "Waiting for players..." })
		end
		task.wait(0.5)
	end
end

local function runMission(order: { string }): (boolean, string)
	cleanupMission()
	if not startMission(order) then
		return false, "No mission could start on this map."
	end

	local def = ctx.def
	local playerCount = ctx.playerCount
	lives = Config.BaseLives + Config.LivesPerExtraPlayer * math.max(0, playerCount - 1)

	-- Fresh characters on the Wall: full gas and blades.
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(function()
			pcall(player.LoadCharacter, player)
		end)
	end

	phase = Phases.Active
	setTitans(true, def.TitanMultiplier)
	local endsAt = serverNow() + def.TimeLimit
	publish({
		Phase = phase,
		MissionTitle = def.Title,
		Briefing = def.Briefing,
		ObjectiveLabel = def.ObjectiveLabel,
		ProgressAsPercent = def.ProgressAsPercent == true,
		Progress = 0,
		Goal = ctx.goal,
		Lives = lives,
		Result = "",
		PhaseEndsAt = endsAt,
	})

	local last = os.clock()
	while true do
		task.wait(0.25)
		local now = os.clock()
		local ok, status = pcall(ctx.mission.Update, ctx, now - last)
		last = now
		if not ok then
			warn(("[AOT Mission] %s update failed: %s"):format(ctx.id, tostring(status)))
			status = nil
		end
		publish({ Progress = ctx.progress, Status = status or "" })

		if ctx.progress >= ctx.goal then
			return true, "Objective complete."
		elseif lives <= 0 then
			return false, "The squad was wiped out."
		elseif serverNow() >= endsAt then
			return false, "Time ran out."
		elseif #Players:GetPlayers() == 0 then
			return false, "Everyone left."
		end
	end
end

local function runResult(success: boolean, reason: string)
	phase = Phases.Result
	setTitans(false)
	-- XP and mission stats for everyone present (AOT_ProgressionService).
	local progressEvent = getProgressEvent()
	for _, player in ipairs(Players:GetPlayers()) do
		progressEvent:Fire(player, success and "MissionSuccess" or "MissionFailed")
	end
	publish({
		Phase = phase,
		Result = success and "Success" or "Failed",
		Status = reason,
		PhaseEndsAt = serverNow() + Config.ResultSeconds,
	})
	task.wait(Config.ResultSeconds)
end

if #missionIds == 0 then
	warn("[AOT Mission] No missions available; round loop not started.")
	return
end

local first = true
while true do
	local order = nextMissionOrder()
	runIntermission(first and Config.FirstIntermissionSeconds or Config.IntermissionSeconds, order[1])
	first = false
	local success, reason = runMission(order)
	runResult(success, reason)
	-- Leave the sealed breach etc. in place through the result screen; clean
	-- up before the next intermission.
	cleanupMission()
end
