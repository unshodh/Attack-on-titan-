-- AOT Titan service.
-- Script: ServerScriptService/AOT_TitanService
-- Requires: ServerScriptService/AOT_TitanBuilder, AOT_TitanController
--           ReplicatedStorage/AOT_Shared/AOT_TitanConfig
--
-- Keeps Titans alive at every part tagged "AOT_TitanSpawn" and runs all
-- Titan AI from one loop. Spawn parts can set attributes TitanType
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

local spawnTitan -- forward declaration

local function scheduleRespawn(spawnPart: BasePart)
	task.delay(attribute(spawnPart, "RespawnSeconds", Config.DefaultRespawnSeconds), function()
		if isActiveSpawn(spawnPart) then
			spawnTitan(spawnPart)
		end
	end)
end

function spawnTitan(spawnPart: BasePart)
	local maxAlive = attribute(spawnPart, "MaxAlive", Config.DefaultMaxAlive)
	if (spawnCounts[spawnPart] or 0) >= maxAlive then
		return
	end

	-- Claim the slot before building: rig creation can yield, and another
	-- thread may be spawning at the same part.
	spawnCounts[spawnPart] = (spawnCounts[spawnPart] or 0) + 1
	local model = Builder.Create(chooseType(spawnPart))
	if not model then
		spawnCounts[spawnPart] -= 1
		scheduleRespawn(spawnPart) -- rig creation failed; try again later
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
	controller = Controller.new(model, groundPosition, attribute(spawnPart, "WanderRadius", Config.DefaultWanderRadius), function()
		controllers[controller] = nil
		spawnCounts[spawnPart] = math.max(0, (spawnCounts[spawnPart] or 1) - 1)
		if isActiveSpawn(spawnPart) then
			scheduleRespawn(spawnPart)
		end
	end)
	controllers[controller] = true
end

local function onSpawnAdded(spawnPart: Instance)
	if not isActiveSpawn(spawnPart) then
		return
	end
	-- Rig creation can yield; spawn each Titan on its own thread.
	for _ = 1, attribute(spawnPart, "MaxAlive", Config.DefaultMaxAlive) do
		task.spawn(spawnTitan, spawnPart)
	end
end

CollectionService:GetInstanceAddedSignal(Config.SpawnTag):Connect(onSpawnAdded)
for _, spawnPart in ipairs(CollectionService:GetTagged(Config.SpawnTag)) do
	onSpawnAdded(spawnPart)
end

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
