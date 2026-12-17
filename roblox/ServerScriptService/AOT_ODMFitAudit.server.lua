-- AOT ODM fit audit for Roblox Studio
-- Script: ServerScriptService/AOT_ODMFitAudit
-- Read-only audit of an equipped R15 ODM set. It does not reposition assets.

local Players = game:GetService("Players")

local EXPECTED = {
	ODM_Belt = "WaistCenter",
	ODM_LeftHousing = "LeftHip",
	ODM_RightHousing = "RightHip",
	ODM_LeftGrip = "LeftHand",
	ODM_RightGrip = "RightHand",
	ODM_BackCanister = "BodyBack",
}

local function findAttachmentOnCharacter(character: Model, name: string): Attachment?
	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant:IsA("Attachment") and descendant.Name == name then
			return descendant
		end
	end
	return nil
end

local function audit(character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		warn("[AOT ODM Audit] Character is not a standard R15 character:", character:GetFullName())
		return
	end

	local failures, passes = {}, {}
	for accessoryName, attachmentName in pairs(EXPECTED) do
		local accessory = character:FindFirstChild(accessoryName)
		if not accessory or not accessory:IsA("Accessory") then
			table.insert(failures, accessoryName .. " is missing.")
			continue
		end

		local handle = accessory:FindFirstChild("Handle")
		if not handle or not handle:IsA("BasePart") then
			table.insert(failures, accessoryName .. " has no BasePart Handle.")
			continue
		end
		local attachment = handle:FindFirstChild(attachmentName)
		if not attachment or not attachment:IsA("Attachment") then
			table.insert(failures, accessoryName .. " missing Handle attachment " .. attachmentName .. ".")
			continue
		end
		if handle.Anchored then
			table.insert(failures, accessoryName .. " Handle is Anchored.")
		else
			table.insert(passes, accessoryName .. " has an unanchored Handle.")
		end
		if handle.CanCollide then
			table.insert(failures, accessoryName .. " Handle CanCollide is true.")
		end
		if not findAttachmentOnCharacter(character, attachmentName) then
			table.insert(failures, "No matching " .. attachmentName .. " attachment found on character.")
		end
	end

	for _, message in ipairs(passes) do print("[AOT ODM Audit] PASS:", message) end
	for _, message in ipairs(failures) do warn("[AOT ODM Audit] CHECK:", message) end
	if #failures == 0 then
		print("[AOT ODM Audit] Structural checks passed. Visual fit and joint clearance still require manual testing.")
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
