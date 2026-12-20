-- AOT Titan service.
-- Script: ServerScriptService/AOT_TitanService
-- Requires: ServerScriptService/AOT_TitanBuilder, AOT_TitanController
--           ReplicatedStorage/AOT_Shared/AOT_TitanConfig
--
-- Keeps Titans alive at every part tagged "AOT_TitanSpawn" and runs all
-- Titan AI from one loop. Other scripts can pause spawning and scale Titan counts via
-- Workspace attributes (see below). Spawn parts can set attributes TitanType
-- ("Pure", "Abnormal", "Random"), MaxAlive, RespawnSeconds and WanderRadius.
-- Titans are placed in Workspace/AOT_World/Runtime/Titans.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("AOT_Shared"):WaitForChild("AOT_TitanConfig"))
local Builder = require(script.Parent:WaitForChild("AOT_TitanBuilder"))
local Controller = require(script.Parent:WaitForChild("AOT_TitanController"))

local function getOrCreateFolder(parent: Instance, name: string): Folder
	local folder = parent:FindFirstChild(name)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = name
		folder.Parent = parent
	end
	return folder
end

local titanFolder = getOrCreateFolder(
	getOrCreateFolder(getOrCreateFolder(workspace, "AOT_World"), "Runtime"),
	"Titans"
)

local controllers = {} -- set of active controllers
local spawnCounts: { [BasePart]: number } = {}

local TYPE_NAMES = {}
for name in pairs(Config.Types) do
	table.insert(TYPE_NAMES, name)
end
table.sort(TYPE_NAMES)

local function attribute(part: Instance, name: string, default: any): any
	local value = part:GetAttribute(name)
	if value == nil then
		return default
	end
	return value
end

local function isActiveSpawn(part: Instance): boolean
	return part:IsA("BasePart") and part:IsDescendantOf(workspace) and CollectionService:HasTag(part, Config.SpawnTag)
end

local function chooseType(spawnPart: BasePart): string
	local typeName = attribute(spawnPart, "TitanType", Config.DefaultTitanType)
	if typeName == "Random" then
		return TYPE_NAMES[math.random(1, #TYPE_NAMES)]
	end
	if not Config.Types[typeName] then
		warn(("[AOT Titan] %s has unknown TitanType %q; using %s."):format(
			spawnPart:GetFullName(),
			tostring(typeName),
			Config.DefaultTitanType
		))
		return Config.DefaultTitanType
	end
	return typeName
end

-- Spawn control shared with missions (attributes on Workspace):
--   AOT_TitansEnabled (bool, default true): false stops all spawning
--   AOT_TitanCountMultiplier (number, default 1): scales every MaxAlive
local function titansEnabled(): boolean
	return workspace:GetAttribute(Config.TitansEnabledAttribute) ~= false
end

local function targetCount(spawnPart: BasePart): number
	local multiplier = workspace:GetAttribute(Config.TitanCountMultiplierAttribute)
	if typeof(multiplier) ~= "number" or multiplier < 0 then
		multiplier = 1
	end
	return math.ceil(attribute(spawnPart, "MaxAlive", Config.DefaultMaxAlive) * multiplier)
end

local nextSpawnAllowed: { [BasePart]: number } = {}

local function spawnTitan(spawnPart: BasePart)
	-- Claim the slot before building: rig creation can yield.
	spawnCounts[spawnPart] = (spawnCounts[spawnPart] or 0) + 1
	local model = Builder.Create(chooseType(spawnPart))
	if not model or not isActiveSpawn(spawnPart) or not titansEnabled() then
		if model then
			model:Destroy()
		end
		spawnCounts[spawnPart] -= 1
		nextSpawnAllowed[spawnPart] = os.clock() + attribute(spawnPart, "RespawnSeconds", Config.DefaultRespawnSeconds)
		return
	end

	-- Stand on top of the spawn part, facing its front, with a little spread
	-- when several Titans share a spawn.
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	local spread = Vector3.new(math.random(-15, 15), 0, math.random(-15, 15))
	local groundPosition = spawnPart.Position + Vector3.new(0, spawnPart.Size.Y / 2, 0) + spread
	local rootHeight = humanoid.HipHeight + root.Size.Y / 2
	model:PivotTo(CFrame.new(groundPosition + Vector3.new(0, rootHeight, 0)) * spawnPart.CFrame.Rotation)
	model.Parent = titanFolder
	pcall(function()
		root:SetNetworkOwner(nil) -- server-run AI must own its physics
	end)

	local controller
	local ok, err = pcall(function()
		controller = Controller.new(model, groundPosition, attribute(spawnPart, "WanderRadius", Config.DefaultWanderRadius), function()
			controllers[controller] = nil
			spawnCounts[spawnPart] = math.max(0, (spawnCounts[spawnPart] or 1) - 1)
			nextSpawnAllowed[spawnPart] = os.clock() + attribute(spawnPart, "RespawnSeconds", Config.DefaultRespawnSeconds)
		end)
	end)
	if not ok then
		-- Give the slot back so the spawn isn't blocked by a Titan with no AI.
		warn(("[AOT Titan] Could not start Titan AI for %s: %s"):format(model.Name, tostring(err)))
		model:Destroy()
		spawnCounts[spawnPart] = math.max(0, (spawnCounts[spawnPart] or 1) - 1)
		nextSpawnAllowed[spawnPart] = os.clock() + attribute(spawnPart, "RespawnSeconds", Config.DefaultRespawnSeconds)
		return
	end
	controllers[controller] = true
end

-- Top up every spawn to its target count. Runs often enough to react to
-- missions changing the multiplier; each spawn still waits RespawnSeconds
-- after a death before replacing it.
task.spawn(function()
	while true do
		if titansEnabled() then
			local now = os.clock()
			for _, spawnPart in ipairs(CollectionService:GetTagged(Config.SpawnTag)) do
				if isActiveSpawn(spawnPart) and now >= (nextSpawnAllowed[spawnPart] or 0) then
					local missing = targetCount(spawnPart) - (spawnCounts[spawnPart] or 0)
					for _ = 1, missing do
						task.spawn(spawnTitan, spawnPart) -- rig creation can yield
					end
				end
			end
		end
		task.wait(1)
	end
end)

-- AI loop ---------------------------------------------------------------------

local accumulated = 0
RunService.Heartbeat:Connect(function(dt)
	accumulated += dt
	if accumulated < Config.TickSeconds then
		return
	end
	local step = accumulated
	accumulated = 0
	local now = os.clock()
	for controller in pairs(controllers) do
		local ok, err = pcall(controller.Update, controller, now, step)
		if not ok then
			warn("[AOT Titan] AI update failed: " .. tostring(err))
		end
	end
end)
