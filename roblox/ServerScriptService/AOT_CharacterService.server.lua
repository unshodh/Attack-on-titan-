-- AOT character service: gear and appearance on every character.
-- Script: ServerScriptService/AOT_CharacterService
-- Requires: ServerScriptService/AOT_CharacterBuilder,
--           ReplicatedStorage/AOT_Shared/AOT_SettingsConfig
--
-- On every R15 spawn:
--   * builds the ODM gear and harness (AOT_CharacterBuilder.BuildGear), which
--     also adds the hip cable origins AOT_ODMMovementServer draws cables from
--   * applies the player's CUSTOMIZE choices (outfit, skin tone, regiment
--     cloak, hair) once their avatar has loaded
-- Choices are the player's saved settings (Player attributes
-- AOT_Setting_<key>, published by AOT_ProgressionService). When one changes,
-- the look is reapplied straight away, without respawning.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SettingsConfig = require(ReplicatedStorage:WaitForChild("AOT_Shared"):WaitForChild("AOT_SettingsConfig"))
local Builder = require(script.Parent:WaitForChild("AOT_CharacterBuilder"))

local LOOK_KEYS = { "Outfit", "SkinTone", "Regiment", "Cloak", "Hair" }
local LOOK_READY = "AOT_LookReady" -- on the character once its avatar has loaded
local APPEARANCE_WAIT = 6 -- seconds to wait for the avatar to finish loading

local function lookFor(player: Player)
	return {
		outfit = SettingsConfig.ValueFor(player, "Outfit"),
		skinTone = SettingsConfig.ValueFor(player, "SkinTone"),
		regiment = SettingsConfig.ValueFor(player, "Regiment"),
		cloak = SettingsConfig.ValueFor(player, "Cloak"),
		hair = SettingsConfig.ValueFor(player, "Hair"),
	}
end

local function apply(player: Player, character: Model)
	if player.Character ~= character or not character.Parent then
		return
	end
	local ok, err = pcall(Builder.ApplyAppearance, character, lookFor(player))
	if not ok then
		warn(("[AOT Character] Could not apply %s's look: %s"):format(player.Name, tostring(err)))
	end
end

local function setupCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		return
	end
	for _, name in ipairs({ "UpperTorso", "LowerTorso", "LeftHand", "RightHand" }) do
		character:WaitForChild(name, 10)
	end
	-- Wait for the avatar to finish loading first: loading can replace body
	-- parts, which would leave gear welded to the old ones.
	local deadline = os.clock() + APPEARANCE_WAIT
	while not player:HasAppearanceLoaded() and os.clock() < deadline and player.Character == character do
		task.wait(0.1)
	end
	if player.Character ~= character or not character.Parent then
		return
	end
	local ok, err = pcall(Builder.BuildGear, character)
	if not ok then
		warn(("[AOT Character] Could not build gear for %s: %s"):format(player.Name, tostring(err)))
	end
	character:SetAttribute(LOOK_READY, true)
	apply(player, character)

	-- Accessories that arrive later (slow loads) get the same treatment.
	local pending = false
	character.ChildAdded:Connect(function(child)
		if pending or not (child:IsA("Accessory") or child:IsA("Clothing") or child:IsA("ShirtGraphic") or child:IsA("BodyColors")) then
			return
		end
		pending = true
		task.delay(0.2, function()
			pending = false
			apply(player, character)
		end)
	end)
end

local function bindPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		setupCharacter(player, character)
	end)
	for _, key in ipairs(LOOK_KEYS) do
		player:GetAttributeChangedSignal(SettingsConfig.AttributePrefix .. key):Connect(function()
			-- Before the avatar has loaded, setupCharacter applies the look itself.
			local character = player.Character
			if character and character:GetAttribute(LOOK_READY) then
				apply(player, character)
			end
		end)
	end
	if player.Character then
		task.spawn(setupCharacter, player, player.Character)
	end
end

Players.PlayerAdded:Connect(bindPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	bindPlayer(player)
end
