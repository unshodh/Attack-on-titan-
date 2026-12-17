-- AOT ODM equipment attachment layout helper
-- ModuleScript: ServerScriptService/AOT_ODMAttachmentLayout
-- Uses standard Roblox R15 body attachment names. Each Accessory Handle must
-- contain an Attachment with the exact matching name. Verify offsets on a
-- real R15 avatar; these names alone do not guarantee visual fit.

local Layout = {}

local SLOT_ATTACHMENT = {
	Belt = "WaistCenterAttachment",
	LeftHousing = "LeftHipAttachment",
	RightHousing = "RightHipAttachment",
	LeftGrip = "LeftGripAttachment",
	RightGrip = "RightGripAttachment",
	BackCanister = "BodyBackAttachment",
}

function Layout.GetAttachmentName(slot: string): string?
	return SLOT_ATTACHMENT[slot]
end

function Layout.ValidateSlotAccessory(accessory: Accessory, slot: string): (boolean, string?)
	local expected = SLOT_ATTACHMENT[slot]
	if not expected then
		return false, ("Unknown ODM slot: %s"):format(slot)
	end
	local handle = accessory:FindFirstChild("Handle")
	if not handle or not handle:IsA("BasePart") then
		return false, "Accessory is missing a BasePart named Handle."
	end
	local attachment = handle:FindFirstChild(expected)
	if not attachment or not attachment:IsA("Attachment") then
		return false, ("Handle is missing an Attachment named %s."):format(expected)
	end
	return true, nil
end

function Layout.ValidateCharacterSlots(_character: Model, slots: {[string]: Accessory}): (boolean, {string})
	local errors = {}
	for slot, accessory in pairs(slots) do
		local ok, reason = Layout.ValidateSlotAccessory(accessory, slot)
		if not ok then
			table.insert(errors, slot .. ": " .. (reason or "invalid accessory"))
		end
	end
	return #errors == 0, errors
end

function Layout.GetSlotMap()
	return table.clone(SLOT_ATTACHMENT)
end

return Layout
