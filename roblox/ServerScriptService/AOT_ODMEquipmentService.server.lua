-- AOT ODM accessory equip service
-- Script: ServerScriptService/AOT_ODMEquipmentService
-- Expects prebuilt Accessory instances in ServerStorage/AOT_ServerAssets/ODM.
-- This equips only accessories that pass basic slot validation.
-- The attachment offsets and actual fit must be authored/tested in Studio.

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local odmAssets = ServerStorage:WaitForChild("AOT_ServerAssets"):WaitForChild("ODM")
local Layout = require(script.Parent:WaitForChild("AOT_ODMAttachmentLayout"))

local SLOT_TO_ASSET = {
	Belt = "ODM_Belt",
	LeftHousing = "ODM_LeftHousing",
	RightHousing = "ODM_RightHousing",
	LeftGrip = "ODM_LeftGrip",
	RightGrip = "ODM_RightGrip",
	BackCanister = "ODM_BackCanister",
}

local function removePrevious(character: Model, assetName: string)
	local previous = character:FindFirstChild(assetName)
	if previous and previous:IsA("Accessory") then
		previous:Destroy()
	end
end

local function equipSlot(player: Player, slot: string)
	local character = player.Character
	if not character then return false, "Character is not spawned." end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		return false, "ODM equipment requires a standard R15 Humanoid."
	end

	local assetName = SLOT_TO_ASSET[slot]
	if not assetName then return false, "Unknown equipment slot." end
	local template = odmAssets:FindFirstChild(assetName)
	if not template or not template:IsA("Accessory") then
		return false, ("Missing Accessory template: %s"):format(assetName)
	end

	local candidate = template:Clone()
	local valid, reason = Layout.ValidateSlotAccessory(candidate, slot)
	if not valid then
		candidate:Destroy()
		return false, reason
	end

	removePrevious(character, assetName)
	local ok, err = pcall(function()
		humanoid:AddAccessory(candidate)
	end)
	if not ok then
		candidate:Destroy()
		return false, tostring(err)
	end
	return true, nil
end

local function equipFullSet(player: Player)
	for slot in pairs(SLOT_TO_ASSET) do
		local ok, reason = equipSlot(player, slot)
		if not ok then
			warn(("[AOT ODM] %s failed for %s: %s"):format(slot, player.Name, tostring(reason)))
		end
	end
end

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function()
		task.wait(1)
		equipFullSet(player)
	end)
end)

for _, player in ipairs(Players:GetPlayers()) do
	if player.Character then
		task.defer(equipFullSet, player)
	end
	player.CharacterAdded:Connect(function()
		task.wait(1)
		equipFullSet(player)
	end)
end
