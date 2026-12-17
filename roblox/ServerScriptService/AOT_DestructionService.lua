-- Server-only modular destruction service.
-- Place as a ModuleScript in ServerScriptService named AOT_DestructionService.
-- Each destructible Model should contain BasePart descendants in folders:
--   Intact  (visible/collidable before break)
--   Damaged (prebuilt broken-state geometry, hidden before break)
-- Configure MaxHealth as a Model attribute (default 100).
-- Only call ApplyDamage from trusted server-side combat code.

local CollectionService = game:GetService("CollectionService")

local TAG = "AOT_Destructible"
local DEFAULT_MAX_HEALTH = 100

local DestructionService = {}

local function setFolderState(folder, visible, collidable)
	if not folder then return end
	for _, descendant in ipairs(folder:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Transparency = visible and 0 or 1
			descendant.CanCollide = collidable
			descendant.CanTouch = visible
			descendant.CanQuery = visible
		end
	end
end

local function getFolders(model)
	return model:FindFirstChild("Intact"), model:FindFirstChild("Damaged")
end

local function initialize(model)
	if not model:IsA("Model") then return false end
	local intact, damaged = getFolders(model)
	if not intact or not damaged then
		warn(("AOT destructible %s needs Intact and Damaged folders"):format(model:GetFullName()))
		return false
	end

	local maxHealth = model:GetAttribute("MaxHealth")
	if typeof(maxHealth) ~= "number" or maxHealth <= 0 then
		maxHealth = DEFAULT_MAX_HEALTH
		model:SetAttribute("MaxHealth", maxHealth)
	end
	if typeof(model:GetAttribute("Health")) ~= "number" then
		model:SetAttribute("Health", maxHealth)
	end

	local isBroken = model:GetAttribute("Broken") == true
	setFolderState(intact, not isBroken, not isBroken)
	setFolderState(damaged, isBroken, isBroken)
	return true
end

function DestructionService.Register(model)
	if not model or not model:IsA("Model") then
		return false
	end
	if not CollectionService:HasTag(model, TAG) then
		CollectionService:AddTag(model, TAG)
	end
	return initialize(model)
end

function DestructionService.ApplyDamage(model, amount, attacker)
	if not model or not model:IsA("Model") or not CollectionService:HasTag(model, TAG) then
		return false, "Target is not tagged AOT_Destructible"
	end
	if typeof(amount) ~= "number" or amount <= 0 or amount ~= amount then
		return false, "Damage must be a positive finite number"
	end
	if model:GetAttribute("Broken") == true then
		return true, "Already broken"
	end
	if not initialize(model) then
		return false, "Invalid destructible setup"
	end

	local health = model:GetAttribute("Health")
	local nextHealth = math.max(0, health - amount)
	model:SetAttribute("Health", nextHealth)

	if nextHealth <= 0 then
		model:SetAttribute("Broken", true)
		local intact, damaged = getFolders(model)
		setFolderState(intact, false, false)
		setFolderState(damaged, true, true)
		model:SetAttribute("LastDamagedBy", attacker and attacker.UserId or 0)
		return true, "Broken"
	end
	return true, "Damaged"
end

function DestructionService.Repair(model, restoredHealth)
	if not model or not model:IsA("Model") or not CollectionService:HasTag(model, TAG) then
		return false, "Target is not tagged AOT_Destructible"
	end
	local maxHealth = model:GetAttribute("MaxHealth") or DEFAULT_MAX_HEALTH
	local health = math.clamp(
		typeof(restoredHealth) == "number" and restoredHealth or maxHealth,
		1,
		maxHealth
	)
	model:SetAttribute("Health", health)
	model:SetAttribute("Broken", false)
	local intact, damaged = getFolders(model)
	setFolderState(intact, true, true)
	setFolderState(damaged, false, false)
	return true, "Repaired"
end

for _, model in ipairs(CollectionService:GetTagged(TAG)) do
	initialize(model)
end
CollectionService:GetInstanceAddedSignal(TAG):Connect(initialize)

return DestructionService
