-- AOT mission objectives.
-- ModuleScript: ServerScriptService/AOT_Missions
-- Requires: ReplicatedStorage/AOT_Shared/AOT_MissionConfig
--
-- Each mission is a table of functions that AOT_MissionService calls:
--   Start(ctx) -> goal | nil      set up; nil means "can't run on this map"
--   Update(ctx, dt) -> status?    advance ctx.progress; optional status text
--   OnTitanKilled(ctx, killer, titan)   optional
--   Cleanup(ctx)                  remove anything the mission created
-- ctx = { def = <config entry>, playerCount, progress, goal, data = {} }
-- The service declares success when ctx.progress >= ctx.goal.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage:WaitForChild("AOT_Shared"):WaitForChild("AOT_MissionConfig"))

local TITAN_TAG = "AOT_Titan"
local DEAD_ATTRIBUTE = "AOT_Dead"
local DUMMY_ATTRIBUTE = "AOT_TrainingDummy"
local GRABBED_ATTRIBUTE = "AOT_Grabbed"

local Missions = {}

-- Shared helpers ------------------------------------------------------------------

-- Credits one player with a progress event (XP and stats in
-- AOT_ProgressionService). Silent when that service isn't installed.
local function creditPlayer(player: Player, kind: string)
	local events = ServerStorage:FindFirstChild("AOT_ServerEvents")
	local event = events and events:FindFirstChild("ProgressEvent")
	if event then
		event:Fire(player, kind)
	end
end

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- Living player roots that can act (alive, not held by a titan).
local function activePlayerRoots(): { [Player]: BasePart }
	local roots = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if humanoid and humanoid.Health > 0 and root and not character:GetAttribute(GRABBED_ATTRIBUTE) then
			roots[player] = root
		end
	end
	return roots
end

local function isRealTitan(titan: Instance): boolean
	return titan:IsA("Model") and titan:GetAttribute(DUMMY_ATTRIBUTE) ~= true
end

local function livingTitanRoots(): { BasePart }
	local roots = {}
	for _, titan in ipairs(CollectionService:GetTagged(TITAN_TAG)) do
		if isRealTitan(titan) and titan:IsDescendantOf(workspace) and titan:GetAttribute(DEAD_ATTRIBUTE) ~= true then
			local root = titan:FindFirstChild("HumanoidRootPart")
			if root then
				table.insert(roots, root)
			end
		end
	end
	return roots
end

-- Extermination ---------------------------------------------------------------------

Missions.Extermination = {
	Start = function(ctx)
		local def = ctx.def
		return def.BaseGoal + def.GoalPerExtraPlayer * math.max(0, ctx.playerCount - 1)
	end,
	OnTitanKilled = function(ctx, _killer, titan)
		if isRealTitan(titan) then
			ctx.progress += 1
		end
	end,
	Update = function(ctx)
		return ("%d titans left to kill"):format(math.max(0, ctx.goal - ctx.progress))
	end,
	Cleanup = function() end,
}

-- Seal the Breach ---------------------------------------------------------------------

local ZONE_COLORS = {
	repairing = Color3.fromRGB(80, 160, 255),
	blocked = Color3.fromRGB(230, 70, 60),
	idle = Color3.fromRGB(170, 170, 170),
}

local function findBreachMarker(): BasePart?
	for _, marker in ipairs(CollectionService:GetTagged(Config.BreachTag)) do
		if marker:IsA("BasePart") and marker:IsDescendantOf(workspace) then
			return marker
		end
	end
	return nil
end

Missions.SealBreach = {
	Start = function(ctx)
		local marker = findBreachMarker()
		if not marker then
			return nil
		end
		local def = ctx.def
		local ground = marker.Position + Vector3.new(0, marker.Size.Y / 2, 0)

		-- Flat glowing disc marking the defend zone (Cylinder axis is X, so
		-- roll it upright).
		local zone = Instance.new("Part")
		zone.Name = "AOT_BreachRepairZone"
		zone.Shape = Enum.PartType.Cylinder
		zone.Size = Vector3.new(0.4, def.DefendRadius * 2, def.DefendRadius * 2)
		zone.CFrame = CFrame.new(ground + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		zone.Anchored = true
		zone.CanCollide = false
		zone.CanQuery = false
		zone.CanTouch = false
		zone.Material = Enum.Material.Neon
		zone.Transparency = 0.75
		zone.Color = ZONE_COLORS.idle
		zone.Parent = workspace

		ctx.data.marker = marker
		ctx.data.center = ground
		ctx.data.zone = zone
		return 100
	end,

	Update = function(ctx, dt)
		local def, data = ctx.def, ctx.data
		local defenders = 0
		for _, root in pairs(activePlayerRoots()) do
			if flatDistance(root.Position, data.center) <= def.DefendRadius then
				defenders += 1
			end
		end
		local blocked = false
		for _, root in ipairs(livingTitanRoots()) do
			if flatDistance(root.Position, data.center) <= def.BlockRadius then
				blocked = true
				break
			end
		end

		local status
		if defenders == 0 then
			data.zone.Color = ZONE_COLORS.idle
			status = "Nobody is guarding the engineers"
		elseif blocked then
			data.zone.Color = ZONE_COLORS.blocked
			status = "Titans at the breach! Repairs stopped"
		else
			data.zone.Color = ZONE_COLORS.repairing
			local rate = def.RepairPercentPerSecond * (1 + def.RepairBonusPerExtraDefender * (defenders - 1))
			ctx.progress = math.min(ctx.goal, ctx.progress + rate * dt)
			status = ("Repairing: %d defender%s"):format(defenders, defenders == 1 and "" or "s")
		end

		-- Sealed: fill the gap so titans outside can no longer get in.
		if ctx.progress >= ctx.goal and not data.seal then
			local marker = data.marker
			local seal = Instance.new("Part")
			seal.Name = "AOT_BreachSeal"
			seal.Anchored = true
			seal.Material = Enum.Material.Slate
			seal.Color = Color3.fromRGB(120, 112, 96)
			seal.Size = Vector3.new(marker:GetAttribute("GapWidth") or 48, marker:GetAttribute("GapHeight") or 64, marker:GetAttribute("WallThickness") or 24)
			seal.CFrame = CFrame.new(marker.Position.X, seal.Size.Y / 2, marker:GetAttribute("WallCenterZ") or marker.Position.Z)
			seal.Parent = workspace
			data.seal = seal
			status = "The breach is sealed!"
		end
		return status
	end,

	Cleanup = function(ctx)
		for _, key in ipairs({ "zone", "seal" }) do
			if ctx.data[key] then
				ctx.data[key]:Destroy()
				ctx.data[key] = nil
			end
		end
	end,
}

-- Rooftop Rescue -------------------------------------------------------------------

local function flatRoofs(): { BasePart }
	local roofs = {}
	local world = workspace:FindFirstChild("AOT_World")
	local districts = world and world:FindFirstChild("Districts")
	if not districts then
		return roofs
	end
	for _, district in ipairs(districts:GetChildren()) do
		local buildings = district:FindFirstChild("Buildings")
		for _, building in ipairs(buildings and buildings:GetChildren() or {}) do
			local slab = building:FindFirstChild("RoofSlab")
			if slab and slab:IsA("BasePart") then
				table.insert(roofs, slab)
			end
		end
	end
	return roofs
end

local function spawnPositions(): { Vector3 }
	local positions = {}
	for _, descendant in ipairs(workspace:GetDescendants()) do
		if descendant:IsA("SpawnLocation") then
			table.insert(positions, descendant.Position)
		end
	end
	return positions
end

local function makeSoldier(roof: BasePart): Model
	local top = roof.Position + Vector3.new(0, roof.Size.Y / 2, 0)
	local model = Instance.new("Model")
	model.Name = "AOT_StrandedSoldier"

	local function piece(name: string, size: Vector3, offsetY: number, color: Color3): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = CFrame.new(top + Vector3.new(0, offsetY, 0))
		p.Anchored = true
		p.CanCollide = false
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.Parent = model
		return p
	end
	local body = piece("Body", Vector3.new(2, 3.2, 1.2), 1.6, Color3.fromRGB(46, 74, 52)) -- green cloak
	local head = piece("Head", Vector3.new(1.4, 1.4, 1.4), 3.9, Color3.fromRGB(214, 176, 150))
	model.PrimaryPart = body

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(90, 26)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = 1500
	billboard.Parent = head
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextSize = 18
	label.TextColor3 = Color3.fromRGB(120, 255, 140)
	label.TextStrokeTransparency = 0.3
	label.Text = "HELP!"
	label.Parent = billboard

	-- Green signal-flare smoke so soldiers can be spotted across the district.
	local smoke = Instance.new("ParticleEmitter")
	smoke.Color = ColorSequence.new(Color3.fromRGB(90, 220, 110))
	smoke.Size = NumberSequence.new(2, 6)
	smoke.Transparency = NumberSequence.new(0.3, 1)
	smoke.Lifetime = NumberRange.new(3, 4)
	smoke.Speed = NumberRange.new(12, 16)
	smoke.SpreadAngle = Vector2.new(6, 6)
	smoke.EmissionDirection = Enum.NormalId.Top
	smoke.Rate = 12
	smoke.Parent = head

	model.Parent = workspace
	return model
end

Missions.Rescue = {
	Start = function(ctx)
		local def = ctx.def
		local spawns = spawnPositions()
		local candidates = {}
		for _, roof in ipairs(flatRoofs()) do
			local farEnough = true
			for _, spawnPosition in ipairs(spawns) do
				if flatDistance(roof.Position, spawnPosition) < def.MinDistanceFromSpawn then
					farEnough = false
					break
				end
			end
			if farEnough then
				table.insert(candidates, roof)
			end
		end
		if #candidates == 0 then
			return nil
		end

		local goal = def.BaseGoal + def.GoalPerTwoExtraPlayers * math.floor(math.max(0, ctx.playerCount - 1) / 2)
		goal = math.min(goal, def.MaxGoal, #candidates)

		local soldiers = {}
		for _ = 1, goal do
			local roof = table.remove(candidates, math.random(1, #candidates))
			table.insert(soldiers, makeSoldier(roof))
		end
		ctx.data.soldiers = soldiers
		return goal
	end,

	Update = function(ctx)
		local roots = activePlayerRoots()
		local soldiers = ctx.data.soldiers
		for index = #soldiers, 1, -1 do
			local soldier = soldiers[index]
			local position = soldier:GetPivot().Position
			for player, root in pairs(roots) do
				if (root.Position - position).Magnitude <= ctx.def.RescueRadius then
					soldier:Destroy()
					table.remove(soldiers, index)
					ctx.progress += 1
					creditPlayer(player, "SoldierRescued")
					break
				end
			end
		end
		return ("%d soldier%s still stranded"):format(#soldiers, #soldiers == 1 and "" or "s")
	end,

	Cleanup = function(ctx)
		for _, soldier in ipairs(ctx.data.soldiers or {}) do
			soldier:Destroy()
		end
		ctx.data.soldiers = {}
	end,
}

return Missions
