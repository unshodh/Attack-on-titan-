-- TitanSpawner (ModuleScript)
-- Builds blocky R6-style giant Titans (Standard / Grinning / Abnormal looks from TitanArt), runs their walk animation, street AI,
-- telegraphed grab/stomp attacks and the steam dissolve on death.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))

local TitanSpawner = {}

local activeTitans: { [Model]: any } = {}
local titanFolder: Folder

-- Callbacks set by GameManager
TitanSpawner.OnTitanDied = nil :: ((Model, Player?) -> ())?
TitanSpawner.OnTitanDamagedPlayer = nil :: ((Player, number) -> ())?

local function getFolder(): Folder
	if titanFolder and titanFolder.Parent then
		return titanFolder
	end
	local f = workspace:FindFirstChild("Titans")
	if not f then
		f = Instance.new("Folder")
		f.Name = "Titans"
		f.Parent = workspace
	end
	titanFolder = f :: Folder
	return titanFolder
end

local function makePart(name: string, size: Vector3, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

----------------------------------------------------------------
-- Blocky R6-style titans (Titan Standard / Grinning / Abnormal)
-- Body layout, faces, muscle lines and hair come from the TitanArt module,
-- which is generated together with the .glb models
-- (tools/titan_models/build_titans.py in the repo), so both always match.
--
-- Optional mesh upgrade: import Titan_Standard.glb / Titan_Grinning.glb /
-- Titan_Abnormal.glb with the 3D Importer and put the imported models in a
-- folder named "TitanMeshes" in ServerStorage or ReplicatedStorage. Titans of
-- that style then use the rounded, textured MeshParts instead of plain parts.
----------------------------------------------------------------
local ServerStorage = game:GetService("ServerStorage")
local TitanArt = require(ReplicatedStorage:WaitForChild("TitanArt"))

local ART_PX_PER_UNIT = 120 -- SurfaceGui canvas resolution
local LIMBS = { "Torso", "Head", "LeftArm", "RightArm", "LeftLeg", "RightLeg" }

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function faceSize(partName: string, face: string): (number, number)
	local s = TitanArt.Parts[partName].Size
	if face == "Front" or face == "Back" then
		return s[1], s[2]
	elseif face == "Right" or face == "Left" then
		return s[3], s[2]
	end
	return s[1], s[3]
end

local function newShapeFrame(parent: Instance, color: { number }, alpha: number, z: number): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BackgroundColor3 = rgb(color)
	f.BackgroundTransparency = 1 - alpha
	f.BorderSizePixel = 0
	f.ZIndex = z
	f.Parent = parent
	return f
end

-- Draw one TitanArt shape into a SurfaceGui canvas.
local function drawShape(gui: SurfaceGui, shape: any, z: number)
	local k = ART_PX_PER_UNIT
	if shape.k == "s" then
		local p, w = shape.p, shape.w
		for i = 1, #w do
			local x1, y1 = p[2 * i - 1] * k, p[2 * i] * k
			local x2, y2 = p[2 * i + 1] * k, p[2 * i + 2] * k
			local len = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
			local thick = math.max(1, w[i] * k)
			local f = newShapeFrame(gui, shape.c, shape.a, z)
			f.Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2)
			f.Size = UDim2.fromOffset(len + thick * 0.6, thick)
			f.Rotation = math.deg(math.atan2(y2 - y1, x2 - x1))
		end
	else
		local f = newShapeFrame(gui, shape.c, shape.a, z)
		f.Position = UDim2.fromOffset(shape.x * k, shape.y * k)
		f.Size = UDim2.fromOffset(shape.w * k, shape.h * k)
		f.Rotation = shape.r
		local radius = if shape.k == "e" then 0.5 else (shape.rd or 0)
		if radius > 0 then
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(radius, 0)
			corner.Parent = f
		end
	end
end

local function shapeBounds(s: any): (number, number, number, number)
	if s.k == "s" then
		local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
		for i = 1, #s.p, 2 do
			x0, x1 = math.min(x0, s.p[i]), math.max(x1, s.p[i])
			y0, y1 = math.min(y0, s.p[i + 1]), math.max(y1, s.p[i + 1])
		end
		return x0, y0, x1, y1
	end
	return s.x - s.w / 2, s.y - s.h / 2, s.x + s.w / 2, s.y + s.h / 2
end

local function makeCanvas(parent: Instance, partName: string, face: string, glow: boolean): SurfaceGui
	local fw, fh = faceSize(partName, face)
	local gui = Instance.new("SurfaceGui")
	gui.Name = if glow then "TitanArtGlow_" .. face else "TitanArt_" .. face
	gui.Face = Enum.NormalId[face]
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(fw * ART_PX_PER_UNIT, fh * ART_PX_PER_UNIT)
	gui.LightInfluence = if glow then 0 else 1
	gui.Brightness = if glow then 2.5 else 1
	gui.ZOffset = if glow then 1 else 0
	gui.MaxDistance = 900
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	gui.Parent = parent
	return gui
end

-- SurfaceGuis are drawn once per style/part and cloned for every later titan.
local artCache: { [string]: { SurfaceGui } } = {}

-- Paint the face/muscle art of one body part.
local function paintPart(part: BasePart, partName: string, style: any)
	local faces = style.Faces[partName]
	if not faces then
		return
	end
	local key = style.DisplayName .. "/" .. partName
	local cached = artCache[key]
	if cached then
		for _, gui in ipairs(cached) do
			gui:Clone().Parent = part
		end
		return
	end
	local holder = Instance.new("Folder")
	for face, shapes in pairs(faces) do
		local gui = makeCanvas(holder, partName, face, false)
		local glowBoxes = {}
		for i, s in ipairs(shapes) do
			drawShape(gui, s, i)
			if s.g then
				table.insert(glowBoxes, { shapeBounds(s) })
			end
		end
		-- Glowing eyes (Abnormal): redraw everything inside the glow area unlit.
		if #glowBoxes > 0 then
			local glowGui = makeCanvas(holder, partName, face, true)
			for i, s in ipairs(shapes) do
				local x0, y0, x1, y1 = shapeBounds(s)
				for _, b in ipairs(glowBoxes) do
					if x0 >= b[1] - 0.005 and y0 >= b[2] - 0.005 and x1 <= b[3] + 0.005 and y1 <= b[4] + 0.005 then
						drawShape(glowGui, s, i)
						break
					end
				end
			end
		end
	end
	local list = {}
	for _, gui in ipairs(holder:GetChildren()) do
		table.insert(list, gui)
		gui:Clone().Parent = part
	end
	artCache[key] = list
end

local function bez(a: Vector3, b: Vector3, c: Vector3, t: number): Vector3
	return a * (1 - t) ^ 2 + b * (2 * (1 - t) * t) + c * (t * t)
end

local function v3(t: { number }, u: number): Vector3
	return Vector3.new(t[1], t[2], t[3]) * u
end

-- Hair: a cap plus clumps of two pieces each (block + tapered wedge), welded to the head.
local function buildHair(model: Model, head: BasePart, style: any, u: number)
	if not style.HairClumps then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "Hair"
	folder.Parent = model
	local color = rgb(style.Hair)
	local function hairPart(className: string, size: Vector3, cf: CFrame): BasePart
		local p = Instance.new(className) :: BasePart
		p.Name = "HairStrand"
		p.Size = size
		p.CFrame = head.CFrame * cf
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = false
		p.Massless = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = head
		weld.Part1 = p
		weld.Parent = p
		p.Parent = folder
		return p
	end
	local cap = style.HairCap
	local capPart = hairPart("Part", v3(cap.Size, u), CFrame.new(v3(cap.Center, u)))
	capPart.Name = "HairCap"
	local thick = 0.07 * u
	for _, c in ipairs(style.HairClumps) do
		local root, ctrl, tip, w = v3(c[1], u), v3(c[2], u), v3(c[3], u), c[4] * u
		local mid = bez(root, ctrl, tip, 0.5)
		for seg = 1, 2 do
			local a = if seg == 1 then root else mid
			local b = if seg == 1 then mid else tip
			local len = (b - a).Magnitude
			if len > 0.05 then
				local dir = (b - a).Unit
				local out = ((a + b) / 2 - Vector3.new(0, -0.1 * u, 0)).Unit
				local side = dir:Cross(out)
				if side.Magnitude < 1e-3 then
					side = Vector3.xAxis
				end
				local cf = CFrame.lookAt((a + b) / 2, b, side.Unit)
				local width = if seg == 1 then w else w * 0.75
				if seg == 1 then
					hairPart("Part", Vector3.new(thick, width, len * 1.05), cf)
				else
					hairPart("WedgePart", Vector3.new(thick, width, len), cf)
				end
			end
		end
	end
end

-- Find an imported .glb model for this style (optional mesh upgrade).
local function findMeshModel(styleName: string): Model?
	for _, container in ipairs({ ServerStorage, ReplicatedStorage }) do
		local folder = container:FindFirstChild("TitanMeshes")
		local m = folder and folder:FindFirstChild("Titan_" .. styleName)
		if m and m:IsA("Model") then
			return m
		end
	end
	return nil
end

-- Replace the plain parts with imported MeshParts. Returns true on success.
local function applyMeshes(model: Model, parts: { [string]: BasePart }, styleName: string, u: number): boolean
	local src = findMeshModel(styleName)
	if not src then
		return false
	end
	local ok, err = pcall(function()
		local meshes: { [string]: MeshPart } = {}
		for _, name in ipairs(LIMBS) do
			local m = src:FindFirstChild(name, true)
			assert(m and m:IsA("MeshPart"), "missing MeshPart " .. name)
			meshes[name] = m
		end
		-- glTF faces +Z; Roblox faces -Z. Work out whether the importer turned it.
		local leftX = meshes.LeftArm.Position.X - meshes.RightArm.Position.X
		local flipped = leftX > 0
		local fix = if flipped then CFrame.Angles(0, math.pi, 0) else CFrame.identity
		local srcHead = meshes.Head
		local k = parts.Head.Size.Y / srcHead.Size.Y
		for _, name in ipairs(LIMBS) do
			local old = parts[name]
			local mp = meshes[name]:Clone()
			mp.Name = name
			mp.Size = old.Size
			mp.Anchored = true
			mp.CanCollide = false
			mp.CFrame = old.CFrame
			mp:SetAttribute("MeshFix", flipped)
			for _, child in ipairs(old:GetChildren()) do
				if not child:IsA("SurfaceGui") then
					child.Parent = mp
				end
			end
			mp.Parent = model
			old:Destroy()
			parts[name] = mp
		end
		local hair = src:FindFirstChild("Hair", true)
		if hair and hair:IsA("MeshPart") then
			local h = hair:Clone()
			local rel = (hair.Position - srcHead.Position) * k
			if flipped then
				rel = Vector3.new(-rel.X, rel.Y, -rel.Z)
			end
			h.Size = hair.Size * k
			h.Anchored = false
			h.Massless = true
			h.CanCollide = false
			h.CanQuery = false
			h.CFrame = parts.Head.CFrame * CFrame.new(rel) * fix
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = parts.Head
			weld.Part1 = h
			weld.Parent = h
			h.Parent = model
		end
		model:SetAttribute("MeshFix", flipped)
	end)
	if not ok then
		warn("[TitanSpawner] TitanMeshes/Titan_" .. styleName .. " not usable, using block titan: " .. tostring(err))
	end
	return ok
end

-- Build a Titan model. Parts are anchored and moved with PivotTo-style CFrames
-- (kinematic giant), so they never get shoved around by physics.
function TitanSpawner.BuildTitan(typeName: string): (Model, any)
	local cfg = GameConfig.TitanTypes[typeName] or GameConfig.TitanTypes["7m"]
	local styleName = cfg.Style or "Standard"
	local style = TitanArt.Styles[styleName] or TitanArt.Styles.Standard
	local H = cfg.HeightStuds
	local u = H / style.HeightUnits -- studs per body unit

	local model = Instance.new("Model")
	model.Name = cfg.DisplayName
	model:SetAttribute("TitanType", typeName)
	model:SetAttribute("TitanStyle", styleName)
	model:SetAttribute("Health", cfg.Health)
	model:SetAttribute("MaxHealth", cfg.Health)
	model:SetAttribute("Dead", false)

	local skin = rgb(style.Skin)

	-- Root (invisible, at the feet center)
	local root = makePart("HumanoidRootPart", Vector3.new(2 * u, 0.5 * u, 1 * u), skin)
	root.Transparency = 1
	root.CanQuery = true
	root.Parent = model
	model.PrimaryPart = root

	local parts: { [string]: BasePart } = {}
	local function add(name: string, size: Vector3, color: Color3, material: Enum.Material?): Part
		local p = makePart(name, size, color, material)
		p.Parent = model
		parts[name] = p
		return p
	end

	for _, name in ipairs(LIMBS) do
		local p = add(name, v3(TitanArt.Parts[name].Size, u), skin)
		paintPart(p, name, style)
	end

	-- Nape weak point: glowing red-orange pad on the back of the neck
	local nape = add("NapeHitbox", Vector3.new(0.9 * u, 0.55 * u, 0.25 * u), Color3.fromRGB(255, 90, 30), Enum.Material.Neon)
	nape.Transparency = 0.15
	nape:SetAttribute("HitZone", "Nape")
	local napeLight = Instance.new("PointLight")
	napeLight.Color = Color3.fromRGB(255, 110, 40)
	napeLight.Range = 2 * u
	napeLight.Brightness = 1.5
	napeLight.Parent = nape

	if cfg.Abnormal then
		local eyeLight = Instance.new("PointLight")
		eyeLight.Name = "EyeGlow"
		eyeLight.Color = Color3.fromRGB(255, 120, 30)
		eyeLight.Range = 1.6 * u
		eyeLight.Brightness = 2
		eyeLight.Parent = parts.Head
	end

	-- Ankle / leg tendon hitboxes
	for _, side in ipairs({ "Left", "Right" }) do
		local leg = add(side .. "LegHitbox", Vector3.new(1.05 * u, 1.0 * u, 1.05 * u), Color3.fromRGB(255, 200, 80))
		leg.Transparency = 1
		leg:SetAttribute("HitZone", "Leg")
	end

	-- Local offsets (relative to root, feet at Y = 0). Forward is -Z.
	local function centre(name: string): CFrame
		return CFrame.new(v3(TitanArt.Parts[name].Center, u))
	end
	local offsets = {
		Torso = centre("Torso"),
		Head = centre("Head"),
		NapeHitbox = CFrame.new(0, 4.0 * u, 0.6 * u),
	}

	-- Hair is welded to the head, so it is built with the head at its rest pose.
	parts.Head.CFrame = offsets.Head
	if not applyMeshes(model, parts, styleName, u) then
		buildHair(model, parts.Head, style, u)
	end

	-- Health bar
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "HealthBar"
	billboard.Size = UDim2.new(4, 0, 0.5, 0)
	billboard.StudsOffset = Vector3.new(0, 1.3 * u, 0)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = 400
	billboard.Adornee = parts.Head
	billboard.Parent = parts.Head
	local bg = Instance.new("Frame")
	bg.Name = "BG"
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	bg.BackgroundTransparency = 0.3
	bg.BorderSizePixel = 0
	bg.Parent = billboard
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(220, 60, 50)
	fill.BorderSizePixel = 0
	fill.Parent = bg
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = cfg.DisplayName
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Parent = bg

	-- Steam effect used on death / hits
	local steam = Instance.new("ParticleEmitter")
	steam.Name = "Steam"
	steam.Texture = "rbxasset://textures/particles/smoke_main.dds"
	steam.Color = ColorSequence.new(Color3.fromRGB(235, 235, 235))
	steam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	steam.Size = NumberSequence.new(2 * u, 5 * u)
	steam.Lifetime = NumberRange.new(2, 3.5)
	steam.Rate = 0
	steam.Speed = NumberRange.new(4, 9)
	steam.SpreadAngle = Vector2.new(180, 180)
	steam.Parent = parts.Torso

	local data = {
		TypeName = typeName,
		Config = cfg,
		Unit = u,
		Height = H,
		Parts = parts,
		Root = root,
		Offsets = offsets,
		Health = cfg.Health,
		Dead = false,
		StaggeredUntil = 0,
		AttackCooldownUntil = 0,
		Phase = math.random() * 6.28,
		Position = Vector3.zero,
		Yaw = 0,
		WanderTarget = nil :: Vector3?,
		WanderUntil = 0,
		State = "Wander",
		LimbSwing = 0,
		AttackPose = nil :: string?,
		AttackPoseUntil = 0,
	}

	return model, data
end


local function groundY(x: number, z: number, ignore: { Instance }): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local result = workspace:Raycast(Vector3.new(x, 300, z), Vector3.new(0, -600, 0), params)
	if result then
		return result.Position.Y
	end
	return 0
end

local FLIP = CFrame.Angles(0, math.pi, 0)

local function setCF(p: BasePart, cf: CFrame)
	if p:GetAttribute("MeshFix") then
		cf *= FLIP
	end
	p.CFrame = cf
end

-- Pose all parts relative to the root for the current animation state (R6 rig).
local function poseTitan(model: Model, data: any, t: number, moving: boolean)
	local u = data.Unit
	local parts = data.Parts
	local base = CFrame.new(data.Position) * CFrame.Angles(0, data.Yaw, 0)
	data.Root.CFrame = base

	local speed = if data.Config.Abnormal then 1.8 else 1.0
	local swing = if moving then math.sin(t * 3.2 * speed + data.Phase) else math.sin(t * 0.8 + data.Phase) * 0.15
	local bob = if moving then math.abs(math.cos(t * 3.2 * speed + data.Phase)) * 0.12 * u else 0
	local staggerLean = if os.clock() < data.StaggeredUntil then 0.35 else 0
	local bodyCF = base * CFrame.new(0, bob, 0) * CFrame.Angles(staggerLean, 0, 0)

	for name, offset in pairs(data.Offsets) do
		local p = parts[name]
		if p then
			setCF(p, bodyCF * offset)
		end
	end

	local attacking = data.AttackPose ~= nil and os.clock() < data.AttackPoseUntil

	for _, s in ipairs({ { "Left", -1 }, { "Right", 1 } }) do
		local side, sgn = s[1] :: string, s[2] :: number
		local legSwing = swing * (if sgn < 0 then 1 else -1) * 0.6
		local armSwing = -legSwing * 0.8

		-- Hip at the top of the leg
		local hip = bodyCF * CFrame.new(sgn * 0.5 * u, 2.0 * u, 0)
		local legCF = hip * CFrame.Angles(legSwing, 0, 0)
		setCF(parts[side .. "Leg"], legCF * CFrame.new(0, -1.0 * u, 0))
		parts[side .. "LegHitbox"].CFrame = legCF * CFrame.new(0, -1.45 * u, 0)

		-- Shoulder half a unit below the top of the arm
		local shoulder = bodyCF * CFrame.new(sgn * 1.475 * u, 3.5 * u, 0)
		local armAngle = armSwing
		if attacking then
			if data.AttackPose == "Grab" then
				armAngle = 1.45 -- both arms reach forward
			elseif data.AttackPose == "Stomp" and sgn > 0 then
				armAngle = -0.35
			end
		end
		local armCF = shoulder * CFrame.Angles(armAngle, 0, sgn * 0.06)
		setCF(parts[side .. "Arm"], armCF * CFrame.new(0, -0.475 * u, 0))
	end
end

local function nearestPlayerRoot(position: Vector3): (BasePart?, Player?, number)
	local bestRoot, bestPlayer, bestDist = nil, nil, math.huge
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if hum and root and hum.Health > 0 and root:IsA("BasePart") then
			local d = (root.Position - position).Magnitude
			if d < bestDist then
				bestRoot, bestPlayer, bestDist = root, player, d
			end
		end
	end
	return bestRoot, bestPlayer, bestDist
end

local function randomStreetPoint(): Vector3
	local r = 250
	return Vector3.new(math.random(-r, r), 0, math.random(-r, r))
end

local function telegraph(data: any, kind: string)
	local head = data.Parts.Head
	if not head then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Telegraph"
	gui.Size = UDim2.new(3, 0, 3, 0)
	gui.StudsOffset = Vector3.new(0, 3 * data.Unit, 0)
	gui.AlwaysOnTop = true
	local txt = Instance.new("TextLabel")
	txt.Size = UDim2.fromScale(1, 1)
	txt.BackgroundTransparency = 1
	txt.Text = if kind == "Grab" then "!" else "!!"
	txt.TextColor3 = Color3.fromRGB(255, 60, 40)
	txt.TextStrokeTransparency = 0
	txt.TextScaled = true
	txt.Font = Enum.Font.GothamBlack
	txt.Parent = gui
	gui.Parent = head
	Debris:AddItem(gui, 1.1)
end

local function damagePlayersInRadius(center: Vector3, radius: number, damage: number)
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if hum and root and root:IsA("BasePart") and hum.Health > 0 then
			if (root.Position - center).Magnitude <= radius then
				hum:TakeDamage(damage)
				local push = (root.Position - center)
				push = Vector3.new(push.X, 0, push.Z)
				if push.Magnitude > 0.1 then
					root.AssemblyLinearVelocity += push.Unit * 60 + Vector3.new(0, 40, 0)
				end
				if TitanSpawner.OnTitanDamagedPlayer then
					TitanSpawner.OnTitanDamagedPlayer(player, damage)
				end
			end
		end
	end
end

local function updateAI(model: Model, data: any, dt: number, t: number): boolean
	local cfg = data.Config
	local now = os.clock()
	local staggered = now < data.StaggeredUntil
	local targetRoot, _targetPlayer, dist = nearestPlayerRoot(data.Position)

	local moveDir = Vector3.zero
	local chaseRange = if cfg.Abnormal then 600 else 320

	if targetRoot and dist < chaseRange then
		data.State = "Chase"
		local flat = Vector3.new(targetRoot.Position.X - data.Position.X, 0, targetRoot.Position.Z - data.Position.Z)
		if flat.Magnitude > 0.1 then
			moveDir = flat.Unit
		end
		-- Attack when close and roughly at ground level
		local heightDiff = targetRoot.Position.Y - data.Position.Y
		local reach = 2.2 * data.Unit + 6
		if not staggered and now > data.AttackCooldownUntil and dist < reach + 8 and heightDiff < data.Height * 0.55 then
			data.AttackCooldownUntil = now + (if cfg.Abnormal then 2.5 else 4)
			local kind = if math.random() < 0.5 then "Grab" else "Stomp"
			data.AttackPose = kind
			data.AttackPoseUntil = now + 1.0
			telegraph(data, kind)
			local lockPos = data.Position
			task.delay(1.0, function()
				if data.Dead or not model.Parent then
					return
				end
				if os.clock() < data.StaggeredUntil then
					return
				end
				if kind == "Grab" then
					local front = lockPos + (CFrame.Angles(0, data.Yaw, 0)).LookVector * (1.8 * data.Unit)
					damagePlayersInRadius(front + Vector3.new(0, data.Height * 0.45, 0), 2.4 * data.Unit + 8, GameConfig.TitanGrabDamage)
				else
					damagePlayersInRadius(lockPos, 2.8 * data.Unit + 8, GameConfig.TitanAttackDamage)
				end
			end)
		end
		-- Stop walking while winding up an attack or close to target
		if now < data.AttackPoseUntil or dist < 1.6 * data.Unit then
			moveDir = Vector3.zero
		end
	else
		data.State = "Wander"
		if not data.WanderTarget or now > data.WanderUntil or (Vector3.new(data.WanderTarget.X - data.Position.X, 0, data.WanderTarget.Z - data.Position.Z)).Magnitude < 8 then
			data.WanderTarget = randomStreetPoint()
			data.WanderUntil = now + 18
		end
		local wt = data.WanderTarget :: Vector3
		local flat = Vector3.new(wt.X - data.Position.X, 0, wt.Z - data.Position.Z)
		if flat.Magnitude > 0.1 then
			moveDir = flat.Unit
		end
	end

	local moving = moveDir.Magnitude > 0.05 and not staggered
	if moving then
		local speed = cfg.WalkSpeed * (if data.State == "Wander" then 0.6 else 1)
		local nextPos = data.Position + moveDir * speed * dt
		-- Keep inside the walls
		nextPos = Vector3.new(math.clamp(nextPos.X, -270, 270), nextPos.Y, math.clamp(nextPos.Z, -270, 270))
		local gy = groundY(nextPos.X, nextPos.Z, { getFolder(), workspace:FindFirstChild("Characters") or getFolder() })
		-- Don't climb buildings: if the ground ahead is much higher, pick a new direction
		if gy - data.Position.Y > 6 then
			data.WanderTarget = randomStreetPoint()
			if data.State == "Chase" then
				-- slide sideways around the obstacle
				local side = Vector3.new(-moveDir.Z, 0, moveDir.X)
				nextPos = data.Position + side * speed * dt
				gy = data.Position.Y
			else
				nextPos = data.Position
				gy = data.Position.Y
			end
		end
		data.Position = Vector3.new(nextPos.X, gy, nextPos.Z)
		local targetYaw = math.atan2(-moveDir.X, -moveDir.Z)
		local diff = (targetYaw - data.Yaw + math.pi) % (2 * math.pi) - math.pi
		data.Yaw += diff * math.min(1, dt * 4)
	elseif targetRoot and not staggered then
		local flat = Vector3.new(targetRoot.Position.X - data.Position.X, 0, targetRoot.Position.Z - data.Position.Z)
		if flat.Magnitude > 0.1 then
			local targetYaw = math.atan2(-flat.X, -flat.Z)
			local diff = (targetYaw - data.Yaw + math.pi) % (2 * math.pi) - math.pi
			data.Yaw += diff * math.min(1, dt * 5)
		end
	end

	return moving
end

function TitanSpawner.SpawnTitan(typeName: string, position: Vector3): Model?
	local model, data = TitanSpawner.BuildTitan(typeName)
	local ignore = { getFolder() }
	local gy = groundY(position.X, position.Z, ignore)
	data.Position = Vector3.new(position.X, gy, position.Z)
	data.Yaw = math.random() * math.pi * 2
	model.Parent = getFolder()
	poseTitan(model, data, os.clock(), false)
	activeTitans[model] = data

	-- Rise-from-ground spawn effect
	local steam = data.Parts.Torso:FindFirstChild("Steam")
	if steam and steam:IsA("ParticleEmitter") then
		steam:Emit(25)
	end
	return model
end

function TitanSpawner.GetData(model: Model)
	return activeTitans[model]
end

function TitanSpawner.GetAliveCount(): number
	local n = 0
	for model, data in pairs(activeTitans) do
		if model.Parent and not data.Dead then
			n += 1
		end
	end
	return n
end

function TitanSpawner.ClearAll()
	for model in pairs(activeTitans) do
		if model.Parent then
			model:Destroy()
		end
	end
	table.clear(activeTitans)
end

local function dissolve(model: Model, data: any)
	local steam = data.Parts.Torso and data.Parts.Torso:FindFirstChild("Steam")
	if steam and steam:IsA("ParticleEmitter") then
		steam.Rate = 60
	end
	local info = TweenInfo.new(3, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
			TweenService:Create(p, info, { Transparency = 1 }):Play()
		elseif p:IsA("BillboardGui") or p:IsA("PointLight") then
			p:Destroy()
		end
	end
	-- Face and muscle art fades with the body
	task.delay(1.2, function()
		for _, g in ipairs(model:GetDescendants()) do
			if g:IsA("SurfaceGui") then
				g.Enabled = false
			end
		end
	end)
		-- Sink slowly into the ground like a steaming carcass
	task.spawn(function()
		local start = os.clock()
		while os.clock() - start < 3 and model.Parent do
			local a = (os.clock() - start) / 3
			data.Position = Vector3.new(data.Position.X, data.Position.Y - 0.0, data.Position.Z)
			for _, p in ipairs(model:GetChildren()) do
				if p:IsA("BasePart") and p.Anchored then
					p.CFrame = p.CFrame * CFrame.new(0, -data.Height * 0.004 * a, 0)
				end
			end
			task.wait()
		end
	end)
	Debris:AddItem(model, 3.5)
end

function TitanSpawner.Kill(model: Model, killer: Player?)
	local data = activeTitans[model]
	if not data or data.Dead then
		return
	end
	data.Dead = true
	model:SetAttribute("Dead", true)
	activeTitans[model] = data
	dissolve(model, data)
	if TitanSpawner.OnTitanDied then
		TitanSpawner.OnTitanDied(model, killer)
	end
	task.delay(3.6, function()
		activeTitans[model] = nil
	end)
end

-- Apply nape damage. Returns true if the titan died.
function TitanSpawner.DamageNape(model: Model, amount: number, attacker: Player?): boolean
	local data = activeTitans[model]
	if not data or data.Dead then
		return false
	end
	data.Health -= amount
	model:SetAttribute("Health", math.max(0, data.Health))
	local fill = data.Parts.Head:FindFirstChild("HealthBar")
	fill = fill and fill:FindFirstChild("BG")
	fill = fill and fill:FindFirstChild("Fill")
	if fill and fill:IsA("Frame") then
		fill.Size = UDim2.fromScale(math.clamp(data.Health / data.Config.Health, 0, 1), 1)
	end
	local steam = data.Parts.Torso:FindFirstChild("Steam")
	if steam and steam:IsA("ParticleEmitter") then
		steam:Emit(8)
	end
	if data.Health <= 0 then
		TitanSpawner.Kill(model, attacker)
		return true
	end
	return false
end

function TitanSpawner.Stagger(model: Model)
	local data = activeTitans[model]
	if not data or data.Dead then
		return
	end
	data.StaggeredUntil = os.clock() + GameConfig.AnkleStaggerSeconds
	data.Health -= GameConfig.AnkleDamage
	model:SetAttribute("Health", math.max(1, data.Health))
end

-- Heartbeat loop: AI + animation for every live titan
RunService.Heartbeat:Connect(function(dt)
	local t = os.clock()
	for model, data in pairs(activeTitans) do
		if not model.Parent then
			activeTitans[model] = nil
		elseif not data.Dead then
			local ok, moving = pcall(updateAI, model, data, dt, t)
			if not ok then
				warn("[TitanSpawner] AI error: " .. tostring(moving))
				moving = false
			end
			poseTitan(model, data, t, moving == true)
		end
	end
end)

return TitanSpawner
