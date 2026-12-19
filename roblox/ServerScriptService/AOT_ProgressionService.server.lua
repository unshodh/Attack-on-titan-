-- AOT progression service: saved stats, XP, ranks and perks.
-- Script: ServerScriptService/AOT_ProgressionService
-- Requires: ReplicatedStorage/AOT_Shared/AOT_Progression, AOT_SettingsConfig
--
-- * Loads each player's saved data from a DataStore, saves on leave, every
--   AUTOSAVE_SECONDS and on server shutdown.
-- * Awards XP for titan kills (ServerStorage/AOT_ServerEvents/TitanKilled) and
--   for mission events (AOT_ServerEvents/ProgressEvent(player, kind)), where
--   kind is "MissionSuccess", "MissionFailed" or "SoldierRescued".
-- * Publishes XP, rank and perks as Player attributes, and owns leaderstats
--   (Rank, Kills, Missions).
-- * Saves each player's menu settings with their data: validates changes sent
--   on ReplicatedStorage/AOT_Remotes/Settings_Set and publishes saved values
--   as Player attributes (AOT_Setting_<key>).
-- In places that can't use DataStores (unpublished, or Studio without API
-- access) progress works for the session but is not saved; the player's
-- AOT_ProgressSaving attribute is false and the HUD says so.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Progression = require(ReplicatedStorage:WaitForChild("AOT_Shared"):WaitForChild("AOT_Progression"))
local SettingsConfig = require(ReplicatedStorage:WaitForChild("AOT_Shared"):WaitForChild("AOT_SettingsConfig"))
local Attributes = Progression.Attributes

local DATASTORE_NAME = "AOT_PlayerData_v1"
local AUTOSAVE_SECONDS = 120
local LOAD_ATTEMPTS = 3

local DEFAULT_DATA = {
	Version = 1,
	XP = 0,
	Kills = 0,
	AbnormalKills = 0,
	MissionsPlayed = 0,
	MissionsWon = 0,
	SoldiersRescued = 0,
}

-- Server events ------------------------------------------------------------------

local function getOrCreate(parent: Instance, className: string, name: string): Instance
	local existing = parent:FindFirstChild(name)
	if existing then
		return existing
	end
	local created = Instance.new(className)
	created.Name = name
	created.Parent = parent
	return created
end

local serverEvents = getOrCreate(ServerStorage, "Folder", "AOT_ServerEvents")
local titanKilledEvent = getOrCreate(serverEvents, "BindableEvent", "TitanKilled") :: BindableEvent
local progressEvent = getOrCreate(serverEvents, "BindableEvent", "ProgressEvent") :: BindableEvent

-- DataStore -------------------------------------------------------------------

-- PlaceId 0 means an unpublished place: DataStores can't work, so don't wait
-- on failing calls.
local store: DataStore? = nil
if game.PlaceId ~= 0 then
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(DATASTORE_NAME)
	end)
	if ok then
		store = result
	else
		warn("[AOT Progression] DataStores unavailable; progress will not be saved: " .. tostring(result))
	end
else
	warn("[AOT Progression] Unpublished place: progress works this session but is not saved.")
end

local function keyFor(player: Player): string
	return "player_" .. player.UserId
end

local function withDefaults(saved: any)
	local data: { [string]: any } = table.clone(DEFAULT_DATA)
	if typeof(saved) == "table" then
		for key, default in pairs(DEFAULT_DATA) do
			if typeof(saved[key]) == typeof(default) then
				data[key] = saved[key]
			end
		end
	end
	-- Only settings the player changed are stored; the rest use defaults.
	data.Settings = SettingsConfig.Sanitize(typeof(saved) == "table" and saved.Settings or nil)
	return data
end

-- Profiles --------------------------------------------------------------------

type Profile = {
	data: { [string]: any }, -- numbers, plus the Settings table
	ready: boolean, -- data loaded (or given up loading)
	saving: boolean, -- false: never write (load failed or no DataStore)
	dirty: boolean,
	pending: { () -> () }, -- rewards that arrived while loading
}

local profiles: { [Player]: Profile } = {}
local activeSaves = 0 -- DataStore writes in flight (shutdown waits for them)

local function leaderstat(player: Player, className: string, name: string): ValueBase
	local leaderstats = getOrCreate(player, "Folder", "leaderstats")
	return getOrCreate(leaderstats, className, name) :: ValueBase
end

local function publish(player: Player, profile: Profile)
	local data = profile.data
	local rankIndex = Progression.RankIndexForXP(data.XP)
	local rank = Progression.Ranks[rankIndex]
	local perks = Progression.PerksForRank(rankIndex)

	player:SetAttribute(Attributes.XP, data.XP)
	player:SetAttribute(Attributes.RankIndex, rankIndex)
	player:SetAttribute(Attributes.RankName, rank.Name)
	player:SetAttribute(Attributes.Saving, profile.saving)
	for key, value in pairs(perks) do
		player:SetAttribute(Attributes[key], value)
	end

	local rankStat = leaderstat(player, "StringValue", "Rank") :: StringValue
	local killsStat = leaderstat(player, "IntValue", "Kills") :: IntValue
	local missionsStat = leaderstat(player, "IntValue", "Missions") :: IntValue
	rankStat.Value = rank.Name
	killsStat.Value = data.Kills
	missionsStat.Value = data.MissionsWon
	for _, setting in ipairs(SettingsConfig.List) do
		player:SetAttribute(SettingsConfig.AttributePrefix .. setting.Key, data.Settings[setting.Key])
	end
	-- Set last, so clients see the loaded values before the flag.
	player:SetAttribute(Attributes.Loaded, profile.ready)
end

-- Runs `change` on the player's data now, or once loading finishes.
local function modify(player: Player, change: (data: { [string]: any }) -> ())
	local profile = profiles[player]
	if not profile then
		return
	end
	local function apply()
		change(profile.data)
		profile.dirty = true
		publish(player, profile)
	end
	if profile.ready then
		apply()
	else
		table.insert(profile.pending, apply)
	end
end

local function save(player: Player, profile: Profile)
	if not store or not profile.saving or not profile.dirty then
		return
	end
	local snapshot = table.clone(profile.data)
	snapshot.Settings = table.clone(profile.data.Settings)
	-- Clear before the yielding call: rewards that arrive while it is in
	-- flight mark the profile dirty again and are saved next time.
	profile.dirty = false
	activeSaves += 1
	local ok, err = pcall(function()
		store:UpdateAsync(keyFor(player), function()
			return snapshot
		end)
	end)
	activeSaves -= 1
	if not ok then
		profile.dirty = true
		warn(("[AOT Progression] Save failed for %s: %s"):format(player.Name, tostring(err)))
	end
end

local function load(player: Player)
	local profile: Profile = { data = withDefaults(nil), ready = false, saving = false, dirty = false, pending = {} }
	profiles[player] = profile
	publish(player, profile) -- leaderstats appear immediately as Trainee

	if store then
		for attempt = 1, LOAD_ATTEMPTS do
			local ok, result = pcall(function()
				return store:GetAsync(keyFor(player))
			end)
			if ok then
				profile.data = withDefaults(result)
				profile.saving = true
				break
			end
			warn(("[AOT Progression] Load attempt %d failed for %s: %s"):format(attempt, player.Name, tostring(result)))
			if attempt < LOAD_ATTEMPTS then
				task.wait(2 ^ attempt)
			end
		end
		if not profile.saving then
			-- Never overwrite saved progress we couldn't read.
			warn(("[AOT Progression] %s plays this session without saving."):format(player.Name))
		end
	end

	if profiles[player] ~= profile then
		return -- left while loading
	end
	profile.ready = true
	publish(player, profile)
	for _, apply in ipairs(profile.pending) do
		apply()
	end
	table.clear(profile.pending)
end

-- Settings -------------------------------------------------------------------

local remotes = getOrCreate(ReplicatedStorage, "Folder", SettingsConfig.RemotesFolderName)
local settingsRemote = getOrCreate(remotes, "RemoteEvent", SettingsConfig.RemoteName) :: RemoteEvent

-- Each player may change at most SETTINGS_BURST settings at once, refilled
-- at SETTINGS_PER_SECOND (the client already batches rapid changes).
local SETTINGS_BURST = 20
local SETTINGS_PER_SECOND = 4
local settingsBudget: { [Player]: { tokens: number, at: number } } = {}

settingsRemote.OnServerEvent:Connect(function(player, key, value)
	if not SettingsConfig.IsValid(key, value) then
		return
	end
	local now = os.clock()
	local budget = settingsBudget[player] or { tokens = SETTINGS_BURST, at = now }
	budget.tokens = math.min(SETTINGS_BURST, budget.tokens + (now - budget.at) * SETTINGS_PER_SECOND)
	budget.at = now
	settingsBudget[player] = budget
	if budget.tokens < 1 then
		return
	end
	budget.tokens -= 1
	modify(player, function(data)
		data.Settings[key] = value
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	settingsBudget[player] = nil
end)

Players.PlayerAdded:Connect(load)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(load, player)
end

Players.PlayerRemoving:Connect(function(player)
	local profile = profiles[player]
	profiles[player] = nil
	if profile and profile.ready then
		save(player, profile)
	end
end)

game:BindToClose(function()
	for player, profile in pairs(profiles) do
		if profile.ready then
			task.spawn(save, player, profile)
		end
	end
	-- Also waits for saves PlayerRemoving already started: at shutdown it can
	-- run first and take players out of `profiles` before this loop.
	local deadline = os.clock() + 25
	while activeSaves > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
end)

task.spawn(function()
	while true do
		task.wait(AUTOSAVE_SECONDS)
		for player, profile in pairs(profiles) do
			if profile.ready then
				task.spawn(save, player, profile)
			end
		end
	end
end)

-- Rewards ---------------------------------------------------------------------

titanKilledEvent.Event:Connect(function(killer: Player, titan: Model)
	if typeof(killer) ~= "Instance" or not killer:IsA("Player") or titan:GetAttribute("AOT_TrainingDummy") == true then
		return
	end
	local typeName = titan:GetAttribute("AOT_TitanType")
	local xp = Progression.XP.KillByType[typeName] or Progression.XP.KillDefault
	modify(killer, function(data)
		data.XP += xp
		data.Kills += 1
		if typeName == "Abnormal" then
			data.AbnormalKills += 1
		end
	end)
end)

local PROGRESS_KINDS = {
	MissionSuccess = function(data)
		data.XP += Progression.XP.MissionSuccess
		data.MissionsPlayed += 1
		data.MissionsWon += 1
	end,
	MissionFailed = function(data)
		data.XP += Progression.XP.MissionFailed
		data.MissionsPlayed += 1
	end,
	SoldierRescued = function(data)
		data.XP += Progression.XP.SoldierRescued
		data.SoldiersRescued += 1
	end,
}

progressEvent.Event:Connect(function(player: Player, kind: string)
	local change = PROGRESS_KINDS[kind]
	if change and typeof(player) == "Instance" and player:IsA("Player") then
		modify(player, change)
	else
		warn("[AOT Progression] Unknown progress event: " .. tostring(kind))
	end
end)
