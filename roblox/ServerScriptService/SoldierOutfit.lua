-- SoldierOutfit (ModuleScript, ServerScriptService)
-- Dresses a player's character as the blocky Survey Corps soldier built in Blender
-- (assets/soldier): anime face, blond chunky hair, tan jacket over a dark shirt,
-- Wings of Freedom on the back, belt and harness, red armband, knee boots and ODM gear.
--
-- Works on R6 (best match: the art is laid out for the R6 parts) and on R15, where
-- each R6 face is split across the R15 pieces (UpperTorso/LowerTorso, arm and leg parts).
-- Art comes from ReplicatedStorage.SoldierArt, generated from the same data as the
-- Blender textures.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SoldierArt = require(ReplicatedStorage:WaitForChild("SoldierArt"))

local SoldierOutfit = {}

local PX = 100 -- SurfaceGui pixels per stud
local FACES = { "Front", "Back", "Right", "Left", "Top", "Bottom" }

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- Which character part shows which slice (in studs from the top) of each R6 art part.
local R6_MAP = {
	{ Art = "Head", Part = "Head" },
	{ Art = "Torso", Part = "Torso" },
	{ Art = "LeftArm", Part = "Left Arm" },
	{ Art = "RightArm", Part = "Right Arm" },
	{ Art = "LeftLeg", Part = "Left Leg" },
	{ Art = "RightLeg", Part = "Right Leg" },
}
local R15_MAP = {
	{ Art = "Head", Part = "Head" },
	{ Art = "Torso", Part = "UpperTorso", Y0 = 0, Y1 = 1.4 },
	{ Art = "Torso", Part = "LowerTorso", Y0 = 1.4, Y1 = 2 },
}
for _, side in ipairs({ "Left", "Right" }) do
	table.insert(R15_MAP, { Art = side .. "Arm", Part = side .. "UpperArm", Y0 = 0, Y1 = 0.9 })
	table.insert(R15_MAP, { Art = side .. "Arm", Part = side .. "LowerArm", Y0 = 0.9, Y1 = 1.6 })
	table.insert(R15_MAP, { Art = side .. "Arm", Part = side .. "Hand", Y0 = 1.6, Y1 = 2 })
	table.insert(R15_MAP, { Art = side .. "Leg", Part = side .. "UpperLeg", Y0 = 0, Y1 = 1.0 })
	table.insert(R15_MAP, { Art = side .. "Leg", Part = side .. "LowerLeg", Y0 = 1.0, Y1 = 1.7 })
	table.insert(R15_MAP, { Art = side .. "Leg", Part = side .. "Foot", Y0 = 1.7, Y1 = 2 })
end

local function faceSize(artPart: string, face: string): (number, number)
	local s = SoldierArt.Parts[artPart].Size
	if face == "Front" or face == "Back" then
		return s[1], s[2]
	elseif face == "Right" or face == "Left" then
		return s[3], s[2]
	end
	return s[1], s[3]
end

local function shapeFrame(parent: Instance, shape: any, z: number)
	local function frame(): Frame
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.BackgroundColor3 = rgb(shape.c)
		f.BackgroundTransparency = 1 - shape.a
		f.BorderSizePixel = 0
		f.ZIndex = z
		f.Parent = parent
		return f
	end
	if shape.k == "s" then
		local p, w = shape.p, shape.w
		for i = 1, #w do
			local x1, y1 = p[2 * i - 1] * PX, p[2 * i] * PX
			local x2, y2 = p[2 * i + 1] * PX, p[2 * i + 2] * PX
			local len = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
			local thick = math.max(1, w[i] * PX)
			local f = frame()
			f.Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2)
			f.Size = UDim2.fromOffset(len + thick * 0.6, thick)
			f.Rotation = math.deg(math.atan2(y2 - y1, x2 - x1))
		end
	else
		local f = frame()
		f.Position = UDim2.fromOffset(shape.x * PX, shape.y * PX)
		f.Size = UDim2.fromOffset(shape.w * PX, shape.h * PX)
		f.Rotation = shape.r
		local radius = if shape.k == "e" then 0.5 else (shape.rd or 0)
		if radius > 0 then
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(radius, 0)
			corner.Parent = f
		end
	end
end

-- Draw the art of one R6 part onto a character part, showing rows y0..y1 (studs).
local function paint(part: BasePart, artPart: string, y0: number?, y1: number?)
	local faces = SoldierArt.Faces[artPart]
	for _, face in ipairs(FACES) do
		local shapes = faces[face]
		local fw, fh = faceSize(artPart, face)
		local top, bottom = y0 or 0, y1 or fh
		local isCap = face == "Top" or face == "Bottom"
		if isCap then
			-- only the topmost / bottommost slice shows the cap faces
			if (face == "Top" and top > 0) or (face == "Bottom" and y1 and y1 < SoldierArt.Parts[artPart].Size[2]) then
				shapes = nil
			end
			top, bottom = 0, fh
		end
		local gui = Instance.new("SurfaceGui")
		gui.Name = "Uniform_" .. face
		gui.Face = Enum.NormalId[face]
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(fw * PX, (bottom - top) * PX)
		gui.LightInfluence = 1
		gui.MaxDistance = 300
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.ResetOnSpawn = false
		local base = Instance.new("Frame")
		base.Name = "Base"
		base.BackgroundColor3 = rgb(SoldierArt.Base[artPart])
		base.BorderSizePixel = 0
		base.Size = UDim2.fromOffset(fw * PX, fh * PX)
		base.Position = UDim2.fromOffset(0, -top * PX)
		base.Parent = gui
		if shapes then
			for i, s in ipairs(shapes) do
				shapeFrame(base, s, i + 1)
			end
		end
		gui.Parent = part
	end
end

local function decor(name: string, size: Vector3, color: Color3, className: string?): BasePart
	local p = Instance.new(className or "Part") :: BasePart
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

local function weld(part0: BasePart, part1: BasePart, cf: CFrame)
	part1.CFrame = cf
	local w = Instance.new("WeldConstraint")
	w.Part0 = part0
	w.Part1 = part1
	w.Parent = part1
end

local function v3(t: { number }): Vector3
	return Vector3.new(t[1], t[2], t[3])
end

local function bez(a: Vector3, b: Vector3, c: Vector3, t: number): Vector3
	return a * (1 - t) ^ 2 + b * (2 * (1 - t) * t) + c * (t * t)
end

local function buildHair(folder: Instance, head: BasePart)
	local color = rgb(SoldierArt.Colors.hair)
	local cap = SoldierArt.HairCap
	local capPart = decor("HairCap", v3(cap.Size), color)
	capPart.Parent = folder
	weld(head, capPart, head.CFrame * CFrame.new(v3(cap.Center)))
	local thick = 0.16
	for _, c in ipairs(SoldierArt.HairClumps) do
		local root, ctrl, tip, w = v3(c[1]), v3(c[2]), v3(c[3]), c[4]
		local mid = bez(root, ctrl, tip, 0.5)
		for seg = 1, 2 do
			local a = if seg == 1 then root else mid
			local b = if seg == 1 then mid else tip
			local len = (b - a).Magnitude
			if len > 0.02 then
				local dir = (b - a).Unit
				local out = ((a + b) / 2 - Vector3.new(0, -0.1, 0)).Unit
				local side = dir:Cross(out)
				if side.Magnitude < 1e-3 then
					side = Vector3.xAxis
				end
				local cf = CFrame.lookAt((a + b) / 2, b, side.Unit)
				local p = if seg == 1
					then decor("HairClump", Vector3.new(thick, w, len * 1.05), color)
					else decor("HairTip", Vector3.new(thick, w * 0.8, len), color, "WedgePart")
				p.Parent = folder
				weld(head, p, head.CFrame * cf)
			end
		end
	end
end

local function stripAvatar(character: Model)
	for _, child in ipairs(character:GetChildren()) do
		if child:IsA("Accessory") or child:IsA("Shirt") or child:IsA("Pants") or child:IsA("ShirtGraphic")
			or child:IsA("CharacterMesh") or child:IsA("BodyColors") then
			child:Destroy()
		end
	end
	local head = character:FindFirstChild("Head")
	if head then
		for _, d in ipairs(head:GetChildren()) do
			if d:IsA("Decal") then
				d:Destroy()
			end
		end
	end
end

-- Apply the uniform. Returns the "ScoutGear" model (gear parts are put inside it).
function SoldierOutfit.Apply(character: Model): Model?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local rootPart = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not rootPart then
		return nil
	end
	local r15 = humanoid.RigType == Enum.HumanoidRigType.R15
	stripAvatar(character)
	-- keep late-loading avatar items off the uniform
	character.ChildAdded:Connect(function(child)
		if child:IsA("Accessory") or child:IsA("Shirt") or child:IsA("Pants") or child:IsA("ShirtGraphic")
			or child:IsA("CharacterMesh") then
			task.defer(function()
				child:Destroy()
			end)
		end
	end)

	local head = character:FindFirstChild("Head") :: BasePart?
	if head and not r15 then
		-- R6: square block head like the model (removes the round head mesh)
		local mesh = head:FindFirstChildOfClass("SpecialMesh")
		if mesh then
			mesh:Destroy()
		end
		local s = SoldierArt.Parts.Head.Size
		local torso = character:FindFirstChild("Torso")
		local neck = torso and torso:FindFirstChild("Neck")
		head.Size = Vector3.new(s[1], s[2], s[3])
		if neck and neck:IsA("Motor6D") then
			neck.C1 = CFrame.new(0, -s[2] / 2, 0) * neck.C1.Rotation
		end
	end

	local colors = SoldierArt.Colors
	for _, entry in ipairs(if r15 then R15_MAP else R6_MAP) do
		local part = character:FindFirstChild(entry.Part)
		if part and part:IsA("BasePart") then
			part.Color = rgb(SoldierArt.Base[entry.Art])
			paint(part, entry.Art, entry.Y0, entry.Y1)
		end
	end
	if r15 then
		for _, n in ipairs({ "LeftHand", "RightHand" }) do
			local p = character:FindFirstChild(n)
			if p and p:IsA("BasePart") then
				p.Color = rgb(colors.skin)
			end
		end
	end

	local gear = Instance.new("Model")
	gear.Name = "ScoutGear"
	gear.Parent = character

	if head then
		local hair = Instance.new("Folder")
		hair.Name = "Hair"
		hair.Parent = gear
		buildHair(hair, head)
	end

	-- 3D gear placed in the R6 layout around the root part, then welded to the nearest body part.
	local rootY = SoldierArt.Parts.Torso.Center[2] -- the root part sits at the torso centre
	local function attachPart(name: string, y: number): BasePart?
		if not r15 then
			local map = { Torso = "Torso", LeftArm = "Left Arm", RightArm = "Right Arm", LeftLeg = "Left Leg", RightLeg = "Right Leg" }
			return character:FindFirstChild(map[name]) :: BasePart?
		end
		local map = {
			Torso = if y < 2.6 then "LowerTorso" else "UpperTorso",
			LeftArm = "LeftUpperArm", RightArm = "RightUpperArm",
			LeftLeg = "LeftUpperLeg", RightLeg = "RightUpperLeg",
		}
		return character:FindFirstChild(map[name]) :: BasePart?
	end
	for _, g in ipairs(SoldierArt.Gear) do
		local target = attachPart(g.Attach, g.Center[2])
		if target then
			local p: BasePart
			if g.Kind == "cyl" then
				p = decor(g.Name, Vector3.new(g.Length, g.Radius * 2, g.Radius * 2), rgb(g.Color))
				p.Shape = Enum.PartType.Cylinder
			else
				p = decor(g.Name, v3(g.Size), rgb(g.Color))
			end
			local metal = g.Color[1] > 150 and g.Color[3] > 150
			p.Material = if metal then Enum.Material.Metal else Enum.Material.SmoothPlastic
			p.Parent = gear
			local offset = CFrame.new(g.Center[1], g.Center[2] - rootY, g.Center[3])
			if g.Kind == "cyl" then
				offset *= CFrame.Angles(0, 0, math.rad(90)) -- cylinder axis is X; stand it upright
			end
			weld(target, p, rootPart.CFrame * offset)
		end
	end
	return gear
end

-- Optional: dress every player automatically (GameManager calls Apply itself).
function SoldierOutfit.ApplyWhenReady(player: Player, character: Model): Model?
	local started = os.clock()
	while not player:HasAppearanceLoaded() and os.clock() - started < 6 do
		task.wait(0.1)
	end
	if character.Parent == nil then
		return nil
	end
	return SoldierOutfit.Apply(character)
end

return SoldierOutfit
