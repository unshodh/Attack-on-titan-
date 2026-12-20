-- AOT ODM movement server.
-- Script: ServerScriptService/AOT_ODMMovementServer
-- Requires: ReplicatedStorage/AOT_Shared/AOT_ODMConfig, AOT_ODMPhysics
--
-- Server responsibilities:
--   * validates every hook request (range, cooldown, gas, gear) and casts its
--     own ray from the character: the hook catches the first thing on that line
--   * flies every hook out visibly; a miss flies to full range and winds back
--   * owns the hook anchors and cables, so every player sees them
--   * owns gas: drains it while hooked/boosting, regenerates it on the ground
--   * warns (never kicks) about sustained impossible speeds
-- The client owns its own character physics (standard Roblox network
-- ownership) and applies the swing/reel forces for responsive movement.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local shared = ReplicatedStorage:WaitForChild("AOT_Shared")
local Config = require(shared:WaitForChild("AOT_ODMConfig"))
local Physics = require(shared:WaitForChild("AOT_ODMPhysics"))
local SupplyStations = require(shared:WaitForChild("AOT_SupplyStations"))

-- Remotes ---------------------------------------------------------------------

local remotes = ReplicatedStorage:FindFirstChild(Config.RemotesFolderName)
if not remotes then
	remotes = Instance.new("Folder")
	remotes.Name = Config.RemotesFolderName
	remotes.Parent = ReplicatedStorage
end

local function getRemote(name: string): RemoteEvent
	local remote = remotes:FindFirstChild(name)
	if not remote then
		remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = remotes
	end
	return remote
end

local fireHookRemote = getRemote(Config.FireHookRemote)
local releaseHookRemote = getRemote(Config.ReleaseHookRemote)
local boostRemote = getRemote(Config.BoostRemote)

-- Per-player state ------------------------------------------------------------

type SideState = {
	anchorValue: ObjectValue,
	anchor: Attachment?,
	beam: Beam?,
	anchorConnection: RBXScriptConnection?,
	lastFire: number,
	requestId: number, -- bumped on release so in-flight hooks are cancelled
	flight: Flight?, -- the hook while it flies out (or winds back after a miss)
}

type Flight = {
	anchor: Attachment,
	beam: Beam?,
	connection: RBXScriptConnection?,
}

type PlayerState = {
	character: Model,
	humanoid: Humanoid,
	root: BasePart,
	sides: { [string]: SideState },
	boosting: boolean,
	gas: number,
	publishedGas: number,
	maxGas: number, -- MaxGas × the player's rank perk, fixed for this life
	overSpeedTime: number,
	lastSpeedWarn: number,
}

local states: { [Player]: PlayerState } = {}

local function isValidSide(side: any): boolean
	return side == "Left" or side == "Right"
end

local function isFiniteVector(value: any): boolean
	if typeof(value) ~= "Vector3" then
		return false
	end
	for _, component in ipairs({ value.X, value.Y, value.Z }) do
		if component ~= component or math.abs(component) == math.huge then
			return false
		end
	end
	return true
end

local function hasNoHookTag(instance: Instance): boolean
	local current: Instance? = instance
	while current and current ~= workspace do
		if CollectionService:HasTag(current, Config.NoHookTag) then
			return true
		end
		current = current.Parent
	end
	return false
end

local function isAlive(state: PlayerState): boolean
	return state.humanoid.Health > 0 and state.character.Parent ~= nil
end

local function hasRequiredGear(state: PlayerState): boolean
	if not Config.RequireEquippedGear then
		return true
	end
	local gear = state.character:FindFirstChild(Config.RequiredGearAccessoryName)
	return gear ~= nil and gear:IsA("Accessory")
end

-- Gas changes every frame; only replicate it in half-unit steps (and always at
-- empty/full) to keep network traffic low.
local function setGas(state: PlayerState, gas: number)
	state.gas = math.clamp(gas, 0, state.maxGas)
	local atLimit = state.gas == 0 or state.gas == state.maxGas
	if math.abs(state.gas - state.publishedGas) >= 0.5 or (atLimit and state.gas ~= state.publishedGas) then
		state.publishedGas = state.gas
		state.character:SetAttribute(Config.GasAttribute, state.gas)
	end
end

local function stopFlight(sideState: SideState)
	local flight = sideState.flight
	if not flight then
		return
	end
	sideState.flight = nil
	if flight.connection then
		flight.connection:Disconnect()
	end
	if flight.beam then
		flight.beam:Destroy()
	end
	flight.anchor:Destroy()
end

local function releaseSide(state: PlayerState, side: string)
	local sideState = state.sides[side]
	sideState.requestId += 1
	stopFlight(sideState)
	if sideState.anchorConnection then
		sideState.anchorConnection:Disconnect()
		sideState.anchorConnection = nil
	end
	if sideState.beam then
		sideState.beam:Destroy()
		sideState.beam = nil
	end
	if sideState.anchor then
		sideState.anchor:Destroy()
		sideState.anchor = nil
	end
	sideState.anchorValue.Value = nil
end

local function releaseAll(state: PlayerState)
	for _, side in ipairs(Config.Sides) do
		releaseSide(state, side)
	end
	state.boosting = false
end

local function attachedHookCount(state: PlayerState): number
	local count = 0
	for _, side in ipairs(Config.Sides) do
		if state.sides[side].anchor then
			count += 1
		end
	end
	return count
end

local function characterExclusionList(): { Instance }
	local list = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	return list
end

local function createCable(state: PlayerState, side: string, anchor: Attachment): Beam?
	local bodyPartName = side == "Left" and Config.LeftCableBodyPart or Config.RightCableBodyPart
	local attachmentName = side == "Left" and Config.LeftCableAttachment or Config.RightCableAttachment
	local bodyPart = state.character:FindFirstChild(bodyPartName)
	local handAttachment = bodyPart and bodyPart:FindFirstChild(attachmentName)
	if not handAttachment or not handAttachment:IsA("Attachment") then
		-- No hip launcher (no AOT_CharacterService gear): fall back to the hand.
		local hand = state.character:FindFirstChild(side .. "Hand")
		handAttachment = hand and hand:FindFirstChild(side .. "GripAttachment")
	end
	if not handAttachment or not handAttachment:IsA("Attachment") then
		warn(("[AOT ODM] %s has no %s.%s; cable not drawn."):format(state.character.Name, bodyPartName, attachmentName))
		return nil
	end

	local beam = Instance.new("Beam")
	beam.Name = "ODM_Cable_" .. side
	beam.Attachment0 = handAttachment
	beam.Attachment1 = anchor
	beam.Width0 = Config.CableWidth
	beam.Width1 = Config.CableWidth
	beam.Color = ColorSequence.new(Config.CableColor)
	beam.FaceCamera = true
	beam.Segments = 1
	beam.LightInfluence = 1
	beam.Parent = state.character
	return beam
end

local function debugReject(player: Player, reason: string)
	if Config.DebugHookRejections and RunService:IsStudio() then
		print(("[AOT ODM] %s's hook was refused: %s"):format(player.Name, reason))
	end
end

-- Turns a flown-out hook into an attached anchor on the part it hit.
local function attachHook(state: PlayerState, side: string, anchor: Attachment, beam: Beam?, hitPart: BasePart, hitPosition: Vector3)
	local sideState = state.sides[side]
	if hitPart:IsA("Terrain") then
		anchor.WorldPosition = hitPosition
	else
		-- Parenting to the hit part makes the hook follow moving targets
		-- such as Titans.
		anchor.Parent = hitPart
		anchor.Position = hitPart.CFrame:PointToObjectSpace(hitPosition)
	end

	sideState.anchor = anchor
	sideState.beam = beam
	sideState.anchorValue.Value = anchor

	-- If the hooked part is destroyed (building collapse, dead Titan), let go.
	sideState.anchorConnection = anchor.AncestryChanged:Connect(function(_, parent)
		if parent == nil and sideState.anchor == anchor then
			sideState.anchor = nil
			releaseSide(state, side)
		end
	end)
end

local function onFireHook(player: Player, side: any, target: any)
	local state = states[player]
	if not state then
		debugReject(player, "no ODM state. Is the character R15, and has it finished spawning?")
		return
	end
	if not isValidSide(side) or not isFiniteVector(target) or not isAlive(state) then
		return
	end
	if not hasRequiredGear(state) then
		debugReject(player, "RequireEquippedGear is on, and the character has no " .. Config.RequiredGearAccessoryName)
		return
	end
	if state.gas <= 0 then
		debugReject(player, "out of gas (refill at a SUPPLY wagon)")
		return
	end
	if state.character:GetAttribute(Config.GrabbedAttribute) then
		return
	end

	local sideState = state.sides[side]
	local now = os.clock()
	if now - sideState.lastFire < Config.HookCooldown then
		return
	end
	sideState.lastFire = now

	local origin = state.root.Position
	local offset = target - origin
	local distance = offset.Magnitude
	if distance < Config.MinHookRange or distance > Config.MaxHookRange + Config.HookServerTolerance then
		debugReject(player, ("aim point %.0f studs away (allowed %d to %d)"):format(distance, Config.MinHookRange, Config.MaxHookRange))
		return
	end
	local direction = offset.Unit

	-- The server's own cast decides what the hook catches: the first thing on
	-- the line from the character toward the aim point, within range.
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = characterExclusionList()
	params.IgnoreWater = true
	local result = workspace:Raycast(origin, direction * Config.MaxHookRange, params)

	local hitPart: BasePart? = nil
	local hitLocal = Vector3.zero -- hit point in the part's space (world space for Terrain)
	if result and not hasNoHookTag(result.Instance) and (result.Position - origin).Magnitude >= Config.MinHookRange then
		hitPart = result.Instance :: BasePart
		hitLocal = if result.Instance:IsA("Terrain") then result.Position else result.Instance.CFrame:PointToObjectSpace(result.Position)
	end

	-- Replace any existing hook on this side, then fly the new one out.
	releaseSide(state, side)
	local requestId = sideState.requestId

	local anchor = Instance.new("Attachment")
	anchor.Name = ("ODM_Anchor_%s_%s"):format(state.character.Name, side)
	anchor.Parent = workspace.Terrain
	anchor.WorldPosition = origin
	local beam = createCable(state, side, anchor)
	local flight: Flight = { anchor = anchor, beam = beam, connection = nil }
	sideState.flight = flight

	local missPoint = origin + direction * Config.MaxHookRange
	local retracting = false
	flight.connection = RunService.Heartbeat:Connect(function(dt)
		if states[player] ~= state or sideState.requestId ~= requestId or sideState.flight ~= flight or not isAlive(state) then
			if sideState.flight == flight then
				stopFlight(sideState)
			end
			return
		end
		local current = anchor.WorldPosition
		if not retracting then
			local destination = missPoint
			if hitPart then
				if hitPart.Parent == nil then
					retracting = true -- the target vanished mid-flight
					return
				end
				destination = if hitPart:IsA("Terrain") then hitLocal else hitPart.CFrame:PointToWorldSpace(hitLocal)
			end
			local toGo = destination - current
			local step = Config.HookTravelSpeed * dt
			if toGo.Magnitude > step then
				anchor.WorldPosition = current + toGo.Unit * step
			elseif hitPart then
				sideState.flight = nil
				if flight.connection then
					flight.connection:Disconnect()
				end
				attachHook(state, side, anchor, beam, hitPart, destination)
			else
				anchor.WorldPosition = destination
				retracting = true -- missed: wind back in
			end
		else
			local toGo = state.root.Position - current
			local step = Config.HookTravelSpeed * Config.HookRetractSpeedMultiplier * dt
			if toGo.Magnitude <= step + 2 then
				stopFlight(sideState)
			else
				anchor.WorldPosition = current + toGo.Unit * step
			end
		end
	end)
end

local function onReleaseHook(player: Player, side: any)
	local state = states[player]
	if state and isValidSide(side) then
		releaseSide(state, side)
	end
end

local function onBoost(player: Player, boosting: any)
	local state = states[player]
	if state and typeof(boosting) == "boolean" then
		state.boosting = boosting and isAlive(state) and state.gas > 0
	end
end

fireHookRemote.OnServerEvent:Connect(onFireHook)
releaseHookRemote.OnServerEvent:Connect(onReleaseHook)
boostRemote.OnServerEvent:Connect(onBoost)

-- Character lifecycle -----------------------------------------------------------

local function clearPlayer(player: Player)
	local state = states[player]
	if state then
		releaseAll(state)
		states[player] = nil
	end
end

local function setupCharacter(player: Player, character: Model)
	clearPlayer(player)

	local humanoid = character:WaitForChild("Humanoid", 10)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not humanoid or not root or player.Character ~= character then
		return
	end
	if humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		warn(("[AOT ODM] %s is not R15; ODM movement disabled."):format(player.Name))
		return
	end

	local stateFolder = character:FindFirstChild(Config.StateFolderName) or Instance.new("Folder")
	stateFolder.Name = Config.StateFolderName
	stateFolder.Parent = character

	local sides = {}
	for _, side in ipairs(Config.Sides) do
		local value = stateFolder:FindFirstChild(side .. "Anchor") or Instance.new("ObjectValue")
		value.Name = side .. "Anchor"
		value.Value = nil
		value.Parent = stateFolder
		sides[side] = {
			anchorValue = value,
			anchor = nil,
			beam = nil,
			anchorConnection = nil,
			lastFire = 0,
			requestId = 0,
			flight = nil,
		}
	end

	local state: PlayerState = {
		character = character,
		humanoid = humanoid,
		root = root,
		sides = sides,
		boosting = false,
		gas = 0,
		publishedGas = 0,
		maxGas = Config.MaxGas,
		overSpeedTime = 0,
		lastSpeedWarn = -math.huge,
	}
	-- Rank perk (set by AOT_ProgressionService); applies from this spawn on.
	local perk = player:GetAttribute(Config.GasPerkAttribute)
	if typeof(perk) == "number" and perk > 0 then
		state.maxGas = Config.MaxGas * perk
	end
	state.gas = state.maxGas
	state.publishedGas = state.maxGas
	states[player] = state
	character:SetAttribute(Config.MaxGasAttribute, state.maxGas)
	character:SetAttribute(Config.GasAttribute, state.maxGas)

	humanoid.Died:Connect(function()
		if states[player] == state then
			releaseAll(state)
		end
	end)

	-- A Titan grabbing the player cuts their cables.
	character:GetAttributeChangedSignal(Config.GrabbedAttribute):Connect(function()
		if states[player] == state and character:GetAttribute(Config.GrabbedAttribute) then
			releaseAll(state)
		end
	end)
end

local function bindPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		setupCharacter(player, character)
	end)
	player.CharacterRemoving:Connect(function()
		clearPlayer(player)
	end)
	if player.Character then
		task.spawn(setupCharacter, player, player.Character)
	end
end

Players.PlayerAdded:Connect(bindPlayer)
Players.PlayerRemoving:Connect(clearPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	bindPlayer(player)
end

-- Gas and sanity loop ------------------------------------------------------------

local speedWarnLimit = Config.MaxSpeed * Config.ServerSpeedWarnMultiplier

RunService.Heartbeat:Connect(function(dt)
	for player, state in pairs(states) do
		if not isAlive(state) then
			continue
		end

		local hooks = attachedHookCount(state)
		local grounded = state.humanoid.FloorMaterial ~= Enum.Material.Air
		local rate = Physics.GasRate(hooks, state.boosting, grounded, Config)
		if hooks == 0 and not state.boosting and SupplyStations.IsNear(state.root.Position) then
			rate = Config.SupplyGasPerSecond
		end
		if rate ~= 0 then
			local before = state.gas
			setGas(state, before + rate * dt)
			if state.gas <= 0 and before > 0 then
				state.boosting = false -- hooks stay attached; the rope just stops reeling
			end
		end

		-- Replicate boosting (only on change) so every client can draw gas puffs.
		if state.character:GetAttribute(Config.BoostingAttribute) ~= state.boosting then
			state.character:SetAttribute(Config.BoostingAttribute, state.boosting)
		end

		if state.root.AssemblyLinearVelocity.Magnitude > speedWarnLimit then
			state.overSpeedTime += dt
			local now = os.clock()
			if state.overSpeedTime >= Config.ServerSpeedWarnSeconds and now - state.lastSpeedWarn > 10 then
				state.lastSpeedWarn = now
				warn(("[AOT ODM] %s exceeded %.0f studs/s for %.1fs."):format(
					player.Name,
					speedWarnLimit,
					state.overSpeedTime
				))
			end
		else
			state.overSpeedTime = 0
		end
	end
end)
