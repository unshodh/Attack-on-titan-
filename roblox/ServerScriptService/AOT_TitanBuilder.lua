-- AOT Titan builder.
-- ModuleScript: ServerScriptService/AOT_TitanBuilder
-- Requires: ReplicatedStorage/AOT_Shared/AOT_TitanConfig
--
-- Builder.Create(typeName) returns a new Titan Model, not yet parented.
-- It prefers an imported template from ServerStorage/AOT_ServerAssets/Titans/<type>.
-- Without one, it generates a placeholder: a standard R15 rig from
-- Players:CreateHumanoidModelFromDescription, scaled up with Model:ScaleTo,
-- with a Nape hit box welded behind the head. Placeholders are cached per
-- type, so the slow rig creation happens once.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage:WaitForChild("AOT_Shared"):WaitForChild("AOT_TitanConfig"))

local Builder = {}

local placeholderCache: { [string]: Model } = {}

local function findImportedTemplate(typeName: string): Model?
	local folder: Instance? = ServerStorage
	for _, name in ipairs(Config.TemplateFolderPath) do
		folder = folder and folder:FindFirstChild(name)
	end
	local template = folder and folder:FindFirstChild(typeName)
	if not template or not template:IsA("Model") then
		return nil
	end
	local humanoid = template:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		warn(("[AOT Titan] Template %s is not an R15 Humanoid model; using placeholder."):format(typeName))
		return nil
	end
	local root = template:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		warn(("[AOT Titan] Template %s has no HumanoidRootPart; using placeholder."):format(typeName))
		return nil
	end
	if not template:FindFirstChild(Config.NapePartName, true) then
		warn(("[AOT Titan] Template %s has no %s part; using placeholder."):format(typeName, Config.NapePartName))
		return nil
	end
	return template
end

local function addNape(model: Model)
	local head = model:FindFirstChild("Head") :: BasePart
	local nape = Instance.new("Part")
	nape.Name = Config.NapePartName
	-- Head-relative box at the back of the neck, slightly oversized so it is
	-- fair to hit at speed.
	nape.Size = Vector3.new(head.Size.X * 0.9, head.Size.Y * 0.55, head.Size.Z * 0.45)
	nape.CFrame = head.CFrame * CFrame.new(0, -head.Size.Y * 0.45, head.Size.Z * 0.5 + nape.Size.Z * 0.3)
	nape.CanCollide = false
	nape.Massless = true
	nape.Material = Enum.Material.SmoothPlastic
	nape.Color = Color3.fromRGB(170, 45, 40)
	nape.Transparency = Config.ShowPlaceholderNape and 0.45 or 1
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = head
	weld.Part1 = nape
	weld.Parent = nape
	nape.Parent = model
end

local function buildPlaceholder(typeName: string, typeConfig): Model?
	local description = Instance.new("HumanoidDescription")
	description.WidthScale = typeConfig.BodyWidth
	description.DepthScale = typeConfig.BodyWidth
	for _, property in ipairs({
		"HeadColor",
		"TorsoColor",
		"LeftArmColor",
		"RightArmColor",
		"LeftLegColor",
		"RightLegColor",
	}) do
		(description :: any)[property] = typeConfig.SkinColor
	end

	local ok, result = pcall(function()
		return Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R15)
	end)
	if not ok or not result then
		warn("[AOT Titan] Could not create placeholder rig: " .. tostring(result))
		return nil
	end
	local model = result :: Model
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid

	local hipHeightBefore = humanoid.HipHeight
	local scale = typeConfig.Height / model:GetExtentsSize().Y
	model:ScaleTo(scale)
	-- ScaleTo normally scales HipHeight too; fix it if this engine version didn't.
	if math.abs(humanoid.HipHeight - hipHeightBefore) < 1e-3 then
		humanoid.HipHeight = hipHeightBefore * scale
	end

	-- The placeholder has no clothing or accessories; strip the default face
	-- decal so it reads as a Titan stand-in rather than a player.
	local head = model:FindFirstChild("Head")
	local face = head and head:FindFirstChild("face")
	if face then
		face:Destroy()
	end

	addNape(model)
	return model
end

-- Settings every Titan gets, imported or placeholder.
local function prepare(model: Model, typeName: string, typeConfig)
	model.Name = "Titan_" .. typeName
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.BreakJointsOnDeath = false -- topple in one piece, then steam away
	humanoid.MaxHealth = 1e6 -- only nape cuts kill Titans
	humanoid.Health = 1e6
	humanoid.WalkSpeed = typeConfig.WalkSpeed
	humanoid.UseJumpPower = true
	humanoid.JumpPower = 50 + typeConfig.Height

	if not humanoid:FindFirstChildOfClass("Animator") then
		Instance.new("Animator").Parent = humanoid
	end

	model:SetAttribute(Config.TitanTypeAttribute, typeName)
	model:SetAttribute(Config.NapeMaxHealthAttribute, typeConfig.NapeHealth)
	model:SetAttribute(Config.NapeHealthAttribute, typeConfig.NapeHealth)
	model:SetAttribute(Config.DeadAttribute, false)
	CollectionService:AddTag(model, Config.TitanTag)
end

function Builder.Create(typeName: string): Model?
	local typeConfig = Config.Types[typeName]
	if not typeConfig then
		warn("[AOT Titan] Unknown Titan type: " .. tostring(typeName))
		return nil
	end

	local source = findImportedTemplate(typeName)
	if not source then
		source = placeholderCache[typeName]
		if not source then
			source = buildPlaceholder(typeName, typeConfig)
			if not source then
				return nil
			end
			placeholderCache[typeName] = source
		end
	end

	local model = source:Clone()
	prepare(model, typeName, typeConfig)
	return model
end

return Builder
