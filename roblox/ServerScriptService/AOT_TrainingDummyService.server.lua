-- AOT training dummies.
-- Script: ServerScriptService/AOT_TrainingDummyService
-- Requires: ReplicatedStorage/AOT_Shared/AOT_CombatConfig
--
-- Builds a wooden training Titan on every part tagged "AOT_DummySpawn" (Tag
-- Editor). The dummy faces the spawn part's front face. It follows the Titan
-- convention used by AOT_CombatServer: Model tagged AOT_Titan, a "Nape" part,
-- and limbs named after the R15 part family. Cut the nape to topple it; it
-- rebuilds after DummyRespawnSeconds.
-- These are placeholder practice targets, not Titan art.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("AOT_Shared"):WaitForChild("AOT_CombatConfig"))

local WOOD = Color3.fromRGB(150, 110, 72)
local DARK_WOOD = Color3.fromRGB(105, 75, 48)
local NAPE_MARK = Color3.fromRGB(170, 40, 35)

local spawned: { [BasePart]: Model } = {}

local function addPart(model: Model, name: string, size: Vector3, cframe: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Anchored = true
	part.Material = Enum.Material.WoodPlanks
	part.Color = color
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = model
	return part
end

local function buildDummy(spawnPart: BasePart): Model
	local h = Config.DummyHeight
	-- Ground point at the top of the spawn part, facing its front.
	local base = spawnPart.CFrame * CFrame.new(0, spawnPart.Size.Y / 2, 0)

	local model = Instance.new("Model")
	model.Name = "AOT_TrainingDummy"

	local legHeight = h * 0.42
	local legSize = Vector3.new(h * 0.08, legHeight, h * 0.08)
	local hipWidth = h * 0.11
	addPart(model, "LeftUpperLeg", legSize, base * CFrame.new(-hipWidth, legHeight / 2, 0), DARK_WOOD)
	addPart(model, "RightUpperLeg", legSize, base * CFrame.new(hipWidth, legHeight / 2, 0), DARK_WOOD)

	local torsoHeight = h * 0.34
	local torsoSize = Vector3.new(h * 0.34, torsoHeight, h * 0.1)
	local torsoCenter = legHeight + torsoHeight / 2
	local torso = addPart(model, "UpperTorso", torsoSize, base * CFrame.new(0, torsoCenter, 0), WOOD)

	local armSize = Vector3.new(h * 0.3, h * 0.06, h * 0.06)
	local shoulderY = legHeight + torsoHeight * 0.85
	local armOffset = torsoSize.X / 2 + armSize.X / 2
	addPart(model, "LeftUpperArm", armSize, base * CFrame.new(-armOffset, shoulderY, 0), DARK_WOOD)
	addPart(model, "RightUpperArm", armSize, base * CFrame.new(armOffset, shoulderY, 0), DARK_WOOD)

	local headSize = h * 0.16
	local neckY = legHeight + torsoHeight
	addPart(model, "Head", Vector3.new(headSize, headSize, headSize), base * CFrame.new(0, neckY + headSize / 2, 0), WOOD)

	-- Nape: red plank across the back of the neck, sticking out behind the
	-- body (+Z is the back when the dummy faces the spawn's LookVector).
	local napeSize = Vector3.new(h * 0.14, h * 0.09, h * 0.04)
	local napeZ = math.max(torsoSize.Z, headSize) / 2 + napeSize.Z / 2
	addPart(model, Config.NapePartName, napeSize, base * CFrame.new(0, neckY, napeZ), NAPE_MARK)

	model.PrimaryPart = torso
	model:SetAttribute(Config.TrainingDummyAttribute, true)
	model:SetAttribute(Config.NapeMaxHealthAttribute, Config.DummyNapeHealth)
	model:SetAttribute(Config.NapeHealthAttribute, Config.DummyNapeHealth)
	CollectionService:AddTag(model, Config.TitanTag)
	model.Parent = workspace
	return model
end

local function topple(model: Model)
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.CanCollide = true
			-- Small random shove so the pieces scatter instead of dropping straight.
			part.AssemblyLinearVelocity = Vector3.new(math.random(-12, 12), math.random(4, 12), math.random(-12, 12))
		end
	end
end

local function manageSpawn(spawnPart: Instance)
	if not spawnPart:IsA("BasePart") or spawned[spawnPart] then
		return
	end

	local function spawnOne()
		if not spawnPart:IsDescendantOf(workspace) or not CollectionService:HasTag(spawnPart, Config.DummySpawnTag) then
			spawned[spawnPart] = nil
			return
		end
		local model = buildDummy(spawnPart)
		spawned[spawnPart] = model

		local connection
		connection = model:GetAttributeChangedSignal(Config.DeadAttribute):Connect(function()
			if model:GetAttribute(Config.DeadAttribute) ~= true then
				return
			end
			connection:Disconnect()
			topple(model)
			task.delay(Config.DummyRespawnSeconds, function()
				model:Destroy()
				if spawned[spawnPart] == model then
					spawnOne()
				end
			end)
		end)
	end

	spawnOne()
end

local function removeSpawn(spawnPart: Instance)
	local model = spawnPart:IsA("BasePart") and spawned[spawnPart]
	if model then
		spawned[spawnPart] = nil
		model:Destroy()
	end
end

CollectionService:GetInstanceAddedSignal(Config.DummySpawnTag):Connect(manageSpawn)
CollectionService:GetInstanceRemovedSignal(Config.DummySpawnTag):Connect(removeSpawn)
for _, spawnPart in ipairs(CollectionService:GetTagged(Config.DummySpawnTag)) do
	manageSpawn(spawnPart)
end
