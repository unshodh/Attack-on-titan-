-- AOT blade combat server.
-- Script: ServerScriptService/AOT_CombatServer
-- Requires: ReplicatedStorage/AOT_Shared/AOT_CombatConfig, AOT_CombatMath
--
-- Server responsibilities:
--   * validates every slash: cooldown, blades, target is a living Titan part,
--     and the part is within reach of the server's view of the player
--   * computes damage from the server's view of relative speed
--   * owns blade durability, spare blades, reloads, nape health and kills
--   * fires ServerStorage/AOT_ServerEvents/TitanKilled(killer, titan); kill
--     counts and XP are handled by AOT_ProgressionService
--   * applies rank perks (blade durability, spares, reload time, damage)
--     from Player attributes when a character spawns
-- The client only proposes which part it is cutting.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local shared = ReplicatedStorage:WaitForChild("AOT_Shared")
local Config = require(shared:WaitForChild("AOT_CombatConfig"))
local CombatMath = require(shared:WaitForChild("AOT_CombatMath"))
local SupplyStations = require(shared:WaitForChild("AOT_SupplyStations"))
local Feedback = Config.Feedback

-- Remotes and server events -------------------------------------------------------

local function getOrCreate(parent: Instance, className: string, name: string): Instance
	local existing = parent:FindFirstChild(name)
	if existing then
		return existing
	end
	local created = Instance.new(className)
	created.Name = name
	created.Parent = parent
	return created
end

local remotes = getOrCreate(ReplicatedStorage, "Folder", Config.RemotesFolderName)
local slashRemote = getOrCreate(remotes, "RemoteEvent", Config.SlashRemote) :: RemoteEvent
local reloadRemote = getOrCreate(remotes, "RemoteEvent", Config.ReloadRemote) :: RemoteEvent
local feedbackRemote = getOrCreate(remotes, "RemoteEvent", Config.FeedbackRemote) :: RemoteEvent

local serverEvents = getOrCreate(ServerStorage, "Folder", Config.ServerEventsFolderName)
local titanKilledEvent = getOrCreate(serverEvents, "BindableEvent", Config.TitanKilledEvent) :: BindableEvent

-- Per-character combat state ---------------------------------------------------------

type CombatState = {
	character: Model,
	humanoid: Humanoid,
	root: BasePart,
	durability: number,
	spares: number,
	reloading: boolean,
	lastSlash: number,
	nearSupplySince: number?,
	-- Per-life values including rank perks.
	maxDurability: number,
	maxSpares: number,
	reloadSeconds: number,
	damageMultiplier: number,
}

local states: { [Player]: CombatState } = {}

-- Titans with a damaged nape, for regeneration: titan -> last nape hit time.
local damagedNapes: { [Model]: number } = {}

local function publish(state: CombatState)
	state.character:SetAttribute(Config.BladeMaxAttribute, state.maxDurability)
	state.character:SetAttribute(Config.DurabilityAttribute, state.durability)
	state.character:SetAttribute(Config.SpareBladesAttribute, state.spares)
	state.character:SetAttribute(Config.ReloadingAttribute, state.reloading)
end

local function isAlive(state: CombatState): boolean
	return state.humanoid.Health > 0 and state.character.Parent ~= nil
end

local function hasRequiredGear(state: CombatState): boolean
	if not Config.RequireEquippedGear then
		return true
	end
	local gear = state.character:FindFirstChild(Config.RequiredGearAccessoryName)
	return gear ~= nil and gear:IsA("Accessory")
end

local function findTitan(part: Instance): Model?
	local current: Instance? = part.Parent
	while current and current ~= workspace do
		if current:IsA("Model") and CollectionService:HasTag(current, Config.TitanTag) then
			return current
		end
		current = current.Parent
	end
	return nil
end

local function isTitanAlive(titan: Model): boolean
	if titan:GetAttribute(Config.DeadAttribute) == true or not titan:IsDescendantOf(workspace) then
		return false
	end
	local humanoid = titan:FindFirstChildOfClass("Humanoid")
	return humanoid == nil or humanoid.Health > 0
end

local function napeMaxHealth(titan: Model): number
	local max = titan:GetAttribute(Config.NapeMaxHealthAttribute)
	return typeof(max) == "number" and max > 0 and max or Config.DefaultNapeHealth
end

local function napeHealth(titan: Model): number
	local health = titan:GetAttribute(Config.NapeHealthAttribute)
	return typeof(health) == "number" and health or napeMaxHealth(titan)
end

-- Titan steam bursting from the cut. Uses the default particle texture until
-- a production steam texture is imported.
local function spawnCutEffect(position: Vector3, isNape: boolean)
	local attachment = Instance.new("Attachment")
	attachment.WorldPosition = position
	attachment.Parent = workspace.Terrain

	local steam = Instance.new("ParticleEmitter")
	steam.Color = ColorSequence.new(Color3.fromRGB(235, 225, 225), Color3.fromRGB(150, 40, 35))
	steam.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, isNape and 2.5 or 1.5),
		NumberSequenceKeypoint.new(1, isNape and 7 or 4),
	})
	steam.Transparency = NumberSequence.new(0.2, 1)
	steam.Lifetime = NumberRange.new(0.6, 1.2)
	steam.Speed = NumberRange.new(10, 22)
	steam.SpreadAngle = Vector2.new(60, 60)
	steam.Drag = 4
	steam.Enabled = false
	steam.Parent = attachment
	steam:Emit(isNape and 40 or 16)

	-- Blood spray: heavy red droplets that fall, then evaporate into the steam.
	local blood = Instance.new("ParticleEmitter")
	blood.Color = ColorSequence.new(Color3.fromRGB(150, 20, 20), Color3.fromRGB(90, 10, 10))
	blood.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, isNape and 0.6 or 0.4),
		NumberSequenceKeypoint.new(1, 0.1),
	})
	blood.Transparency = NumberSequence.new(0, 0.6)
	blood.Lifetime = NumberRange.new(0.5, 0.9)
	blood.Speed = NumberRange.new(18, 34)
	blood.SpreadAngle = Vector2.new(50, 50)
	blood.Acceleration = Vector3.new(0, -workspace.Gravity * 0.5, 0)
	blood.Enabled = false
	blood.Parent = attachment
	blood:Emit(isNape and 45 or 14)

	Debris:AddItem(attachment, 2)
end

local function killTitan(titan: Model, killer: Player)
	titan:SetAttribute(Config.NapeHealthAttribute, 0)
	titan:SetAttribute(Config.DeadAttribute, true)
	damagedNapes[titan] = nil
	local humanoid = titan:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Health = 0
	end
	titanKilledEvent:Fire(killer, titan)
end

-- Slash -----------------------------------------------------------------------

local function onSlash(player: Player, part: any)
	local state = states[player]
	if not state or not isAlive(state) or state.reloading or not hasRequiredGear(state) then
		return
	end
	if state.character:GetAttribute(Config.GrabbedAttribute) then
		return
	end

	local now = os.clock()
	if now - state.lastSlash < Config.SlashCooldown then
		return
	end
	state.lastSlash = now

	if state.durability <= 0 then
		feedbackRemote:FireClient(player, Feedback.NoBlades, state.spares)
		return
	end
	-- Every client draws a blade arc when this changes.
	state.character:SetAttribute(Config.SlashAttribute, workspace:GetServerTimeNow())

	-- A swing at nothing is allowed (the cooldown still applies).
	if typeof(part) ~= "Instance" or not part:IsA("BasePart") then
		return
	end
	local titan = findTitan(part)
	if not titan or not isTitanAlive(titan) then
		return
	end

	local relativeSpeed = (state.root.AssemblyLinearVelocity - part.AssemblyLinearVelocity).Magnitude
	local countedSpeed = math.min(relativeSpeed, Config.SpeedCap)
	local reach = Config.SlashRange + Config.SlashServerTolerance + countedSpeed * Config.SlashServerSpeedTolerance
	local hitPoint = CombatMath.ClosestPointOnBox(state.root.Position, part.CFrame, part.Size)
	if (hitPoint - state.root.Position).Magnitude > reach then
		return
	end

	local damage = CombatMath.Damage(relativeSpeed, Config) * state.damageMultiplier
	local kind = CombatMath.ClassifyPart(part.Name, Config.NapePartName)

	if kind == "Nape" then
		local health = napeHealth(titan) - damage
		if health <= 0 then
			killTitan(titan, player)
			feedbackRemote:FireClient(player, Feedback.NapeKill, math.floor(damage + 0.5))
		else
			titan:SetAttribute(Config.NapeHealthAttribute, health)
			damagedNapes[titan] = now
			feedbackRemote:FireClient(player, Feedback.NapeHit, math.floor(damage + 0.5), health / napeMaxHealth(titan))
		end
	elseif kind == "Leg" or kind == "Arm" then
		local attribute = kind == "Leg" and Config.CrippledUntilAttribute or Config.DisarmedUntilAttribute
		titan:SetAttribute(attribute, workspace:GetServerTimeNow() + Config.LimbEffectSeconds)
		feedbackRemote:FireClient(player, Feedback.LimbHit, math.floor(damage + 0.5), kind)
	else
		feedbackRemote:FireClient(player, Feedback.BodyHit, math.floor(damage + 0.5))
	end
	spawnCutEffect(hitPoint, kind == "Nape")

	state.durability -= 1
	publish(state)
	if state.durability <= 0 then
		feedbackRemote:FireClient(player, Feedback.BladeBroken, state.spares)
	end
end

local function onReload(player: Player)
	local state = states[player]
	if not state or not isAlive(state) or state.reloading then
		return
	end
	if state.durability >= state.maxDurability then
		return
	end
	if state.spares <= 0 then
		feedbackRemote:FireClient(player, Feedback.NoBlades, 0)
		return
	end

	state.reloading = true
	publish(state)
	task.delay(state.reloadSeconds, function()
		if states[player] ~= state then
			return -- died or respawned mid-reload
		end
		state.reloading = false
		if isAlive(state) then
			state.durability = state.maxDurability
			state.spares -= 1
			feedbackRemote:FireClient(player, Feedback.Reloaded, state.spares)
		end
		publish(state)
	end)
end

slashRemote.OnServerEvent:Connect(onSlash)
reloadRemote.OnServerEvent:Connect(onReload)

-- Player lifecycle ------------------------------------------------------------

local function setupCharacter(player: Player, character: Model)
	states[player] = nil
	local humanoid = character:WaitForChild("Humanoid", 10)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not humanoid or not root or player.Character ~= character then
		return
	end
	-- Rank perks (set by AOT_ProgressionService); fixed for this life.
	local function perk(attribute: string, default: number): number
		local value = player:GetAttribute(attribute)
		return typeof(value) == "number" and value or default
	end
	local maxDurability = Config.BladeDurability + math.max(0, perk(Config.Perks.ExtraBladeDurability, 0))
	local maxSpares = Config.SpareBladeSets + math.max(0, perk(Config.Perks.ExtraSpareBlades, 0))
	local state: CombatState = {
		character = character,
		humanoid = humanoid,
		root = root,
		durability = maxDurability,
		spares = maxSpares,
		reloading = false,
		lastSlash = 0,
		nearSupplySince = nil,
		maxDurability = maxDurability,
		maxSpares = maxSpares,
		reloadSeconds = Config.ReloadSeconds * math.clamp(perk(Config.Perks.ReloadMultiplier, 1), 0.2, 2),
		damageMultiplier = math.clamp(perk(Config.Perks.DamageMultiplier, 1), 0.5, 2),
	}
	states[player] = state
	publish(state)
end

local function bindPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		setupCharacter(player, character)
	end)
	player.CharacterRemoving:Connect(function()
		states[player] = nil
	end)
	if player.Character then
		task.spawn(setupCharacter, player, player.Character)
	end
end

Players.PlayerAdded:Connect(bindPlayer)
Players.PlayerRemoving:Connect(function(player)
	states[player] = nil
end)
for _, player in ipairs(Players:GetPlayers()) do
	bindPlayer(player)
end

-- Supply stations: restock blades after standing at one briefly ----------------

task.spawn(function()
	while true do
		task.wait(0.25)
		local now = os.clock()
		for player, state in pairs(states) do
			if not isAlive(state) or state.reloading or not SupplyStations.IsNear(state.root.Position) then
				state.nearSupplySince = nil
			elseif not state.nearSupplySince then
				state.nearSupplySince = now
			elseif now - state.nearSupplySince >= Config.SupplyRefillSeconds then
				state.nearSupplySince = now
				if state.durability < state.maxDurability or state.spares < state.maxSpares then
					state.durability = state.maxDurability
					state.spares = state.maxSpares
					publish(state)
					feedbackRemote:FireClient(player, Feedback.Resupplied, state.spares)
				end
			end
		end
	end
end)

-- Nape regeneration -----------------------------------------------------------

local REGEN_TICK = 0.25
task.spawn(function()
	while true do
		task.wait(REGEN_TICK)
		local now = os.clock()
		for titan, lastHit in pairs(damagedNapes) do
			if not isTitanAlive(titan) then
				damagedNapes[titan] = nil
			elseif now - lastHit >= Config.NapeRegenDelay then
				local max = napeMaxHealth(titan)
				local health = math.min(max, napeHealth(titan) + Config.NapeRegenPerSecond * REGEN_TICK)
				titan:SetAttribute(Config.NapeHealthAttribute, health)
				if health >= max then
					damagedNapes[titan] = nil
				end
			end
		end
	end
end)
