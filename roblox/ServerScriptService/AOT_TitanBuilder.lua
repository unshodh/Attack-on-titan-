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
-- Every placeholder Titan then gets its own look: a random flesh tone, messy
-- hair in a random colour and style, and a huge grinning face with teeth,
-- all built from parts welded to the head (no imported assets).
-- Every titan (imported or placeholder) is then scaled to its own height,
-- picked from the type's HeightClassesMeters, and keeps it in the
-- AOT_TitanHeight attribute for the AI.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage:WaitForChild("AOT_Shared"):WaitForChild("AOT_TitanConfig"))

local Builder = {}

-- A few placeholder rigs per type, each with its own random build; every
-- titan clones one of them at random.
local VARIANTS_PER_TYPE = 4
local placeholderCache: { [string]: { Model } } = {}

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

-- Scale an R15 titan so it stands `height` studs tall.
local function scaleToHeight(model: Model, height: number)
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	-- Stop the Humanoid re-deriving sizes from its scale values after ScaleTo.
	humanoid.AutomaticScalingEnabled = false
	local current = model:GetExtentsSize().Y
	if current <= 0 then
		return
	end
	local factor = height / current
	if math.abs(factor - 1) < 1e-3 then
		return
	end
	local hipHeightBefore = humanoid.HipHeight
	model:ScaleTo(model:GetScale() * factor)
	-- ScaleTo normally scales HipHeight too; fix it if this engine version didn't.
	if math.abs(humanoid.HipHeight - hipHeightBefore) < 1e-3 then
		humanoid.HipHeight = hipHeightBefore * factor
	end
end

-- Pick this titan's height in studs from its type's size classes.
local function pickHeight(typeConfig): number
	local classes = typeConfig.HeightClassesMeters
	if typeof(classes) ~= "table" or #classes == 0 then
		return typeConfig.Height
	end
	local meters = classes[math.random(1, #classes)]
	-- A little spread inside the class so two "10 m" titans differ.
	return meters * Config.StudsPerMeter * (0.95 + math.random() * 0.1)
end

local function buildPlaceholder(typeName: string, typeConfig): Model?
	local description = Instance.new("HumanoidDescription")
	-- Titans are deformed people: every placeholder gets its own build, from
	-- skinny to bloated, often with an oversized head. The model is scaled to
	-- the type's Height afterwards, so this only changes the proportions.
	local rng = Random.new()
	local build = rng:NextNumber(0.85, 1.35)
	description.WidthScale = typeConfig.BodyWidth * build
	description.DepthScale = typeConfig.BodyWidth * rng:NextNumber(0.9, 1.4)
	description.HeightScale = rng:NextNumber(0.9, 1.05)
	description.HeadScale = rng:NextNumber(1, 1.45)
	description.BodyTypeScale = rng:NextNumber(0, 0.6)
	description.ProportionScale = rng:NextNumber(0, 1)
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

	scaleToHeight(model, typeConfig.Height)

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

-- Placeholder look ---------------------------------------------------------------

local SKIN_TONES = {
	Color3.fromRGB(226, 176, 146),
	Color3.fromRGB(214, 162, 132),
	Color3.fromRGB(200, 148, 118),
	Color3.fromRGB(232, 190, 160),
	Color3.fromRGB(186, 134, 106),
}
local HAIR_COLORS = {
	Color3.fromRGB(46, 36, 30), -- dark brown
	Color3.fromRGB(28, 26, 26), -- black
	Color3.fromRGB(84, 64, 48), -- brown
	Color3.fromRGB(70, 70, 72), -- grey
	Color3.fromRGB(150, 96, 52), -- ginger
}
local MOUTH_COLOR = Color3.fromRGB(70, 22, 24)
local TEETH_COLOR = Color3.fromRGB(240, 236, 222)
local EYE_COLOR = Color3.fromRGB(245, 242, 236)
local PUPIL_COLOR = Color3.fromRGB(24, 20, 20)

local BODY_COLOR_PROPERTIES = { "HeadColor3", "TorsoColor3", "LeftArmColor3", "RightArmColor3", "LeftLegColor3", "RightLegColor3" }

-- A decoration part welded to the head at `offset` (head space). Ignored by
-- physics, hooks and blades.
local function headPart(head: BasePart, name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?, className: string?): BasePart
	local p = Instance.new(className or "Part") :: BasePart
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Massless = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CFrame = head.CFrame * offset
	local weld = Instance.new("Weld")
	weld.Part0 = head
	weld.Part1 = p
	weld.C0 = offset
	weld.Parent = p
	p.Parent = head
	return p
end

local function addFace(head: BasePart, rng: Random)
	local s = head.Size
	local front = -s.Z / 2 -- -Z is the face side
	local skin = head.Color

	-- Huge grin: a dark mouth, two rows of teeth and upturned corners.
	local mouthWidth = s.X * rng:NextNumber(0.62, 0.78)
	local mouthHeight = s.Y * rng:NextNumber(0.16, 0.24)
	local mouthY = -s.Y * 0.2
	headPart(head, "Mouth", Vector3.new(mouthWidth, mouthHeight, s.Z * 0.04), CFrame.new(0, mouthY, front), MOUTH_COLOR)
	local teeth = 8
	local toothWidth = mouthWidth / teeth
	for row = -1, 1, 2 do
		for i = 1, teeth do
			local x = -mouthWidth / 2 + toothWidth * (i - 0.5)
			local y = mouthY + row * (mouthHeight / 2 - mouthHeight * 0.17)
			headPart(head, "Tooth", Vector3.new(toothWidth * 0.82, mouthHeight * 0.32, s.Z * 0.05), CFrame.new(x, y, front - s.Z * 0.005), TEETH_COLOR)
		end
	end
	for side = -1, 1, 2 do
		headPart(head, "GrinCorner", Vector3.new(s.X * 0.12, mouthHeight * 0.35, s.Z * 0.045),
			CFrame.new(side * (mouthWidth / 2 + s.X * 0.04), mouthY + mouthHeight * 0.3, front) * CFrame.Angles(0, 0, side * math.rad(35)),
			MOUTH_COLOR)
	end

	-- Small, staring eyes set wide, with heavy brows.
	local eyeY = s.Y * 0.14
	local eyeSize = s.X * rng:NextNumber(0.1, 0.15)
	for side = -1, 1, 2 do
		local x = side * s.X * 0.21
		headPart(head, "Eye", Vector3.new(eyeSize, eyeSize * 0.8, s.Z * 0.04), CFrame.new(x, eyeY, front), EYE_COLOR)
		headPart(head, "Pupil", Vector3.new(eyeSize * 0.38, eyeSize * 0.38, s.Z * 0.05), CFrame.new(x, eyeY, front - s.Z * 0.005), PUPIL_COLOR)
		headPart(head, "Brow", Vector3.new(eyeSize * 1.5, s.Y * 0.04, s.Z * 0.05),
			CFrame.new(x, eyeY + eyeSize * 0.8, front) * CFrame.Angles(0, 0, side * math.rad(rng:NextNumber(-12, 18))),
			PUPIL_COLOR)
	end

	-- Nose: a small block in the skin colour.
	headPart(head, "Nose", Vector3.new(s.X * 0.13, s.Y * 0.16, s.Z * 0.12), CFrame.new(0, s.Y * 0.0, front - s.Z * 0.04), skin)
end

local function addHair(head: BasePart, rng: Random)
	local s = head.Size
	if rng:NextNumber() < 0.15 then
		return -- some Titans are bald
	end
	local color = HAIR_COLORS[rng:NextInteger(1, #HAIR_COLORS)]
	-- Cap over the top and back of the head.
	headPart(head, "HairCap", Vector3.new(s.X * 1.06, s.Y * 0.3, s.Z * 1.06), CFrame.new(0, s.Y * 0.4, s.Z * 0.03), color, Enum.Material.Sand)
	headPart(head, "HairBack", Vector3.new(s.X * 1.04, s.Y * 0.55, s.Z * 0.2), CFrame.new(0, s.Y * 0.12, s.Z * 0.48), color, Enum.Material.Sand)
	-- Messy tufts sticking out at random angles.
	for _ = 1, rng:NextInteger(6, 10) do
		local angle = rng:NextNumber(0, math.pi * 2)
		local position = Vector3.new(math.cos(angle) * s.X * 0.42, s.Y * rng:NextNumber(0.38, 0.6), math.sin(angle) * s.Z * 0.42)
		if position.Z < -s.Z * 0.3 then
			position = Vector3.new(position.X, s.Y * 0.55, -s.Z * 0.3) -- keep the face clear
		end
		local tuft = rng:NextNumber(0.18, 0.3)
		headPart(head, "HairTuft", Vector3.new(s.X * tuft, s.Y * tuft, s.Z * tuft * 1.4),
			CFrame.new(position) * CFrame.Angles(rng:NextNumber(-0.7, 0.7), angle, rng:NextNumber(-0.7, 0.7)),
			color, Enum.Material.Sand)
	end
end

-- Gives a placeholder Titan its own skin tone, face and hair.
local function decoratePlaceholder(model: Model)
	local rng = Random.new()
	local skin = SKIN_TONES[rng:NextInteger(1, #SKIN_TONES)]
	local bodyColors = model:FindFirstChildOfClass("BodyColors")
	if bodyColors then
		for _, property in ipairs(BODY_COLOR_PROPERTIES) do
			(bodyColors :: any)[property] = skin
		end
	end
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") and descendant.Name ~= "HumanoidRootPart" and descendant.Name ~= Config.NapePartName then
			descendant.Color = skin
		end
	end
	local head = model:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		addFace(head, rng)
		addHair(head, rng)
	end
end

-- Settings every Titan gets, imported or placeholder.
local function prepare(model: Model, typeName: string, typeConfig, height: number)
	model.Name = "Titan_" .. typeName
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.BreakJointsOnDeath = false -- topple in one piece, then steam away
	humanoid.MaxHealth = 1e6 -- only nape cuts kill Titans
	humanoid.Health = 1e6
	humanoid.WalkSpeed = typeConfig.WalkSpeed
	humanoid.UseJumpPower = true
	humanoid.JumpPower = 50 + height

	if not humanoid:FindFirstChildOfClass("Animator") then
		Instance.new("Animator").Parent = humanoid
	end

	model:SetAttribute(Config.TitanTypeAttribute, typeName)
	model:SetAttribute(Config.HeightAttribute, height)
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
	local isPlaceholder = source == nil
	if not source then
		local variants = placeholderCache[typeName] or {}
		placeholderCache[typeName] = variants
		if #variants < VARIANTS_PER_TYPE then
			local built = buildPlaceholder(typeName, typeConfig)
			if built then
				table.insert(variants, built)
			end
		end
		if #variants == 0 then
			return nil
		end
		source = variants[math.random(1, #variants)]
	end

	local model = source:Clone()
	local height = pickHeight(typeConfig)
	scaleToHeight(model, height)
	if isPlaceholder then
		decoratePlaceholder(model)
	end
	prepare(model, typeName, typeConfig, height)
	return model
end

return Builder
