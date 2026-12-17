-- AOT ODM fit audit for Roblox Studio
-- Script: ServerScriptService/AOT_ODMFitAudit
-- Read-only structural and attachment-alignment audit.
-- This cannot certify silhouette, clipping, or animation clearance.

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

local POSITION_TOLERANCE = 0.02 -- studs
local ANGLE_TOLERANCE = math.rad(1) -- radians

local function getBodyAttachment(character: Model, slot: string): Attachment?
	local bodyPartName = Layout.GetExpectedBodyPart(slot)
	local attachmentName = Layout.GetAttachmentName(slot)
	if not bodyPartName or not attachmentName then return nil end
	local bodyPart = character:FindFirstChild(bodyPartName)
	if not bodyPart then return nil end
	local attachment = bodyPart:FindFirstChild(attachmentName)
	if attachment and attachment:IsA("Attachment") then return attachment end
	return nil
end

local function audit(character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		warn("[AOT ODM Audit] Character is not a standard R15 character:", character:GetFullName())
		return
	end

	local failures, alignmentChecks = {}, 0
	for _, accessoryName in ipairs(EXPECTED) do
		local slot = SLOT_BY_ACCESSORY[accessoryName]
		local accessory = character:FindFirstChild(accessoryName)
		if not accessory or not accessory:IsA("Accessory") then
			table.insert(failures, accessoryName .. " is missing.")
			continue
		end

		local bodyOk, bodyReason = Layout.ValidateCharacterAttachment(character, slot)
		if not bodyOk then
			table.insert(failures, bodyReason or (slot .. " body attachment failed"))
			continue
		end

		local accessoryOk, accessoryReason = Layout.ValidateSlotAccessory(accessory, slot)
		if not accessoryOk then
			table.insert(failures, accessoryName .. ": " .. (accessoryReason or "invalid Handle attachment"))
			continue
		end

		local handle = accessory:FindFirstChild("Handle")
		if not handle or not handle:IsA("BasePart") then continue end
		if handle.Anchored then table.insert(failures, accessoryName .. " Handle is Anchored.") end
		if handle.CanCollide then table.insert(failures, accessoryName .. " Handle CanCollide is true.") end

		local bodyAttachment = getBodyAttachment(character, slot)
		local handleAttachment = handle:FindFirstChild(Layout.GetAttachmentName(slot))
		if bodyAttachment and handleAttachment and handleAttachment:IsA("Attachment") then
			local relative = bodyAttachment.WorldCFrame:ToObjectSpace(handleAttachment.WorldCFrame)
			local positionError = relative.Position.Magnitude
			local _, angleError = relative:ToAxisAngle()
			alignmentChecks += 1
			if positionError > POSITION_TOLERANCE or angleError > ANGLE_TOLERANCE then
				table.insert(failures, ("%s attachment alignment offset: %.4f studs, %.2f degrees."):format(
					accessoryName, positionError, math.deg(angleError)
				))
			else
				print(("[AOT ODM Audit] ALIGN PASS: %s (%.4f studs, %.2f degrees)"):format(
					accessoryName, positionError, math.deg(angleError)
				))
			end
		end
	end

	if #failures == 0 and alignmentChecks == #EXPECTED then
		print("[AOT ODM Audit] All six accessory pairs passed structural and attachment-alignment checks. Visual fit and movement still require manual testing.")
	else
		for _, message in ipairs(failures) do warn("[AOT ODM Audit] CHECK:", message) end
		if alignmentChecks ~= #EXPECTED then
			warn(("[AOT ODM Audit] Only %d of %d attachment pairs could be alignment-checked."):format(alignmentChecks, #EXPECTED))
		end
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
