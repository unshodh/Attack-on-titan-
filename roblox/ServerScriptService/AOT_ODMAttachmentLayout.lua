-- AOT ODM equipment attachment layout helper
-- ModuleScript: ServerScriptService/AOT_ODMAttachmentLayout
-- Maps ODM slots to standard R15 body attachments and their expected body parts.
-- Accessory Handle offsets still require visual validation on a real R15 avatar.

local Layout = {}

-- Standard R15 bodies have no hip accessory attachments (no LeftHipAttachment
-- or RightHipAttachment; LowerTorso only has WaistCenter/WaistFront/WaistBack
-- plus the HipRigAttachment joints). Both hip housings therefore mount on
-- WaistBackAttachment; give each Handle attachment its own left/right offset.
local SLOT_LAYOUT = {
	Belt = { attachment = "WaistCenterAttachment", bodyPart = "LowerTorso" },
	LeftHousing = { attachment = "WaistBackAttachment", bodyPart = "LowerTorso" },
	RightHousing = { attachment = "WaistBackAttachment", bodyPart = "LowerTorso" },
	LeftGrip = { attachment = "LeftGripAttachment", bodyPart = "LeftHand" },
	RightGrip = { attachment = "RightGripAttachment", bodyPart = "RightHand" },
	BackCanister = { attachment = "BodyBackAttachment", bodyPart = "UpperTorso" },
}

function Layout.GetAttachmentName(slot: string): string?
	local entry = SLOT_LAYOUT[slot]
	return entry and entry.attachment or nil
end

function Layout.GetExpectedBodyPart(slot: string): string?
	local entry = SLOT_LAYOUT[slot]
	return entry and entry.bodyPart or nil
end

function Layout.ValidateCharacterAttachment(character: Model, slot: string): (boolean, string?)
	local entry = SLOT_LAYOUT[slot]
	if not entry then
		return false, ("Unknown ODM slot: %s"):format(slot)
	end
	local bodyPart = character:FindFirstChild(entry.bodyPart)
	if not bodyPart or not bodyPart:IsA("BasePart") then
		return false, ("R15 body part %s is missing."):format(entry.bodyPart)
	end
	local attachment = bodyPart:FindFirstChild(entry.attachment)
	if not attachment or not attachment:IsA("Attachment") then
		return false, ("%s is missing Attachment %s."):format(entry.bodyPart, entry.attachment)
	end
	return true, nil
end

function Layout.ValidateSlotAccessory(accessory: Accessory, slot: string): (boolean, string?)
	local attachmentName = Layout.GetAttachmentName(slot)
	if not attachmentName then
		return false, ("Unknown ODM slot: %s"):format(slot)
	end
	local handle = accessory:FindFirstChild("Handle")
	if not handle or not handle:IsA("BasePart") then
		return false, "Accessory is missing a BasePart named Handle."
	end
	local attachment = handle:FindFirstChild(attachmentName)
	if not attachment or not attachment:IsA("Attachment") then
		return false, ("Handle is missing an Attachment named %s."):format(attachmentName)
	end
	return true, nil
end

function Layout.ValidateCharacterSlots(character: Model, slots: {[string]: Accessory}): (boolean, {string})
	local errors = {}
	for slot, accessory in pairs(slots) do
		local bodyOk, bodyReason = Layout.ValidateCharacterAttachment(character, slot)
		if not bodyOk then
			table.insert(errors, slot .. ": " .. (bodyReason or "body attachment invalid"))
		end
		local accessoryOk, accessoryReason = Layout.ValidateSlotAccessory(accessory, slot)
		if not accessoryOk then
			table.insert(errors, slot .. ": " .. (accessoryReason or "accessory invalid"))
		end
	end
	return #errors == 0, errors
end

function Layout.GetSlotMap()
	local copy = {}
	for slot, entry in pairs(SLOT_LAYOUT) do
		copy[slot] = { attachment = entry.attachment, bodyPart = entry.bodyPart }
	end
	return copy
end

return Layout
