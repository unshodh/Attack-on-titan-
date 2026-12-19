-- AOT District 01 builder: the first playable map, built from Parts.
-- ModuleScript: ServerScriptService/AOT_DistrictBuilder
--
-- Builder.Build() creates Workspace/AOT_World/Districts/District_01 (or
-- returns it if it already exists). Run it once from the Studio Command Bar
-- to bake the map into the place for editing:
--     require(game.ServerScriptService.AOT_DistrictBuilder).Build()
-- AOT_DistrictSetup also calls it at server start if the map is missing.
--
-- Layout (north = -Z):
--   * a square district enclosed by the Wall (100 studs high)
--   * the north (outer) gate is breached; Titans roam the field beyond it
--     and walk in through the breach
--   * players spawn on top of the south Wall, above the closed inner gate
--   * main avenue (N-S), cross street (E-W), central plaza, side streets and
--     a ring road inside the Wall; building blocks with narrow alleys
--   * supply stations: south Wall top, south avenue, plaza
--   * a training yard with dummies in the south-west block
-- This is blockout geometry. Swap in modular meshes per
-- docs/modular-wall-building-asset-specification.md as they are imported.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local Builder = {}

-- Layout constants (studs) ---------------------------------------------------------

local DISTRICT_NAME = "District_01"
local SEED = 1845 -- fixed seed: the same layout every build

local HALF = 320 -- district interior is [-HALF, HALF] on X and Z
local WALL_HEIGHT = 100
local WALL_THICKNESS = 24
local WALL_CENTER = HALF + WALL_THICKNESS / 2
local WALL_OUTER = HALF + WALL_THICKNESS

local GATE_WIDTH = 48
local BREACH_HEIGHT = 64 -- opening height in the north Wall

local FIELD_DEPTH = 320 -- open field north of the Wall

local AVENUE_WIDTH = 48 -- x = 0, north-south
local CROSS_WIDTH = 40 -- z = 0, east-west
local SIDE_STREET_WIDTH = 28 -- x = ±160 and z = ±160
local SIDE_STREET_AT = 160
local RING_ROAD_WIDTH = 24 -- just inside the Wall
local PLAZA_HALF = 60

local BUILDING_CELL = 40 -- buildings sit on this sub-grid inside each block
local ALLEY = 8 -- gap between neighbouring buildings
local MIN_BUILDING_HEIGHT = 24
local MAX_BUILDING_HEIGHT = 56

local SUPPLY_TAG = "AOT_SupplyStation"
local TITAN_SPAWN_TAG = "AOT_TitanSpawn"
local DUMMY_SPAWN_TAG = "AOT_DummySpawn"

-- Palette, after the Blender district blockout materials.
local COLORS = {
	wall = Color3.fromRGB(150, 140, 118), -- pale limestone
	wallCap = Color3.fromRGB(170, 160, 138),
	building = { Color3.fromRGB(196, 186, 162), Color3.fromRGB(181, 168, 140), Color3.fromRGB(205, 197, 178) },
	timber = Color3.fromRGB(72, 46, 28),
	roof = { Color3.fromRGB(128, 52, 34), Color3.fromRGB(110, 44, 30), Color3.fromRGB(96, 58, 44) },
	road = Color3.fromRGB(92, 88, 80), -- worn cobblestone
	plaza = Color3.fromRGB(120, 114, 100),
	ground = Color3.fromRGB(108, 100, 78),
	field = Color3.fromRGB(96, 120, 70),
	gateIron = Color3.fromRGB(38, 42, 44),
	rubble = Color3.fromRGB(132, 124, 106),
	crate = Color3.fromRGB(120, 86, 52),
	canister = Color3.fromRGB(150, 155, 160),
}

-- Helpers ---------------------------------------------------------------------

local function folder(parent: Instance, name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function part(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material, className: string?): BasePart
	local p = Instance.new(className or "Part") :: BasePart
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Invisible marker part for spawns (not hookable, no collision). Its top face
-- sits at `position`, because spawners place things on top of the part.
local function marker(parent: Instance, name: string, position: Vector3, tag: string, attributes: { [string]: any }?)
	local p = part(parent, name, Vector3.new(6, 1, 6), CFrame.new(position - Vector3.new(0, 0.5, 0)), Color3.new(1, 0, 0), Enum.Material.SmoothPlastic)
	p.Transparency = 1
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	for key, value in pairs(attributes or {}) do
		p:SetAttribute(key, value)
	end
	CollectionService:AddTag(p, tag)
	return p
end

local function rangesOverlap(aMin: number, aMax: number, bMin: number, bMax: number): boolean
	return aMin < bMax and bMin < aMax
end

-- Ground and streets ------------------------------------------------------------

local function buildGround(root: Instance)
	local ground = folder(root, "Ground")
	local fieldSouth = -WALL_OUTER
	local fieldNorth = fieldSouth - FIELD_DEPTH

	-- District floor (inside and under the Wall).
	part(ground, "DistrictFloor", Vector3.new(WALL_OUTER * 2, 4, WALL_OUTER * 2), CFrame.new(0, -2, 0), COLORS.ground, Enum.Material.Ground)
	-- Open field north of the Wall where Titans roam.
	local fieldLength = fieldSouth - fieldNorth
	part(ground, "OuterField", Vector3.new(WALL_OUTER * 2, 4, fieldLength), CFrame.new(0, -2, (fieldSouth + fieldNorth) / 2), COLORS.field, Enum.Material.Grass)

	-- Invisible boundary around the field so nothing walks off the map.
	-- CanQuery = false: hooks pass straight through them.
	local function barrier(name: string, size: Vector3, position: Vector3)
		local b = part(ground, name, size, CFrame.new(position), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
		b.Transparency = 1
		b.CanQuery = false
	end
	local barrierHeight = 200
	barrier("FieldBarrierNorth", Vector3.new(WALL_OUTER * 2, barrierHeight, 4), Vector3.new(0, barrierHeight / 2, fieldNorth - 2))
	barrier("FieldBarrierWest", Vector3.new(4, barrierHeight, fieldLength), Vector3.new(-WALL_OUTER - 2, barrierHeight / 2, (fieldSouth + fieldNorth) / 2))
	barrier("FieldBarrierEast", Vector3.new(4, barrierHeight, fieldLength), Vector3.new(WALL_OUTER + 2, barrierHeight / 2, (fieldSouth + fieldNorth) / 2))

	-- Streets are flush, non-colliding overlays so they never trip anyone.
	local streets = folder(root, "Streets")
	local function street(name: string, size: Vector2, center: Vector2, color: Color3?)
		local s = part(streets, name, Vector3.new(size.X, 0.2, size.Y), CFrame.new(center.X, 0.1, center.Y), color or COLORS.road, Enum.Material.Cobblestone)
		s.CanCollide = false
		s.CanQuery = false
	end
	local full = HALF * 2
	street("MainAvenue", Vector2.new(AVENUE_WIDTH, full), Vector2.new(0, 0))
	street("CrossStreet", Vector2.new(full, CROSS_WIDTH), Vector2.new(0, 0))
	for _, offset in ipairs({ -SIDE_STREET_AT, SIDE_STREET_AT }) do
		street("SideStreetNS_" .. offset, Vector2.new(SIDE_STREET_WIDTH, full), Vector2.new(offset, 0))
		street("SideStreetEW_" .. offset, Vector2.new(full, SIDE_STREET_WIDTH), Vector2.new(0, offset))
	end
	local ringCenter = HALF - RING_ROAD_WIDTH / 2
	street("RingNorth", Vector2.new(full, RING_ROAD_WIDTH), Vector2.new(0, -ringCenter))
	street("RingSouth", Vector2.new(full, RING_ROAD_WIDTH), Vector2.new(0, ringCenter))
	street("RingWest", Vector2.new(RING_ROAD_WIDTH, full), Vector2.new(-ringCenter, 0))
	street("RingEast", Vector2.new(RING_ROAD_WIDTH, full), Vector2.new(ringCenter, 0))
	street("Plaza", Vector2.new(PLAZA_HALF * 2, PLAZA_HALF * 2), Vector2.new(0, 0), COLORS.plaza)
	-- Road through the breach into the field.
	street("BreachRoad", Vector2.new(GATE_WIDTH, WALL_THICKNESS + 60), Vector2.new(0, -WALL_CENTER - 30))
end

-- The Wall ---------------------------------------------------------------------

local function buildWall(root: Instance, rng: Random)
	local walls = folder(root, "Walls")

	-- One straight wall run along X (north/south sides) or Z (east/west),
	-- from a to b, with a cap and an outer parapet.
	local function wallRun(name: string, alongX: boolean, fixed: number, a: number, b: number, outward: number, baseY: number?, height: number?)
		local h = height or WALL_HEIGHT
		local y0 = baseY or 0
		local length = b - a
		local mid = (a + b) / 2
		local size = alongX and Vector3.new(length, h, WALL_THICKNESS) or Vector3.new(WALL_THICKNESS, h, length)
		local center = alongX and Vector3.new(mid, y0 + h / 2, fixed) or Vector3.new(fixed, y0 + h / 2, mid)
		part(walls, name, size, CFrame.new(center), COLORS.wall, Enum.Material.Slate)

		if y0 + h >= WALL_HEIGHT then
			-- Wall-walk cap and outer parapet on top.
			local capSize = alongX and Vector3.new(length, 1, WALL_THICKNESS + 2) or Vector3.new(WALL_THICKNESS + 2, 1, length)
			local capCenter = alongX and Vector3.new(mid, WALL_HEIGHT + 0.5, fixed) or Vector3.new(fixed, WALL_HEIGHT + 0.5, mid)
			part(walls, name .. "_Cap", capSize, CFrame.new(capCenter), COLORS.wallCap, Enum.Material.Concrete)

			local parapetOffset = outward * (WALL_THICKNESS / 2 - 1)
			local parapetSize = alongX and Vector3.new(length, 4, 2) or Vector3.new(2, 4, length)
			local parapetCenter = alongX and Vector3.new(mid, WALL_HEIGHT + 3, fixed + parapetOffset)
				or Vector3.new(fixed + parapetOffset, WALL_HEIGHT + 3, mid)
			part(walls, name .. "_Parapet", parapetSize, CFrame.new(parapetCenter), COLORS.wallCap, Enum.Material.Concrete)
		end
	end

	local halfGate = GATE_WIDTH / 2
	-- North: breached outer gate. Two runs plus a lintel over the opening.
	wallRun("NorthWall_West", true, -WALL_CENTER, -WALL_OUTER, -halfGate, -1)
	wallRun("NorthWall_East", true, -WALL_CENTER, halfGate, WALL_OUTER, -1)
	wallRun("NorthWall_Lintel", true, -WALL_CENTER, -halfGate, halfGate, -1, BREACH_HEIGHT, WALL_HEIGHT - BREACH_HEIGHT)
	-- South: closed inner gate (solid wall with an iron gate face).
	wallRun("SouthWall", true, WALL_CENTER, -WALL_OUTER, WALL_OUTER, 1)
	part(walls, "SouthGate_Iron", Vector3.new(GATE_WIDTH, BREACH_HEIGHT, 1), CFrame.new(0, BREACH_HEIGHT / 2, HALF - 0.4), COLORS.gateIron, Enum.Material.DiamondPlate)
	-- East and west, between the north and south runs.
	wallRun("WestWall", false, -WALL_CENTER, -HALF, HALF, -1)
	wallRun("EastWall", false, WALL_CENTER, -HALF, HALF, 1)

	-- Corner towers.
	for _, x in ipairs({ -WALL_CENTER, WALL_CENTER }) do
		for _, z in ipairs({ -WALL_CENTER, WALL_CENTER }) do
			part(walls, "Tower", Vector3.new(36, WALL_HEIGHT + 16, 36), CFrame.new(x, (WALL_HEIGHT + 16) / 2, z), COLORS.wallCap, Enum.Material.Slate)
		end
	end

	-- Rubble from the breach, kept to the sides so the gap stays passable.
	local rubble = folder(root, "Rubble")
	for i = 1, 14 do
		local side = i % 2 == 0 and 1 or -1
		local x = side * (halfGate + rng:NextNumber(-6, 26))
		local z = -WALL_CENTER + rng:NextNumber(-40, 40)
		if math.abs(x) < halfGate - 2 then
			x = side * (halfGate - 2)
		end
		local s = rng:NextNumber(5, 14)
		local chunk = part(
			rubble,
			"BreachRubble",
			Vector3.new(s, s * rng:NextNumber(0.5, 0.9), s * rng:NextNumber(0.7, 1.2)),
			CFrame.new(x, s * 0.3, z) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, math.pi), rng:NextNumber(-0.4, 0.4)),
			COLORS.rubble,
			Enum.Material.Slate
		)
		chunk.CanQuery = true
	end
end

-- Buildings --------------------------------------------------------------------

local function buildHouse(parent: Instance, rng: Random, center: Vector3, width: number, depth: number, height: number)
	local model = Instance.new("Model")
	model.Name = "AOT_Building_Blockout"
	model.Parent = parent

	local wallColor = COLORS.building[rng:NextInteger(1, #COLORS.building)]
	local body = part(model, "Body", Vector3.new(width, height, depth), CFrame.new(center + Vector3.new(0, height / 2, 0)), wallColor, Enum.Material.Brick)
	model.PrimaryPart = body

	-- Timber band at the first floor line.
	local bandY = math.min(14, height * 0.45)
	part(model, "TimberBand", Vector3.new(width + 0.6, 1.4, depth + 0.6), CFrame.new(center + Vector3.new(0, bandY, 0)), COLORS.timber, Enum.Material.WoodPlanks)

	local roofColor = COLORS.roof[rng:NextInteger(1, #COLORS.roof)]
	if rng:NextNumber() < 0.6 then
		-- Gable roof: two wedges meeting at a ridge along the longer side.
		local ridgeAlongX = width >= depth
		local span = ridgeAlongX and depth or width
		local length = ridgeAlongX and width or depth
		local roofHeight = span * 0.45
		local top = height + roofHeight / 2
		for _, side in ipairs({ -1, 1 }) do
			local offset = side * span / 4
			-- A wedge is tallest at its +Z face; turn each half so that face
			-- points at the ridge.
			local yaw
			if ridgeAlongX then
				yaw = side < 0 and 0 or math.pi
			else
				-- Yaw +90° turns local +Z to world +X.
				yaw = side < 0 and math.pi / 2 or -math.pi / 2
			end
			local position = ridgeAlongX and Vector3.new(0, top, offset) or Vector3.new(offset, top, 0)
			part(model, "Roof", Vector3.new(length + 1, roofHeight, span / 2 + 0.5), CFrame.new(center + position) * CFrame.Angles(0, yaw, 0), roofColor, Enum.Material.Slate, "WedgePart")
		end
	else
		-- Flat roof with a low parapet lip: good landing spots.
		part(model, "RoofSlab", Vector3.new(width + 1, 1, depth + 1), CFrame.new(center + Vector3.new(0, height + 0.5, 0)), roofColor, Enum.Material.Slate)
	end

	if rng:NextNumber() < 0.35 then
		part(model, "Chimney", Vector3.new(3, 8, 3), CFrame.new(center + Vector3.new(width * 0.3, height + 4, depth * 0.25)), COLORS.timber, Enum.Material.Brick)
	end
end

-- Axis-aligned areas kept free of buildings.
local function isReserved(xMin: number, xMax: number, zMin: number, zMax: number): boolean
	local reserved = {
		{ -PLAZA_HALF, PLAZA_HALF, -PLAZA_HALF, PLAZA_HALF }, -- plaza
		{ -HALF + RING_ROAD_WIDTH, -SIDE_STREET_AT - SIDE_STREET_WIDTH / 2, SIDE_STREET_AT + SIDE_STREET_WIDTH / 2, HALF - RING_ROAD_WIDTH }, -- training yard (SW block)
	}
	for _, r in ipairs(reserved) do
		if rangesOverlap(xMin, xMax, r[1], r[2]) and rangesOverlap(zMin, zMax, r[3], r[4]) then
			return true
		end
	end
	return false
end

-- Street-bounded block edges along one axis.
local function blockSpans(centerStreetWidth: number): { { number } }
	local inner = HALF - RING_ROAD_WIDTH
	local sideMin = SIDE_STREET_AT - SIDE_STREET_WIDTH / 2
	local sideMax = SIDE_STREET_AT + SIDE_STREET_WIDTH / 2
	local center = centerStreetWidth / 2
	return {
		{ -inner, -sideMax },
		{ -sideMin, -center },
		{ center, sideMin },
		{ sideMax, inner },
	}
end

local function buildBlocks(root: Instance, rng: Random)
	local buildings = folder(root, "Buildings")
	local spansX = blockSpans(AVENUE_WIDTH)
	local spansZ = blockSpans(CROSS_WIDTH)

	for _, spanX in ipairs(spansX) do
		for _, spanZ in ipairs(spansZ) do
			local blockWidth = spanX[2] - spanX[1]
			local blockDepth = spanZ[2] - spanZ[1]
			local cellsX = math.max(1, math.floor((blockWidth + ALLEY) / BUILDING_CELL))
			local cellsZ = math.max(1, math.floor((blockDepth + ALLEY) / BUILDING_CELL))
			local cellW = (blockWidth + ALLEY) / cellsX
			local cellD = (blockDepth + ALLEY) / cellsZ

			for ix = 0, cellsX - 1 do
				for iz = 0, cellsZ - 1 do
					local xMin = spanX[1] + ix * cellW
					local zMin = spanZ[1] + iz * cellD
					local xMax = xMin + cellW - ALLEY
					local zMax = zMin + cellD - ALLEY
					if not isReserved(xMin, xMax, zMin, zMax) and rng:NextNumber() > 0.08 then
						local height = rng:NextInteger(MIN_BUILDING_HEIGHT, MAX_BUILDING_HEIGHT)
						local center = Vector3.new((xMin + xMax) / 2, 0, (zMin + zMax) / 2)
						buildHouse(buildings, rng, center, xMax - xMin, zMax - zMin, height)
					end
				end
			end
		end
	end
end

-- Gameplay markers and props ---------------------------------------------------------

local function supplyStation(parent: Instance, name: string, position: Vector3)
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent

	local base = part(model, "Wagon", Vector3.new(10, 2, 6), CFrame.new(position + Vector3.new(0, 1, 0)), COLORS.crate, Enum.Material.WoodPlanks)
	model.PrimaryPart = base
	for i, offset in ipairs({ Vector3.new(-3, 3.5, 0), Vector3.new(0.5, 3.5, 0) }) do
		part(model, "Crate" .. i, Vector3.new(3, 3, 3), CFrame.new(position + offset), COLORS.crate, Enum.Material.WoodPlanks)
	end
	for i, x in ipairs({ 3, 4.4 }) do
		part(model, "GasCanister" .. i, Vector3.new(4, 1.2, 1.2), CFrame.new(position + Vector3.new(x, 2.6, 0)) * CFrame.Angles(0, 0, math.pi / 2), COLORS.canister, Enum.Material.Metal, "Part").Shape = Enum.PartType.Cylinder
	end

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(120, 28)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 8, 0)
	billboard.MaxDistance = 250
	billboard.AlwaysOnTop = true
	billboard.Parent = base
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 16
	label.TextColor3 = Color3.fromRGB(255, 230, 150)
	label.TextStrokeTransparency = 0.4
	label.Text = "SUPPLY"
	label.Parent = billboard

	CollectionService:AddTag(model, SUPPLY_TAG)
	return model
end

local function buildGameplay(root: Instance)
	local gameplay = folder(root, "Gameplay")

	-- Player spawns on the south Wall walk.
	for i, x in ipairs({ -60, 0, 60 }) do
		local spawn = Instance.new("SpawnLocation")
		spawn.Name = "WallSpawn_" .. i
		spawn.Anchored = true
		spawn.Size = Vector3.new(10, 1, 10)
		spawn.CFrame = CFrame.new(x, WALL_HEIGHT + 1.5, WALL_CENTER) * CFrame.Angles(0, math.pi, 0) -- face north
		spawn.Neutral = true
		spawn.Duration = 0
		spawn.Color = COLORS.wallCap
		spawn.Material = Enum.Material.Concrete
		spawn.Parent = gameplay
	end

	supplyStation(gameplay, "Supply_WallSouth", Vector3.new(30, WALL_HEIGHT + 1, WALL_CENTER - 4))
	supplyStation(gameplay, "Supply_SouthAvenue", Vector3.new(-AVENUE_WIDTH / 2 + 7, 0, HALF - RING_ROAD_WIDTH - 20))
	supplyStation(gameplay, "Supply_Plaza", Vector3.new(0, 0, 0))

	-- Breach marker for the "Seal the Breach" mission: the repair zone sits
	-- just inside the gap; attributes describe the gap so it can be sealed.
	marker(gameplay, "Mission_Breach", Vector3.new(0, 0, -HALF + 12), "AOT_MissionBreach", {
		GapWidth = GATE_WIDTH,
		GapHeight = BREACH_HEIGHT,
		WallCenterZ = -WALL_CENTER,
		WallThickness = WALL_THICKNESS,
	})

	-- Titan spawns: three groups in the outer field, two already inside.
	local field = -WALL_OUTER - FIELD_DEPTH / 2
	marker(gameplay, "TitanSpawn_FieldWest", Vector3.new(-200, 0, field), TITAN_SPAWN_TAG, { TitanType = "Pure", MaxAlive = 2, WanderRadius = 110 })
	marker(gameplay, "TitanSpawn_FieldEast", Vector3.new(200, 0, field), TITAN_SPAWN_TAG, { TitanType = "Pure", MaxAlive = 2, WanderRadius = 110 })
	marker(gameplay, "TitanSpawn_FieldNorth", Vector3.new(0, 0, field - 80), TITAN_SPAWN_TAG, { TitanType = "Abnormal", MaxAlive = 1, WanderRadius = 70 })
	marker(gameplay, "TitanSpawn_BreachInside", Vector3.new(0, 0, -HALF + 70), TITAN_SPAWN_TAG, { TitanType = "Pure", MaxAlive = 1, WanderRadius = 50, RespawnSeconds = 25 })
	marker(gameplay, "TitanSpawn_EastRing", Vector3.new(HALF - RING_ROAD_WIDTH / 2, 0, -100), TITAN_SPAWN_TAG, { TitanType = "Random", MaxAlive = 1, WanderRadius = 40, RespawnSeconds = 30 })

	-- Training yard dummies (south-west block). They face north, so players
	-- arriving from the south Wall approach their napes from behind.
	local yardX = -(SIDE_STREET_AT + HALF) / 2
	local yardZ = (SIDE_STREET_AT + HALF) / 2
	for i, offset in ipairs({ Vector3.new(-30, 0, -25), Vector3.new(30, 0, -25), Vector3.new(-30, 0, 30), Vector3.new(30, 0, 30) }) do
		marker(gameplay, "DummySpawn_" .. i, Vector3.new(yardX, 0, yardZ) + offset, DUMMY_SPAWN_TAG)
	end
	-- Climbing posts in the yard so players can practise hook-and-cut runs.
	for i, offset in ipairs({ Vector3.new(0, 0, -55), Vector3.new(0, 0, 55) }) do
		part(gameplay, "YardPost_" .. i, Vector3.new(4, 50, 4), CFrame.new(Vector3.new(yardX, 25, yardZ) + offset), COLORS.timber, Enum.Material.WoodPlanks)
	end
end

local function setupLighting()
	Lighting.ClockTime = 15.5
	Lighting.Brightness = 2.5
	Lighting.OutdoorAmbient = Color3.fromRGB(128, 120, 110)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.4
	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		local atmosphere = Instance.new("Atmosphere")
		atmosphere.Density = 0.32
		atmosphere.Offset = 0.1
		atmosphere.Haze = 1.6
		atmosphere.Color = Color3.fromRGB(214, 200, 176)
		atmosphere.Decay = Color3.fromRGB(120, 105, 90)
		atmosphere.Parent = Lighting
	end
end

-- Public -----------------------------------------------------------------------

function Builder.Find(): Instance?
	local world = workspace:FindFirstChild("AOT_World")
	local districts = world and world:FindFirstChild("Districts")
	return districts and districts:FindFirstChild(DISTRICT_NAME)
end

function Builder.Build(): Instance
	local existing = Builder.Find()
	if existing then
		return existing
	end

	local rng = Random.new(SEED)
	-- Build detached, then parent once: faster, and tag listeners see the
	-- finished district.
	local district = Instance.new("Folder")
	district.Name = DISTRICT_NAME
	buildGround(district)
	buildWall(district, rng)
	buildBlocks(district, rng)
	buildGameplay(district)
	setupLighting()

	local world = workspace:FindFirstChild("AOT_World") or Instance.new("Folder")
	world.Name = "AOT_World"
	world.Parent = workspace
	local districts = world:FindFirstChild("Districts") or Instance.new("Folder")
	districts.Name = "Districts"
	districts.Parent = world
	district.Parent = districts
	return district
end

-- Removes the district so it can be rebuilt (e.g. after changing constants).
function Builder.Clear()
	local existing = Builder.Find()
	if existing then
		existing:Destroy()
	end
end

return Builder
