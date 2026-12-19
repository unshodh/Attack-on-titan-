-- The local player's settings, shared by every LocalScript.
-- ModuleScript: ReplicatedStorage/AOT_Shared/AOT_Settings (client only)
-- Requires: AOT_SettingsConfig, AOT_Progression
--
--   Settings.Get(key)         current value (default until saved data loads)
--   Settings.Set(key, value)  change it now and save it (sent to the server)
--   Settings.Changed          fires (key, value) on every change
--
-- Saved values arrive as Player attributes (AOT_Setting_<key>) from
-- AOT_ProgressionService. They are read once, when the player's data has
-- loaded; settings the player changed before that keep the newer choice.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("AOT_Shared")
local SettingsConfig = require(shared:WaitForChild("AOT_SettingsConfig"))
local Progression = require(shared:WaitForChild("AOT_Progression"))

local player = Players.LocalPlayer

local SEND_DELAY = 0.4 -- wait for the player to stop stepping through options

local Settings = {}

local changed = Instance.new("BindableEvent")
Settings.Changed = changed.Event

local values: { [string]: any } = {}
local changedBeforeLoad: { [string]: boolean } = {}
local loaded = false
local sendTokens: { [string]: number } = {}

local tenFoot = GuiService:IsTenFootInterface()
for _, setting in ipairs(SettingsConfig.List) do
	if tenFoot and setting.ConsoleDefault ~= nil then
		values[setting.Key] = setting.ConsoleDefault
	else
		values[setting.Key] = setting.Default
	end
end

local remote: RemoteEvent? = nil
task.spawn(function()
	local folder = ReplicatedStorage:WaitForChild(SettingsConfig.RemotesFolderName)
	remote = folder:WaitForChild(SettingsConfig.RemoteName) :: RemoteEvent
end)

local function apply(key: string, value: any)
	if values[key] == value then
		return
	end
	values[key] = value
	changed:Fire(key, value)
end

function Settings.Get(key: string): any
	return values[key]
end

function Settings.Set(key: string, value: any)
	if not SettingsConfig.IsValid(key, value) then
		warn(("[AOT Settings] Ignored invalid setting %s = %s"):format(tostring(key), tostring(value)))
		return
	end
	if not loaded then
		changedBeforeLoad[key] = true
	end
	apply(key, value)

	-- Send once the player stops changing this setting.
	local token = (sendTokens[key] or 0) + 1
	sendTokens[key] = token
	task.delay(SEND_DELAY, function()
		if sendTokens[key] == token and remote then
			remote:FireServer(key, values[key])
		end
	end)
end

local function loadSaved()
	if loaded or player:GetAttribute(Progression.Attributes.Loaded) ~= true then
		return
	end
	loaded = true
	for _, setting in ipairs(SettingsConfig.List) do
		local saved = player:GetAttribute(SettingsConfig.AttributePrefix .. setting.Key)
		if saved ~= nil and not changedBeforeLoad[setting.Key] and SettingsConfig.IsValid(setting.Key, saved) then
			apply(setting.Key, saved)
		end
	end
end

player:GetAttributeChangedSignal(Progression.Attributes.Loaded):Connect(loadSaved)
loadSaved()

function Settings.IsMenuOpen(): boolean
	return player:GetAttribute(SettingsConfig.MenuOpenAttribute) == true
end

return Settings
