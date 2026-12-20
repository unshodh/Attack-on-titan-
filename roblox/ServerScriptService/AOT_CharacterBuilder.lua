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
local BlockLayout = require(script.Parent:WaitForChild("AOT_BlockGearLayout"))
local MeshLayout = require(script.Parent:WaitForChild("AOT_ODMGearMeshLayout"))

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
local function scaledOffset(body: BasePart, offset: Vector3, sizes: { [string]: Vector3 }?): Vector3
	local reference = (sizes or GearLayout.MannequinSizes)[body.Name]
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

-- Imported v4 mesh gear (docs/odm-gear-v4-mesh.md): the model made from
-- AOT_ODMGear_v4.fbx, anywhere in ServerStorage/AOT_ServerAssets. It holds
-- four marker meshes two studs apart along each axis of the space the gear
-- was modelled in; measuring them undoes whatever turn or scale the Studio
-- importer applied, so each mesh goes back where it was modelled.
type MeshPlacement = { body: string, offset: CFrame, size: Vector3, source: BasePart, piece: any }
local meshPlacementCache: { [Instance]: { MeshPlacement } } = {}

local function meshGearV4Template(): Instance?
	local assets = ServerStorage:FindFirstChild("AOT_ServerAssets")
	if not assets then
		return nil
	end
	local named = assets:FindFirstChild(MeshLayout.FolderName)
	if named and named:FindFirstChild(MeshLayout.Markers.Origin, true) then
		return named
	end
	local marker = assets:FindFirstChild(MeshLayout.Markers.Origin, true)
	return marker and marker.Parent
end

local function meshGearV4Placements(template: Instance): { MeshPlacement }?
	local cached = meshPlacementCache[template]
	if cached then
		return cached
	end
	local function marker(key: string): BasePart?
		local found = template:FindFirstChild(MeshLayout.Markers[key], true)
		return if found and found:IsA("BasePart") then found else nil
	end
	local origin, markerX, markerY, markerZ = marker("Origin"), marker("X"), marker("Y"), marker("Z")
	if not (origin and markerX and markerY and markerZ) then
		warn("[AOT Gear] The imported v4 gear is missing its marker meshes; re-import AOT_ODMGear_v4.fbx with Merge Meshes off.")
		return nil
	end
	local alongX = markerX.Position - origin.Position
	local alongY = markerY.Position - origin.Position
	local alongZ = markerZ.Position - origin.Position
	local scale = alongX.Magnitude / MeshLayout.MarkerSpacing
	if scale < 1e-4 or alongY.Magnitude < 1e-4 then
		warn("[AOT Gear] The v4 gear markers are on top of each other; re-import AOT_ODMGear_v4.fbx.")
		return nil
	end
	local unitX = alongX.Unit
	local unitY = (alongY - unitX * alongY:Dot(unitX)).Unit
	local unitZ = unitX:Cross(unitY)
	if unitZ:Dot(alongZ) < 0 then
		warn("[AOT Gear] The v4 gear was imported mirrored; the meshes may look inside out.")
	end
	-- The modelling space as the importer left it.
	local space = CFrame.fromMatrix(origin.Position, unitX, unitY, unitZ)

	local placements: { MeshPlacement } = {}
	for _, piece in ipairs(MeshLayout.Pieces) do
		local source = template:FindFirstChild(piece.Name, true)
		local centre = MeshLayout.MannequinCentres[piece.BodyPart]
		if source and source:IsA("BasePart") and centre then
			local relative = space:ToObjectSpace(source.CFrame)
			local modelled = CFrame.new(relative.Position / scale) * relative.Rotation
			table.insert(placements, {
				body = piece.BodyPart,
				offset = CFrame.new(-centre) * modelled,
				size = source.Size / scale,
				source = source,
				piece = piece,
			})
		end
	end
	if #placements < #MeshLayout.Pieces then
		warn(("[AOT Gear] The imported v4 gear has %d of its %d meshes; check that Merge Meshes was off."):format(#placements, #MeshLayout.Pieces))
	end
	meshPlacementCache[template] = placements
	return placements
end

local function buildMeshGearV4(character: Model, placements: { MeshPlacement }, gear: Folder): number
	local placed = 0
	for _, placement in ipairs(placements) do
		local body = bodyPart(character, placement.body)
		if body then
			local piece = placement.piece
			local p = placement.source:Clone()
			for _, child in ipairs(p:GetChildren()) do
				if child:IsA("JointInstance") or child:IsA("WeldConstraint") then
					child:Destroy()
				end
			end
			local offset = CFrame.new(scaledOffset(body, placement.offset.Position, MeshLayout.MannequinSizes))
				* placement.offset.Rotation
			p.Name = piece.Name
			p.Size = placement.size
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
			p.Reflectance = piece.Reflectance or 0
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

-- Block gear: plain Parts laid out by AOT_BlockGearLayout (generated by
-- blender/odm/block_gear_v3.py, which also renders it for review).
local function buildBlockGear(character: Model, gear: Folder, harnessOnly: boolean?): number
	local placed = 0
	for _, piece in ipairs(BlockLayout.Pieces) do
		local body = bodyPart(character, piece.BodyPart)
		if body and (piece.Harness or not harnessOnly) then
			local reference = BlockLayout.MannequinSizes[body.Name]
			local size = piece.Size
			if piece.Fit and reference then
				local function ratio(real: number, ref: number): number
					return math.clamp(real / ref, 0.7, 1.5)
				end
				size = size * Vector3.new(ratio(body.Size.X, reference.X), ratio(body.Size.Y, reference.Y), ratio(body.Size.Z, reference.Z))
			end
			local offset = CFrame.new(scaledOffset(body, piece.Offset, BlockLayout.MannequinSizes))
				* CFrame.Angles(piece.Rotation.X, piece.Rotation.Y, piece.Rotation.Z)
			local ok, material = pcall(function()
				return (Enum.Material :: any)[piece.Material]
			end)
			local shape = (Enum.PartType :: any)[piece.Shape] or Enum.PartType.Block
			local partMaterial = Enum.Material.SmoothPlastic
			if ok and material then
				partMaterial = material
			end
			local p = weldPart(gear, body, piece.Name, size, offset, piece.Color, partMaterial, shape)
			p.Reflectance = piece.Reflectance or 0
			if piece.Blade then
				p:SetAttribute("AOT_GearBlade", true)
			end
			placed += 1
		end
	end
	return placed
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

	-- Cables leave from the front of the hip launchers.
	cableOrigin(lowerTorso, ODMConfig.LeftCableAttachment, Vector3.new(-(halfWidth + 0.18), 0.05, -0.35))
	cableOrigin(lowerTorso, ODMConfig.RightCableAttachment, Vector3.new(halfWidth + 0.18, 0.05, -0.35))

	-- Gas exhaust nozzles under the back unit: AOT_VFXClient blows the gas
	-- out of these, along each attachment's look direction.
	local function gasNozzles(layout: any)
		for _, nozzle in ipairs(layout.GasNozzles) do
			local attachment = lowerTorso:FindFirstChild(nozzle.Name) or Instance.new("Attachment")
			attachment.Name = nozzle.Name
			local position = scaledOffset(lowerTorso, nozzle.Position, layout.MannequinSizes)
			attachment.CFrame = CFrame.lookAt(position, position + nozzle.Direction)
			attachment.Parent = lowerTorso
		end
	end
	gasNozzles(BlockLayout)

	local gear = folder(character, GEAR_FOLDER)

	-- Imported v4 mesh gear first, with the block harness.
	local v4 = meshGearV4Template()
	local placements = v4 and meshGearV4Placements(v4)
	if placements and #placements > 0 then
		if buildMeshGearV4(character, placements, gear) > 0 then
			buildBlockGear(character, gear, true)
			cableOrigin(lowerTorso, ODMConfig.LeftCableAttachment, scaledOffset(lowerTorso, MeshLayout.LeftCableOrigin, MeshLayout.MannequinSizes))
			cableOrigin(lowerTorso, ODMConfig.RightCableAttachment, scaledOffset(lowerTorso, MeshLayout.RightCableOrigin, MeshLayout.MannequinSizes))
			gasNozzles(MeshLayout)
			gear.Parent = character
			Builder.WatchBlades(character, gear)
			return
		end
	end

	-- Older imported Blender gear (v2) next; the block gear below is the fallback.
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

	-- Block gear from plain Parts; its launchers sit in front of the hips.
	buildBlockGear(character, gear)
	cableOrigin(lowerTorso, ODMConfig.LeftCableAttachment, scaledOffset(lowerTorso, BlockLayout.LeftCableOrigin, BlockLayout.MannequinSizes))
	cableOrigin(lowerTorso, ODMConfig.RightCableAttachment, scaledOffset(lowerTorso, BlockLayout.RightCableOrigin, BlockLayout.MannequinSizes))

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
