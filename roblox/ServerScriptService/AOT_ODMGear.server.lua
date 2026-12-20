-- AOT placeholder ODM gear: visible gear on every character, built from Parts.
-- Script: ServerScriptService/AOT_ODMGear
-- Requires: ReplicatedStorage/AOT_Shared/AOT_ODMConfig, AOT_CombatConfig
--
-- Until the real ODM model is made in Blender and imported, every R15
-- character gets simple blockout gear welded to its body parts:
--   * belt, back motor unit and two gas tanks
--   * a hook launcher on each hip (the cables shoot from these)
--   * a blade box hanging beside each thigh
--   * a grip and blade in each hand (blades vanish while dull or reloading)
-- All parts are massless and non-colliding, so they never change movement,
-- and CanQuery = false, so hooks and slashes ignore them.
--
-- It also adds the cable origin Attachments (AOT_LeftCableOrigin and
-- AOT_RightCableOrigin on LowerTorso) that AOT_ODMMovementServer draws the
-- cables from. Those are added even when real gear is imported.
--
-- Real gear: once ServerStorage/AOT_ServerAssets/ODM exists (see
-- AOT_ODMEquipmentService), the placeholder parts are skipped.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local shared = ReplicatedStorage:WaitForChild("AOT_Shared")
local ODMConfig = require(shared:WaitForChild("AOT_ODMConfig"))
local CombatConfig = require(shared:WaitForChild("AOT_CombatConfig"))

local GEAR_FOLDER_NAME = "AOT_ODMGear"

local COLORS = {
	metal = Color3.fromRGB(132, 138, 144),
	darkMetal = Color3.fromRGB(62, 64, 68),
	leather = Color3.fromRGB(74, 50, 32),
	blade = Color3.fromRGB(214, 220, 226),
	grip = Color3.fromRGB(38, 38, 42),
}

local function hasImportedGear(): boolean
	local assets = ServerStorage:FindFirstChild("AOT_ServerAssets")
	return assets ~= nil and assets:FindFirstChild("ODM") ~= nil
end

-- A massless, non-colliding part welded to `base` at `offset` (in base space).
local function gearPart(folder: Instance, base: BasePart, name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material
	if shape then
		p.Shape = shape
	end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = false
	p.Massless = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CFrame = base.CFrame * offset

	local weld = Instance.new("Weld")
	weld.Part0 = base
	weld.Part1 = p
	weld.C0 = offset
	weld.Parent = p

	p.Parent = folder
	return p
end

local function cableOrigin(lowerTorso: BasePart, name: string, position: Vector3)
	local attachment = lowerTorso:FindFirstChild(name) or Instance.new("Attachment")
	attachment.Name = name
	attachment.Position = position
	attachment.Parent = lowerTorso
end

local function buildGear(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		return
	end
	local lowerTorso = character:WaitForChild("LowerTorso", 10) :: BasePart?
	local leftHand = character:WaitForChild("LeftHand", 10) :: BasePart?
	local rightHand = character:WaitForChild("RightHand", 10) :: BasePart?
	if not (lowerTorso and leftHand and rightHand) then
		warn(("[AOT Gear] %s is missing R15 parts; no gear."):format(character.Name))
		return
	end

	local hip = lowerTorso.Size
	local halfWidth = hip.X / 2
	local back = hip.Z / 2 -- +Z is the back of an R15 body part

	-- Cable origins at the front of each hip launcher.
	cableOrigin(lowerTorso, ODMConfig.LeftCableAttachment, Vector3.new(-(halfWidth + 0.15), 0.05, -0.3))
	cableOrigin(lowerTorso, ODMConfig.RightCableAttachment, Vector3.new(halfWidth + 0.15, 0.05, -0.3))

	if hasImportedGear() then
		return
	end

	local old = character:FindFirstChild(GEAR_FOLDER_NAME)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = GEAR_FOLDER_NAME

	-- Belt and back unit.
	gearPart(folder, lowerTorso, "Belt", Vector3.new(hip.X + 0.12, 0.28, hip.Z + 0.12), CFrame.new(0, 0, 0), COLORS.leather, Enum.Material.Leather)
	gearPart(folder, lowerTorso, "MotorUnit", Vector3.new(0.9, 0.55, 0.35), CFrame.new(0, 0.05, back + 0.2), COLORS.darkMetal, Enum.Material.Metal)

	for _, side in ipairs({ -1, 1 }) do
		local sideName = side < 0 and "Left" or "Right"

		-- Gas tank: a cylinder (axis = X) behind the hip, angled down and out.
		gearPart(folder, lowerTorso, sideName .. "GasTank", Vector3.new(1.5, 0.34, 0.34),
			CFrame.new(side * 0.45, -0.3, back + 0.38) * CFrame.Angles(0, 0, side * 0.35),
			COLORS.metal, Enum.Material.Metal, Enum.PartType.Cylinder)

		-- Hook launcher: a short cylinder pointing forward on the hip.
		gearPart(folder, lowerTorso, sideName .. "Launcher", Vector3.new(0.6, 0.26, 0.26),
			CFrame.new(side * (halfWidth + 0.13), 0.05, 0) * CFrame.Angles(0, math.pi / 2, 0),
			COLORS.darkMetal, Enum.Material.Metal, Enum.PartType.Cylinder)

		-- Blade box beside the thigh, tilted slightly back.
		gearPart(folder, lowerTorso, sideName .. "BladeBox", Vector3.new(0.3, 0.75, 1.7),
			CFrame.new(side * (halfWidth + 0.32), -0.7, 0.15) * CFrame.Angles(0.15, 0, 0),
			COLORS.metal, Enum.Material.Metal)
	end

	-- Grips and blades. With the arm hanging down, a hand's -Z faces forward,
	-- so the blades point forward from the fists.
	for _, hand in ipairs({ leftHand, rightHand }) do
		local sideName = hand == leftHand and "Left" or "Right"
		gearPart(folder, hand, sideName .. "Grip", Vector3.new(0.22, 0.22, 0.7), CFrame.new(0, -0.05, 0), COLORS.grip, Enum.Material.Metal)
		local blade = gearPart(folder, hand, sideName .. "Blade", Vector3.new(0.05, 0.3, 3.4), CFrame.new(0, -0.05, -0.35 - 1.7), COLORS.blade, Enum.Material.Metal)
		blade.Reflectance = 0.25
		blade:SetAttribute("AOT_GearBlade", true)
	end

	folder.Parent = character

	-- Blades disappear while dull (durability 0) or reloading.
	local function updateBlades()
		local durability = character:GetAttribute(CombatConfig.DurabilityAttribute)
		local reloading = character:GetAttribute(CombatConfig.ReloadingAttribute) == true
		local visible = (typeof(durability) ~= "number" or durability > 0) and not reloading
		for _, child in ipairs(folder:GetChildren()) do
			if child:GetAttribute("AOT_GearBlade") then
				(child :: BasePart).Transparency = visible and 0 or 1
			end
		end
	end
	character:GetAttributeChangedSignal(CombatConfig.DurabilityAttribute):Connect(updateBlades)
	character:GetAttributeChangedSignal(CombatConfig.ReloadingAttribute):Connect(updateBlades)
	updateBlades()
end

local function bindPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		buildGear(character)
	end)
	if player.Character then
		task.spawn(buildGear, player.Character)
	end
end

Players.PlayerAdded:Connect(bindPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	bindPlayer(player)
end
