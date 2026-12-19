-- AOT player settings: the list of settings, their choices and defaults.
-- ModuleScript: ReplicatedStorage/AOT_Shared/AOT_SettingsConfig
--
-- Used by the server (AOT_ProgressionService validates and saves them with the
-- player's data) and by the client (AOT_Settings, AOT_MenuClient). Every
-- setting is a fixed list of Options, so the menu only steps through choices
-- (easy on a controller) and the server only accepts values from the list.
--
-- To add a setting: add an entry here, then read it on the client with
-- Settings.Get(key) and react to Settings.Changed.

local SettingsConfig = {}

SettingsConfig.RemotesFolderName = "AOT_Remotes"
SettingsConfig.RemoteName = "Settings_Set" -- client -> server: (key, value)
SettingsConfig.AttributePrefix = "AOT_Setting_" -- saved values, on the Player
SettingsConfig.MenuOpenAttribute = "AOT_MenuOpen" -- set locally while the menu is open

local PERCENT_10 = { 0, 10, 20, 30, 40, 50, 60, 70, 80, 90, 100 }
local ON_OFF = { false, true }

export type Setting = {
	Key: string,
	Label: string,
	Section: string,
	Options: { any },
	Default: any,
	ConsoleDefault: any?, -- used instead of Default on Xbox / 10-foot screens
	Format: string, -- "percent" or "onoff"
}

SettingsConfig.Sections = { "Audio", "Visuals", "Controller" }

SettingsConfig.List = {
	{ Key = "MusicVolume", Label = "Music volume", Section = "Audio", Options = PERCENT_10, Default = 100, Format = "percent" },
	{ Key = "EffectsVolume", Label = "Effects volume", Section = "Audio", Options = PERCENT_10, Default = 100, Format = "percent" },
	{ Key = "UIVolume", Label = "Interface volume", Section = "Audio", Options = PERCENT_10, Default = 100, Format = "percent" },

	{ Key = "CameraShake", Label = "Camera shake", Section = "Visuals", Options = { 0, 25, 50, 75, 100 }, Default = 100, Format = "percent" },
	{ Key = "SpeedEffects", Label = "Speed lines and zoom", Section = "Visuals", Options = ON_OFF, Default = true, Format = "onoff" },
	{ Key = "HudScale", Label = "HUD size", Section = "Visuals", Options = { 100, 125, 150 }, Default = 100, ConsoleDefault = 150, Format = "percent" },

	{ Key = "AimAssist", Label = "Hook aim assist", Section = "Controller", Options = ON_OFF, Default = true, Format = "onoff" },
	{ Key = "Rumble", Label = "Rumble", Section = "Controller", Options = ON_OFF, Default = true, Format = "onoff" },
	{ Key = "ControllerHints", Label = "Button hints", Section = "Controller", Options = ON_OFF, Default = true, Format = "onoff" },
} :: { Setting }

local byKey: { [string]: Setting } = {}
for _, setting in ipairs(SettingsConfig.List) do
	byKey[setting.Key] = setting
end

function SettingsConfig.Find(key: any): Setting?
	if typeof(key) ~= "string" then
		return nil
	end
	return byKey[key]
end

function SettingsConfig.IsValid(key: any, value: any): boolean
	local setting = SettingsConfig.Find(key)
	return setting ~= nil and table.find(setting.Options, value) ~= nil
end

-- Keeps only known keys with allowed values (for loading saved data).
function SettingsConfig.Sanitize(saved: any): { [string]: any }
	local clean = {}
	if typeof(saved) == "table" then
		for key, value in pairs(saved) do
			if SettingsConfig.IsValid(key, value) then
				clean[key] = value
			end
		end
	end
	return clean
end

function SettingsConfig.FormatValue(setting: Setting, value: any): string
	if setting.Format == "onoff" then
		return value and "On" or "Off"
	end
	return tostring(value) .. "%"
end

return SettingsConfig
