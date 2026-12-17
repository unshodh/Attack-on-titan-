-- AOT ODM accessory equip service
-- Script: ServerScriptService/AOT_ODMEquipmentService
-- Expects prebuilt Accessory instances in ServerStorage/AOT_ServerAssets/ODM.
-- Server-authoritative equip with standard R15 attachment preflight.
-- Attachment offsets and actual fit must still be authored/tested in Studio.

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

local function characterHasBodyAttachment(character: Model, attachmentName: string): boolean
	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant:IsA("Accessory") then
			continue
		end
		if descendant:IsA("Attachment") and descendant.Name == attachmentName then
			return true
		end
	end
	return false
end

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
	local attachmentName = Layout.GetAttachmentName(slot)
	if not attachmentName then return false, "No attachment mapping exists for this slot." end
	if not characterHasBodyAttachment(character, attachmentName) then
		return false, ("R15 character is missing body attachment %s."):format(attachmentName)
	end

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

	-- Keep the previous item if the replacement cannot be prepared.
	local ok, err = pcall(function()
		humanoid:AddAccessory(candidate)
	end)
	if not ok then
		candidate:Destroy()
		return false, tostring(err)
	end
	removePrevious(character, assetName)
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

local function bindPlayer(player: Player)
	player.CharacterAdded:Connect(function()
		task.wait(1)
		if player.Parent then equipFullSet(player) end
	end)
	if player.Character then
		task.defer(equipFullSet, player)
	end
end

Players.PlayerAdded:Connect(bindPlayer)
for _, player in ipairs(Players:GetPlayers()) do bindPlayer(player) end
