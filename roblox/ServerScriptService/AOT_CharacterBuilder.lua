-- AOT character builder: ODM gear, harness, uniform and cloak from Parts.
-- ModuleScript: ServerScriptService/AOT_CharacterBuilder
-- Requires: ReplicatedStorage/AOT_Shared/AOT_ODMConfig, AOT_CombatConfig,
--           AOT_SettingsConfig
-- Used by AOT_CharacterService.
--
--   Builder.BuildGear(character)              gear + harness, once per spawn
--   Builder.ApplyAppearance(character, look)  uniform, skin, cloak, hair;
--                                             safe to call again on changes
--
-- Everything is blockout geometry until real models are made in Blender:
-- massless, non-colliding parts welded to R15 body parts, ignored by hooks
-- and blades (CanQuery = false).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local shared = ReplicatedStorage:WaitForChild("AOT_Shared")
local ODMConfig = require(shared:WaitForChild("AOT_ODMConfig"))
local CombatConfig = require(shared:WaitForChild("AOT_CombatConfig"))
local SettingsConfig = require(shared:WaitForChild("AOT_SettingsConfig"))
local GearLayout = require(script.Parent:WaitForChild("AOT_ODMGearV2Layout"))

local Builder = {}

local GEAR_FOLDER = "AOT_ODMGear"
local CLOAK_FOLDER = "AOT_Cloak"
local UNIFORM_FOLDER = "AOT_UniformParts"
local STORED_FOLDER = "AOT_StoredClothes" -- avatar clothes kept here while in uniform
local ORIGINAL_COLOR = "AOT_OriginalColor"
local ORIGINAL_TRANSPARENCY = "AOT_OriginalTransparency"

local COLORS = {
	metal = Color3.fromRGB(176, 180, 184),
	darkMetal = Color3.fromRGB(70, 72, 76),
	trim = Color3.fromRGB(110, 114, 118),
	leather = Color3.fromRGB(92, 60, 38),
	blade = Color3.fromRGB(214, 220, 226),
	grip = Color3.fromRGB(40, 40, 44),
	-- Uniform
	jacket = Color3.fromRGB(176, 150, 104),
	shirt = Color3.fromRGB(228, 226, 218),
	trousers = Color3.fromRGB(222, 218, 206),
	boots = Color3.fromRGB(58, 40, 30),
}

-- Helpers ------------------------------------------------------------------------

local function folder(character: Model, name: string): Folder
	local existing = character:FindFirstChild(name)
	if existing then
		existing:Destroy()
	end
	local f = Instance.new("Folder")
	f.Name = name
	return f
end

-- A massless, non-colliding part welded to `base` at `offset` (base space).
local function weldPart(parent: Instance, base: BasePart, name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material, shape: Enum.PartType?): Part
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
	p.Parent = parent
	return p
end

local function bodyPart(character: Model, name: string): BasePart?
	local p = character:FindFirstChild(name)
	return (p and p:IsA("BasePart")) and p or nil
end

local function hasImportedGear(): boolean
	local assets = ServerStorage:FindFirstChild("AOT_ServerAssets")
	return assets ~= nil and assets:FindFirstChild("ODM") ~= nil
end

-- Imported Blender gear (docs/odm-gear-v2-blender.md): a folder holding the
-- meshes from AOT_ODMGear_v2.fbx, named as in AOT_ODMGearV2Layout.
local MESH_GEAR_FOLDER = "ODMGearV2"
local function meshGearTemplate(): Instance?
	local assets = ServerStorage:FindFirstChild("AOT_ServerAssets")
	return assets and assets:FindFirstChild(MESH_GEAR_FOLDER)
end

-- Offsets were measured on a standard blocky R15 body; stretch them with the
-- real body part's size (within limits) so other body shapes still fit.
local function scaledOffset(body: BasePart, offset: Vector3): Vector3
	local reference = GearLayout.MannequinSizes[body.Name]
	if not reference then
		return offset
	end
	local ratio = Vector3.new(body.Size.X / reference.X, body.Size.Y / reference.Y, body.Size.Z / reference.Z)
	local function clampRatio(value: number): number
		return math.clamp(value, 0.7, 1.5)
	end
	return offset * Vector3.new(clampRatio(ratio.X), clampRatio(ratio.Y), clampRatio(ratio.Z))
end

-- Welds a copy of every imported gear mesh to its body part. Returns how many
-- pieces were placed (0 = the template had none of the expected meshes).
local function buildMeshGear(character: Model, template: Instance, gear: Folder): number
	local placed = 0
	for _, piece in ipairs(GearLayout.Pieces) do
		local body = bodyPart(character, piece.BodyPart)
		local source = template:FindFirstChild(piece.Name, true)
		if body and source and source:IsA("BasePart") then
			local p = source:Clone()
			for _, child in ipairs(p:GetChildren()) do
				if child:IsA("JointInstance") or child:IsA("WeldConstraint") then
					child:Destroy()
				end
			end
			local offset = CFrame.new(scaledOffset(body, piece.Offset))
				* CFrame.Angles(piece.Rotation.X, piece.Rotation.Y, piece.Rotation.Z)
			p.Anchored = false
			p.Massless = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			local ok, material = pcall(function()
				return (Enum.Material :: any)[piece.Material]
			end)
			if ok and material then
				p.Material = material
			end
			p.Color = piece.Color
			p.CFrame = body.CFrame * offset
			local weld = Instance.new("Weld")
			weld.Part0 = body
			weld.Part1 = p
			weld.C0 = offset
			weld.Parent = p
			if piece.HandBlade then
				p:SetAttribute("AOT_GearBlade", true)
			end
			p.Parent = gear
			placed += 1
		end
	end
	return placed
end

-- Gear ------------------------------------------------------------------------------

-- A long blade box on one hip: the case, an end cap, four blade slots on the
-- outer face, and a gas canister slung underneath.
local function bladeBox(gear: Folder, lowerTorso: BasePart, side: number, halfWidth: number)
	local sideName = side < 0 and "Left" or "Right"
	local base = CFrame.new(side * (halfWidth + 0.45), -0.85, 0.25) * CFrame.Angles(0.12, 0, 0)
	local length, height, width = 2.6, 1.0, 0.46
	weldPart(gear, lowerTorso, sideName .. "BladeBox", Vector3.new(width, height, length), base, COLORS.metal, Enum.Material.Metal)
	weldPart(gear, lowerTorso, sideName .. "BoxCap", Vector3.new(width + 0.06, height + 0.06, 0.25), base * CFrame.new(0, 0, -length / 2 + 0.1), COLORS.trim, Enum.Material.Metal)
	weldPart(gear, lowerTorso, sideName .. "BoxCapBack", Vector3.new(width + 0.06, height + 0.06, 0.2), base * CFrame.new(0, 0, length / 2 - 0.1), COLORS.trim, Enum.Material.Metal)
	for slot = 1, 4 do
		local y = -height / 2 + height * (slot - 0.5) / 4
		weldPart(gear, lowerTorso, sideName .. "BladeSlot", Vector3.new(0.03, 0.05, length - 0.5), base * CFrame.new(side * (width / 2 + 0.01), y, 0), COLORS.darkMetal, Enum.Material.Metal)
	end
	-- Gas canister under the box (cylinder axis = X, turned to run front-back).
	weldPart(gear, lowerTorso, sideName .. "GasCanister", Vector3.new(length - 0.3, 0.4, 0.4),
		base * CFrame.new(0, -height / 2 - 0.22, 0.1) * CFrame.Angles(0, math.pi / 2, 0),
		COLORS.metal, Enum.Material.Metal, Enum.PartType.Cylinder)
	-- Strap from the belt down to the box.
	weldPart(gear, lowerTorso, sideName .. "BoxStrap", Vector3.new(0.08, 0.7, 0.16), CFrame.new(side * (halfWidth + 0.2), -0.35, 0.15), COLORS.leather, Enum.Material.Leather)
end

local function harness(gear: Folder, character: Model)
	local upperTorso = bodyPart(character, "UpperTorso")
	if upperTorso then
		local s = upperTorso.Size
		local back = s.Z / 2 + 0.03
		local front = -s.Z / 2 - 0.03
		-- X across the back.
		local diagonal = math.sqrt(s.X * s.X + s.Y * s.Y) * 0.9
		local angle = math.atan2(s.Y, s.X)
		for side = -1, 1, 2 do
			weldPart(gear, upperTorso, "BackStrap", Vector3.new(diagonal, 0.18, 0.06), CFrame.new(0, 0, back) * CFrame.Angles(0, 0, side * angle), COLORS.leather, Enum.Material.Leather)
		end
		-- Two straps down the chest and one across it.
		for side = -1, 1, 2 do
			weldPart(gear, upperTorso, "ChestStrap", Vector3.new(0.16, s.Y, 0.06), CFrame.new(side * s.X * 0.24, 0, front), COLORS.leather, Enum.Material.Leather)
		end
		weldPart(gear, upperTorso, "ChestBand", Vector3.new(s.X * 0.6, 0.14, 0.06), CFrame.new(0, s.Y * 0.1, front - 0.01), COLORS.leather, Enum.Material.Leather)
	end
	-- Two bands round each thigh and one below each knee.
	for _, legName in ipairs({ "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg" }) do
		local leg = bodyPart(character, legName)
		if leg then
			local s = leg.Size
			local heights = legName:find("Upper") and { s.Y * 0.25, -s.Y * 0.2 } or { s.Y * 0.3 }
			for _, y in ipairs(heights) do
				weldPart(gear, leg, "LegStrap", Vector3.new(s.X + 0.06, 0.12, s.Z + 0.06), CFrame.new(0, y, 0), COLORS.leather, Enum.Material.Leather)
			end
		end
	end
end

local function cableOrigin(lowerTorso: BasePart, name: string, position: Vector3)
	local attachment = lowerTorso:FindFirstChild(name) or Instance.new("Attachment")
	attachment.Name = name
	attachment.Position = position
	attachment.Parent = lowerTorso
end

function Builder.BuildGear(character: Model)
	local lowerTorso = bodyPart(character, "LowerTorso")
	local leftHand = bodyPart(character, "LeftHand")
	local rightHand = bodyPart(character, "RightHand")
	if not (lowerTorso and leftHand and rightHand) then
		warn(("[AOT Gear] %s is missing R15 parts; no gear."):format(character.Name))
		return
	end
	local hip = lowerTorso.Size
	local halfWidth = hip.X / 2
	local back = hip.Z / 2 -- +Z is the back of an R15 body part

	-- Cables leave from the front of the hip launchers.
	cableOrigin(lowerTorso, ODMConfig.LeftCableAttachment, Vector3.new(-(halfWidth + 0.18), 0.05, -0.35))
	cableOrigin(lowerTorso, ODMConfig.RightCableAttachment, Vector3.new(halfWidth + 0.18, 0.05, -0.35))

	local gear = folder(character, GEAR_FOLDER)

	-- Imported Blender gear first; the block gear below is the fallback.
	local template = meshGearTemplate()
	if template then
		local placed = buildMeshGear(character, template, gear)
		if placed > 0 then
			-- The mesh launchers sit further forward: move the cable muzzles.
			cableOrigin(lowerTorso, ODMConfig.LeftCableAttachment, scaledOffset(lowerTorso, GearLayout.LeftCableOrigin))
			cableOrigin(lowerTorso, ODMConfig.RightCableAttachment, scaledOffset(lowerTorso, GearLayout.RightCableOrigin))
			if placed < #GearLayout.Pieces then
				warn(("[AOT Gear] %s: only %d of %d gear meshes found; check the names."):format(MESH_GEAR_FOLDER, placed, #GearLayout.Pieces))
			end
			gear.Parent = character
			Builder.WatchBlades(character, gear)
			return
		end
		warn(("[AOT Gear] ServerStorage/AOT_ServerAssets/%s has none of the expected meshes; using the block gear."):format(MESH_GEAR_FOLDER))
	end
	if hasImportedGear() then
		gear:Destroy()
		return
	end

	-- Belt, back motor unit and two small gas tanks.
	weldPart(gear, lowerTorso, "Belt", Vector3.new(hip.X + 0.12, 0.3, hip.Z + 0.12), CFrame.new(0, 0.02, 0), COLORS.leather, Enum.Material.Leather)
	weldPart(gear, lowerTorso, "MotorUnit", Vector3.new(1.0, 0.6, 0.4), CFrame.new(0, 0.05, back + 0.22), COLORS.darkMetal, Enum.Material.Metal)
	weldPart(gear, lowerTorso, "MotorCover", Vector3.new(0.7, 0.4, 0.1), CFrame.new(0, 0.05, back + 0.45), COLORS.trim, Enum.Material.Metal)
	for side = -1, 1, 2 do
		local sideName = side < 0 and "Left" or "Right"
		weldPart(gear, lowerTorso, sideName .. "GasTank", Vector3.new(1.3, 0.32, 0.32),
			CFrame.new(side * 0.5, -0.3, back + 0.38) * CFrame.Angles(0, 0, side * 0.35),
			COLORS.metal, Enum.Material.Metal, Enum.PartType.Cylinder)
		-- Hook launcher pointing forward on the hip.
		weldPart(gear, lowerTorso, sideName .. "Launcher", Vector3.new(0.7, 0.28, 0.28),
			CFrame.new(side * (halfWidth + 0.16), 0.05, -0.05) * CFrame.Angles(0, math.pi / 2, 0),
			COLORS.darkMetal, Enum.Material.Metal, Enum.PartType.Cylinder)
		bladeBox(gear, lowerTorso, side, halfWidth)
	end

	harness(gear, character)

	-- Grips with triggers, and blades. With the arm hanging down, a hand's -Z
	-- faces forward, so the blades point forward from the fists.
	for _, hand in ipairs({ leftHand, rightHand }) do
		local sideName = hand == leftHand and "Left" or "Right"
		weldPart(gear, hand, sideName .. "Grip", Vector3.new(0.24, 0.24, 0.75), CFrame.new(0, -0.05, 0), COLORS.grip, Enum.Material.Metal)
		weldPart(gear, hand, sideName .. "Trigger", Vector3.new(0.08, 0.28, 0.22), CFrame.new(0, -0.2, -0.1), COLORS.darkMetal, Enum.Material.Metal)
		local blade = weldPart(gear, hand, sideName .. "Blade", Vector3.new(0.05, 0.3, 3.4), CFrame.new(0, -0.05, -0.375 - 1.7), COLORS.blade, Enum.Material.Metal)
		blade.Reflectance = 0.25
		blade:SetAttribute("AOT_GearBlade", true)
	end

	gear.Parent = character
	Builder.WatchBlades(character, gear)
end

-- Hand blades disappear while dull (durability 0) or reloading.
function Builder.WatchBlades(character: Model, gear: Folder)
	local function updateBlades()
		local durability = character:GetAttribute(CombatConfig.DurabilityAttribute)
		local reloading = character:GetAttribute(CombatConfig.ReloadingAttribute) == true
		local visible = (typeof(durability) ~= "number" or durability > 0) and not reloading
		for _, child in ipairs(gear:GetChildren()) do
			if child:GetAttribute("AOT_GearBlade") then
				(child :: BasePart).Transparency = visible and 0 or 1
			end
		end
	end
	character:GetAttributeChangedSignal(CombatConfig.DurabilityAttribute):Connect(updateBlades)
	character:GetAttributeChangedSignal(CombatConfig.ReloadingAttribute):Connect(updateBlades)
	updateBlades()
end

-- Appearance ------------------------------------------------------------------------

export type Look = {
	outfit: string, -- "Uniform" or "Avatar"
	skinTone: number, -- 0 = keep the avatar's skin, 1..8 = SettingsConfig.SkinTones
	regiment: string, -- key of SettingsConfig.Regiments
	cloak: boolean,
	hair: string, -- "Avatar" or "None"
}

local SKIN_PARTS = { Head = true, LeftHand = true, RightHand = true }
local UNIFORM_COLORS = {
	UpperTorso = COLORS.shirt,
	LeftUpperArm = COLORS.jacket,
	RightUpperArm = COLORS.jacket,
	LeftLowerArm = COLORS.jacket,
	RightLowerArm = COLORS.jacket,
	LowerTorso = COLORS.trousers,
	LeftUpperLeg = COLORS.trousers,
	RightUpperLeg = COLORS.trousers,
	LeftLowerLeg = COLORS.boots,
	RightLowerLeg = COLORS.boots,
	LeftFoot = COLORS.boots,
	RightFoot = COLORS.boots,
}
local BODY_PARTS = {
	"Head", "UpperTorso", "LowerTorso",
	"LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand",
	"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot",
}

local function isLayeredClothing(accessory: Accessory): boolean
	local handle = accessory:FindFirstChild("Handle")
	return handle ~= nil and handle:FindFirstChildOfClass("WrapLayer") ~= nil
end

-- Clothes (Shirt, Pants, T-shirt, BodyColors, layered clothing) are moved into
-- a folder while in uniform, where they don't render, and moved back after.
-- A stored accessory still renders (it keeps its welded Handle), so hide it.
local function setAccessoryHidden(accessory: Instance, hidden: boolean)
	for _, descendant in ipairs(accessory:GetDescendants()) do
		if descendant:IsA("BasePart") then
			if descendant:GetAttribute(ORIGINAL_TRANSPARENCY) == nil then
				descendant:SetAttribute(ORIGINAL_TRANSPARENCY, descendant.Transparency)
			end
			descendant.Transparency = hidden and 1 or descendant:GetAttribute(ORIGINAL_TRANSPARENCY)
		end
	end
end

local function storeClothes(character: Model, stored: Folder)
	for _, child in ipairs(character:GetChildren()) do
		if child:IsA("Clothing") or child:IsA("ShirtGraphic") or child:IsA("BodyColors")
			or (child:IsA("Accessory") and isLayeredClothing(child))
		then
			if child:IsA("Accessory") then
				setAccessoryHidden(child, true)
			end
			child.Parent = stored
		end
	end
end

local function restoreClothes(character: Model, stored: Folder)
	for _, child in ipairs(stored:GetChildren()) do
		if child:IsA("Accessory") then
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				setAccessoryHidden(child, false)
				humanoid:AddAccessory(child)
			end
		else
			child.Parent = character
		end
	end
end

local function rememberColor(part: BasePart)
	if part:GetAttribute(ORIGINAL_COLOR) == nil then
		part:SetAttribute(ORIGINAL_COLOR, part.Color)
	end
end

local function buildUniformParts(character: Model)
	local parts = folder(character, UNIFORM_FOLDER)
	local upperTorso = bodyPart(character, "UpperTorso")
	if upperTorso then
		local s = upperTorso.Size
		local front = -s.Z / 2 - 0.02
		-- Open jacket: two front panels leaving the white shirt showing.
		for side = -1, 1, 2 do
			weldPart(parts, upperTorso, "JacketPanel", Vector3.new(s.X * 0.3, s.Y, 0.05), CFrame.new(side * s.X * 0.36, 0, front), COLORS.jacket, Enum.Material.Fabric)
		end
		-- Short jacket back, ending above the waist, and a collar.
		weldPart(parts, upperTorso, "JacketBack", Vector3.new(s.X + 0.04, s.Y * 0.35, s.Z + 0.04), CFrame.new(0, s.Y * 0.33, 0), COLORS.jacket, Enum.Material.Fabric)
		weldPart(parts, upperTorso, "Collar", Vector3.new(s.X * 0.55, 0.18, s.Z + 0.1), CFrame.new(0, s.Y / 2, 0.02), COLORS.jacket, Enum.Material.Fabric)
	end
	parts.Parent = character
end

local function buildCloak(character: Model, color: Color3)
	local upperTorso = bodyPart(character, "UpperTorso")
	local lowerTorso = bodyPart(character, "LowerTorso")
	if not (upperTorso and lowerTorso) then
		return
	end
	local cloak = folder(character, CLOAK_FOLDER)
	local s = upperTorso.Size
	local length = s.Y + lowerTorso.Size.Y + 1.4
	-- Hangs from the shoulders, tilted back a little to clear the gear.
	local top = CFrame.new(0, s.Y / 2, s.Z / 2 + 0.55)
	weldPart(cloak, upperTorso, "Cloak", Vector3.new(s.X * 1.2, length, 0.1), top * CFrame.Angles(math.rad(-8), 0, 0) * CFrame.new(0, -length / 2, 0), color, Enum.Material.Fabric)
	weldPart(cloak, upperTorso, "Hood", Vector3.new(s.X * 0.7, 0.35, 0.6), CFrame.new(0, s.Y / 2 + 0.05, s.Z / 2 + 0.2), color, Enum.Material.Fabric)
	cloak.Parent = character
end

local function setHairVisible(character: Model, visible: boolean)
	for _, accessory in ipairs(character:GetChildren()) do
		-- ODM_* accessories are imported gear, not hair or hats.
		if accessory:IsA("Accessory") and not isLayeredClothing(accessory) and not accessory.Name:match("^ODM_") then
			for _, descendant in ipairs(accessory:GetDescendants()) do
				if descendant:IsA("BasePart") then
					if descendant:GetAttribute(ORIGINAL_TRANSPARENCY) == nil then
						descendant:SetAttribute(ORIGINAL_TRANSPARENCY, descendant.Transparency)
					end
					descendant.Transparency = visible and descendant:GetAttribute(ORIGINAL_TRANSPARENCY) or 1
				end
			end
		end
	end
end

function Builder.ApplyAppearance(character: Model, look: Look)
	local stored = character:FindFirstChild(STORED_FOLDER)
	if not stored then
		stored = Instance.new("Folder")
		stored.Name = STORED_FOLDER
		stored.Parent = character
	end

	-- Remember every body part's own colour once, before changing anything.
	for _, name in ipairs(BODY_PARTS) do
		local p = bodyPart(character, name)
		if p then
			rememberColor(p)
		end
	end

	local uniform = look.outfit == "Uniform"
	if uniform then
		storeClothes(character, stored)
		buildUniformParts(character)
	else
		restoreClothes(character, stored)
		local parts = character:FindFirstChild(UNIFORM_FOLDER)
		if parts then
			parts:Destroy()
		end
	end

	local skin = SettingsConfig.SkinTones[look.skinTone]
	local head = bodyPart(character, "Head")
	local avatarSkin = head and head:GetAttribute(ORIGINAL_COLOR)
	for _, name in ipairs(BODY_PARTS) do
		local p = bodyPart(character, name)
		if p then
			local original = p:GetAttribute(ORIGINAL_COLOR) or p.Color
			if SKIN_PARTS[name] then
				p.Color = skin or original
			elseif uniform then
				p.Color = UNIFORM_COLORS[name] or original
			elseif skin and original == avatarSkin then
				p.Color = skin -- bare skin on the avatar (no clothing colour)
			else
				p.Color = original
			end
		end
	end

	local regiment = SettingsConfig.Regiments[look.regiment]
	local cloakColor = regiment and regiment.Cloak
	if look.cloak and cloakColor then
		buildCloak(character, cloakColor)
	else
		local cloak = character:FindFirstChild(CLOAK_FOLDER)
		if cloak then
			cloak:Destroy()
		end
	end

	setHairVisible(character, look.hair ~= "None")
end

return Builder
