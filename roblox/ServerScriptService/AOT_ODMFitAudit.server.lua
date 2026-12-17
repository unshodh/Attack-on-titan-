-- AOT ODM fit audit for Roblox Studio
-- Script: ServerScriptService/AOT_ODMFitAudit
-- Read-only structural audit. It does not certify visual fit or animation clearance.

local Players = game:GetService("Players")
local Layout = require(script.Parent:WaitForChild("AOT_ODMAttachmentLayout"))

local EXPECTED = {
	"ODM_Belt", "ODM_LeftHousing", "ODM_RightHousing",
	"ODM_LeftGrip", "ODM_RightGrip", "ODM_BackCanister",
}

local SLOT_BY_ACCESSORY = {
	ODM_Belt = "Belt",
	ODM_LeftHousing = "LeftHousing",
	ODM_RightHousing = "RightHousing",
	ODM_LeftGrip = "LeftGrip",
	ODM_RightGrip = "RightGrip",
	ODM_BackCanister = "BackCanister",
}

local function audit(character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		warn("[AOT ODM Audit] Character is not a standard R15 character:", character:GetFullName())
		return
	end

	local failures = {}
	for _, accessoryName in ipairs(EXPECTED) do
		local slot = SLOT_BY_ACCESSORY[accessoryName]
		local accessory = character:FindFirstChild(accessoryName)
		if not accessory or not accessory:IsA("Accessory") then
			table.insert(failures, accessoryName .. " is missing.")
			continue
		end

		local bodyOk, bodyReason = Layout.ValidateCharacterAttachment(character, slot)
		if not bodyOk then table.insert(failures, bodyReason or (slot .. " body attachment failed")) end

		local accessoryOk, accessoryReason = Layout.ValidateSlotAccessory(accessory, slot)
		if not accessoryOk then table.insert(failures, accessoryName .. ": " .. (accessoryReason or "invalid Handle attachment")) end

		local handle = accessory:FindFirstChild("Handle")
		if handle and handle:IsA("BasePart") then
			if handle.Anchored then table.insert(failures, accessoryName .. " Handle is Anchored.") end
			if handle.CanCollide then table.insert(failures, accessoryName .. " Handle CanCollide is true.") end
		end
	end

	if #failures == 0 then
		print("[AOT ODM Audit] All six ODM accessory/body attachment pairs passed structural checks. Test visual fit and movement manually.")
	else
		for _, message in ipairs(failures) do warn("[AOT ODM Audit] CHECK:", message) end
	end
end

local function bind(player: Player)
	player.CharacterAdded:Connect(function(character)
		task.wait(2)
		audit(character)
	end)
	if player.Character then task.defer(audit, player.Character) end
end

Players.PlayerAdded:Connect(bind)
for _, player in ipairs(Players:GetPlayers()) do bind(player) end
