-- AOT ODM equipment attachment layout helper
-- ModuleScript: ServerScriptService/AOT_ODMAttachmentLayout
-- Positions accessory handles relative to standard R15 body attachments.
-- Call only after the ODM accessory has been authored with the named attachment
-- inside Handle. Validate all attachment offsets on a real R15 avatar.

local Layout = {}

local SLOT_ATTACHMENT = {
	Belt = "WaistCenter",
	LeftHousing = "LeftHip",
	RightHousing = "RightHip",
	LeftGrip = "LeftHand",
	RightGrip = "RightHand",
	BackCanister = "BodyBack",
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
	if not handle:FindFirstChild(expected) then
		return false, ("Handle is missing the expected attachment %s."):format(expected)
	end
	return true, nil
end

function Layout.ValidateCharacterSlots(character: Model, slots: {[string]: Accessory}): (boolean, {string})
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
