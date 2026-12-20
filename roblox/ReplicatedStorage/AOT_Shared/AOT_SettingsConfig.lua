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
	Format: string, -- "percent", "onoff" or "choice" (labels in OptionLabels)
	OptionLabels: { string }?,
}

-- Sections shown on the SETTINGS page; CharacterSections on CUSTOMIZE.
SettingsConfig.Sections = { "Audio", "Visuals", "Controller" }
SettingsConfig.CharacterSections = { "Character" }

-- Character appearance (applied by AOT_CharacterService on the server).
SettingsConfig.SkinTones = {
	Color3.fromRGB(255, 224, 196),
	Color3.fromRGB(241, 200, 168),
	Color3.fromRGB(226, 180, 142),
	Color3.fromRGB(204, 152, 112),
	Color3.fromRGB(176, 122, 86),
	Color3.fromRGB(140, 94, 64),
	Color3.fromRGB(106, 70, 48),
	Color3.fromRGB(78, 52, 38),
}
SettingsConfig.Regiments = {
	Survey = { Label = "Survey Corps", Cloak = Color3.fromRGB(46, 76, 54) },
	Garrison = { Label = "Garrison", Cloak = Color3.fromRGB(116, 40, 40) },
	Police = { Label = "Military Police", Cloak = Color3.fromRGB(40, 60, 64) },
	Cadet = { Label = "Cadet Corps", Cloak = nil }, -- cadets have no cloak
}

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

	{ Key = "Outfit", Label = "Outfit", Section = "Character", Options = { "Uniform", "Avatar" }, Default = "Uniform", Format = "choice",
		OptionLabels = { "Uniform", "My avatar" } },
	{ Key = "SkinTone", Label = "Skin tone", Section = "Character", Options = { 0, 1, 2, 3, 4, 5, 6, 7, 8 }, Default = 0, Format = "choice",
		OptionLabels = { "My avatar", "Tone 1", "Tone 2", "Tone 3", "Tone 4", "Tone 5", "Tone 6", "Tone 7", "Tone 8" } },
	{ Key = "Regiment", Label = "Regiment", Section = "Character", Options = { "Survey", "Garrison", "Police", "Cadet" }, Default = "Survey", Format = "choice",
		OptionLabels = { "Survey Corps", "Garrison", "Military Police", "Cadets" } },
	{ Key = "Cloak", Label = "Cloak", Section = "Character", Options = ON_OFF, Default = false, Format = "onoff" },
	{ Key = "Hair", Label = "Hair and hats", Section = "Character", Options = { "Avatar", "None" }, Default = "Avatar", Format = "choice",
		OptionLabels = { "My avatar's", "None" } },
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

-- The value to use for a player: their saved choice, or the default.
function SettingsConfig.ValueFor(player: Player, key: string): any
	local setting = SettingsConfig.Find(key)
	if not setting then
		return nil
	end
	local saved = player:GetAttribute(SettingsConfig.AttributePrefix .. key)
	if saved ~= nil and table.find(setting.Options, saved) then
		return saved
	end
	return setting.Default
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
	elseif setting.Format == "choice" then
		local index = table.find(setting.Options, value)
		return (index and setting.OptionLabels and setting.OptionLabels[index]) or tostring(value)
	end
	return tostring(value) .. "%"
end

return SettingsConfig
