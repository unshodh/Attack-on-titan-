-- AOT wearable asset validator
-- Place in ServerScriptService as a ModuleScript named AOT_WearableAssetValidator.
-- Call ValidateAccessory(accessory, expectedAttachmentNames) from your equip pipeline.
-- Structural validation only; it does not weld, resize, or equip assets.

local Validator = {}

local function collectAttachments(instance: Instance): {[string]: number}
	local found = {}
	for _, descendant in ipairs(instance:GetDescendants()) do
		if descendant:IsA("Attachment") then
			found[descendant.Name] = (found[descendant.Name] or 0) + 1
		end
	end
	return found
end

function Validator.ValidateAccessory(accessory: Instance, expectedAttachmentNames: {string}?): (boolean, {string})
	local issues = {}
	if not accessory:IsA("Accessory") then
		table.insert(issues, "Asset is not an Accessory instance.")
		return false, issues
	end
	local handle = accessory:FindFirstChild("Handle")
	if not handle or not handle:IsA("BasePart") then
		table.insert(issues, "Accessory requires a BasePart named Handle.")
		return false, issues
	end
	if handle.Anchored then table.insert(issues, "Handle is Anchored; wearable handles should normally be unanchored.") end
	if handle.CanCollide then table.insert(issues, "Handle CanCollide is true; review collision behavior.") end
	local attachments = collectAttachments(handle)
	if expectedAttachmentNames then
		for _, name in ipairs(expectedAttachmentNames) do
			if not attachments[name] then
				table.insert(issues, ("Missing expected Handle attachment: %s"):format(name))
			end
		end
	end
	if not next(attachments) then
		table.insert(issues, "Handle contains no Attachment; verify the correct R15 attachment point.")
	end
	return #issues == 0, issues
end

function Validator.ValidateModelAccessories(model: Model): (boolean, {string})
	local allPassed, report = true, {}
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("Accessory") then
			local passed, issues = Validator.ValidateAccessory(descendant)
			if not passed then
				allPassed = false
				for _, issue in ipairs(issues) do
					table.insert(report, descendant:GetFullName() .. ": " .. issue)
				end
			end
		end
	end
	return allPassed, report
end

return Validator
