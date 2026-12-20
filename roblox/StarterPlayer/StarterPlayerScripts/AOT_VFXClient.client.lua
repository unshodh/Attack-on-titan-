-- AOT visual effects.
-- LocalScript: StarterPlayer/StarterPlayerScripts/AOT_VFXClient
-- Requires: ReplicatedStorage/AOT_Shared/AOT_VFXConfig, AOT_ODMConfig, AOT_CombatConfig
--
-- Purely cosmetic and local to each client; built only from Roblox particles,
-- beams and GUI (no imported assets). Driven by state other systems already
-- replicate:
--   * character attribute ODM_Boosting + ODM_State anchors -> gas puffs, hook impacts
--   * character attribute AOT_SlashAt                       -> blade arcs
--   * Combat_Feedback remote (own hits)                    -> shake, kill flash
--   * Titan models (tag AOT_Titan)                         -> footstep dust/shake, nape steam
--   * local speed, gas and AOT_Grabbed                      -> speed lines, vignettes

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local shared = ReplicatedStorage:WaitForChild("AOT_Shared")
local Config = require(shared:WaitForChild("AOT_VFXConfig"))
local ODMConfig = require(shared:WaitForChild("AOT_ODMConfig"))
local CombatConfig = require(shared:WaitForChild("AOT_CombatConfig"))
local Settings = require(shared:WaitForChild("AOT_Settings")) -- CameraShake %, SpeedEffects

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

-- Particle amounts follow the player's graphics quality (Automatic counts as full).
local function readQualityScale(): number
	local ok, level = pcall(function()
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value
	end)
	if not ok or level == 0 then
		return 1
	end
	return math.clamp(level / 7, 0.35, 1)
end

-- Read at most every 2 seconds: it's used per character and per titan, per frame.
local cachedQuality = readQualityScale()
local qualityReadAt = os.clock()
local function qualityScale(): number
	local now = os.clock()
	if now - qualityReadAt > 2 then
		qualityReadAt = now
		cachedQuality = readQualityScale()
	end
	return cachedQuality
end

local function scaled(count: number): number
	return math.max(1, math.floor(count * qualityScale() + 0.5))
end

-- One-shot particle burst at a world position.
local function burst(position: Vector3, count: number, properties: { [string]: any })
	local attachment = Instance.new("Attachment")
	attachment.WorldPosition = position
	attachment.Parent = workspace.Terrain
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	for key, value in pairs(properties) do
		(emitter :: any)[key] = value
	end
	emitter.Parent = attachment
	emitter:Emit(scaled(count))
	Debris:AddItem(attachment, 4)
end

local function dustProperties(size: number)
	return {
		Color = ColorSequence.new(Color3.fromRGB(150, 138, 118)),
		Size = NumberSequence.new(size, size * 3),
		Transparency = NumberSequence.new(0.35, 1),
		Lifetime = NumberRange.new(0.8, 1.6),
		Speed = NumberRange.new(size * 2, size * 5),
		SpreadAngle = Vector2.new(80, 80),
		Drag = 3,
		EmissionDirection = Enum.NormalId.Top,
	}
end

local SPARK_PROPERTIES = {
	Color = ColorSequence.new(Color3.fromRGB(255, 220, 150)),
	LightEmission = 1,
	Size = NumberSequence.new(0.25, 0),
	Lifetime = NumberRange.new(0.15, 0.35),
	Speed = NumberRange.new(20, 40),
	SpreadAngle = Vector2.new(70, 70),
	Acceleration = Vector3.new(0, -60, 0),
}

-- Camera shake ------------------------------------------------------------------

local trauma = 0

local function addTrauma(amount: number)
	local scale = Settings.Get("CameraShake") / 100
	if Config.CameraShake and scale > 0 then
		trauma = math.min(1, trauma + amount * scale)
	end
end

-- The default camera builds each frame from the camera's current look
-- direction, so last frame's shake is removed before it runs and the new
-- shake is applied after it. Otherwise the offsets accumulate into drift.
local appliedShake: CFrame? = nil

RunService:BindToRenderStep("AOT_CameraShakeReset", Enum.RenderPriority.Camera.Value - 1, function()
	if appliedShake then
		camera.CFrame *= appliedShake:Inverse()
		appliedShake = nil
	end
end)

RunService:BindToRenderStep("AOT_CameraShake", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if trauma <= 0 then
		return
	end
	local strength = math.rad(Config.ShakeMaxDegrees) * trauma * trauma
	local t = os.clock() * 25
	local shake = CFrame.Angles(
		math.noise(t, 0.1) * strength,
		math.noise(0.2, t) * strength,
		math.noise(t, 0.3) * strength * 0.5
	)
	camera.CFrame *= shake
	appliedShake = shake
	trauma = math.max(0, trauma - Config.ShakeDecayPerSecond * dt)
end)

-- Screen effects ------------------------------------------------------------------

local screen = Instance.new("ScreenGui")
screen.Name = "AOT_ScreenEffects"
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = true
screen.DisplayOrder = -1 -- under the HUDs
screen.Parent = player:WaitForChild("PlayerGui")

local flash = Instance.new("Frame")
flash.Name = "KillFlash"
flash.Size = UDim2.fromScale(1, 1)
flash.BackgroundColor3 = Color3.new(1, 1, 1)
flash.BackgroundTransparency = 1
flash.BorderSizePixel = 0
flash.Parent = screen

local function killFlash()
	if not Config.KillFlash then
		return
	end
	flash.BackgroundTransparency = 0.55
	TweenService:Create(flash, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
end

-- Vignette: four edge strips fading inward.
local vignette = {}
for _, edge in ipairs({
	{ size = UDim2.fromScale(0.2, 1), position = UDim2.fromScale(0, 0), rotation = 0 },
	{ size = UDim2.fromScale(0.2, 1), position = UDim2.fromScale(0.8, 0), rotation = 180 },
	{ size = UDim2.fromScale(1, 0.22), position = UDim2.fromScale(0, 0), rotation = 90 },
	{ size = UDim2.fromScale(1, 0.22), position = UDim2.fromScale(0, 0.78), rotation = -90 },
}) do
	local frame = Instance.new("Frame")
	frame.Size = edge.size
	frame.Position = edge.position
	frame.BorderSizePixel = 0
	frame.BackgroundTransparency = 1
	frame.Parent = screen
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = edge.rotation
	gradient.Transparency = NumberSequence.new(0, 1)
	gradient.Parent = frame
	table.insert(vignette, frame)
end

local function setVignette(color: Color3, transparency: number)
	for _, frame in ipairs(vignette) do
		frame.BackgroundColor3 = color
		frame.BackgroundTransparency = transparency
	end
end

-- Speed lines: thin streaks that slide outward from the middle of the screen.
local speedLines = {}
for i = 1, Config.SpeedLinesCount do
	local line = Instance.new("Frame")
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.BorderSizePixel = 0
	line.BackgroundColor3 = Color3.new(1, 1, 1)
	line.BackgroundTransparency = 1
	line.Parent = screen
	local angle = (i / Config.SpeedLinesCount) * math.pi * 2 + math.random() * 0.2
	line.Rotation = math.deg(angle)
	line.Size = UDim2.fromOffset(math.random(60, 150), 2)
	table.insert(speedLines, { frame = line, angle = angle, t = math.random() })
end

local function updateSpeedLines(dt: number, intensity: number)
	for _, item in ipairs(speedLines) do
		if intensity <= 0 or not Config.SpeedLines or not Settings.Get("SpeedEffects") then
			item.frame.BackgroundTransparency = 1
		else
			item.t = (item.t + dt * (1.2 + intensity * 3)) % 1
			local radius = 0.32 + item.t * 0.4
			item.frame.Position = UDim2.fromScale(0.5 + math.cos(item.angle) * radius, 0.5 + math.sin(item.angle) * radius)
			item.frame.BackgroundTransparency = 1 - intensity * 0.55 * math.sin(math.pi * item.t)
		end
	end
end

-- Per-character effects (every player) --------------------------------------------

local function playBladeArc(character: Model)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not Config.BladeArcs or not root or (root.Position - camera.CFrame.Position).Magnitude > 300 then
		return
	end

	local holder = Instance.new("Part")
	holder.Name = "AOT_BladeArc"
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Transparency = 1
	holder.Size = Vector3.new(0.2, 0.2, 0.2)
	holder.CFrame = root.CFrame
	holder.Parent = workspace

	-- Two crossing arcs (one per blade) sweeping in front of the body. Each
	-- attachment's X axis points forward so the beam bows out in front.
	local beams = {}
	for _, arc in ipairs({ { y = 0.9, tilt = 0.8 }, { y = -0.1, tilt = -0.8 } }) do
		local facing = CFrame.Angles(0, math.pi / 2, 0)
		local a0 = Instance.new("Attachment")
		a0.CFrame = CFrame.new(-3.2, arc.y + arc.tilt, -1) * facing
		a0.Parent = holder
		local a1 = Instance.new("Attachment")
		a1.CFrame = CFrame.new(3.2, arc.y - arc.tilt, -1) * facing
		a1.Parent = holder
		local beam = Instance.new("Beam")
		beam.Attachment0 = a0
		beam.Attachment1 = a1
		beam.CurveSize0 = 3.5
		beam.CurveSize1 = -3.5
		beam.Width0 = 0.1
		beam.Width1 = 0.9
		beam.Segments = 14
		beam.FaceCamera = true
		beam.LightEmission = 1
		beam.Color = ColorSequence.new(Config.BladeArcColor)
		beam.Transparency = NumberSequence.new(0.1)
		beam.Parent = holder
		table.insert(beams, beam)
	end

	local started = os.clock()
	local connection
	connection = RunService.RenderStepped:Connect(function()
		local t = (os.clock() - started) / Config.BladeArcSeconds
		if t >= 1 or not root.Parent then
			connection:Disconnect()
			holder:Destroy()
			return
		end
		holder.CFrame = root.CFrame
		for _, beam in ipairs(beams) do
			beam.Transparency = NumberSequence.new(0.1 + 0.9 * t)
		end
	end)
end

local function hookImpact(position: Vector3, isLocal: boolean)
	if not Config.HookImpacts or (position - camera.CFrame.Position).Magnitude > 400 then
		return
	end
	burst(position, 10, dustProperties(0.8))
	burst(position, 8, SPARK_PROPERTIES)
	if isLocal then
		addTrauma(Config.ShakeOnHookImpact)
	end
end

local function setupCharacter(owner: Player, character: Model)
	local isLocal = owner == player
	local connections = {}

	-- Gas blasts from the two exhaust nozzles under the gear's back unit
	-- (AOT_GasNozzleLeft/Right on LowerTorso, made by AOT_CharacterBuilder),
	-- angled back and down. Falls back to the middle of the back without them.
	local gasEmitters: { ParticleEmitter } = {}
	local function makeGasEmitter(attachment: Attachment, direction: Enum.NormalId): ParticleEmitter
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "AOT_GasPuff"
		emitter.Texture = "rbxasset://textures/particles/smoke_main.dds" -- ships with the Roblox client
		emitter.Color = ColorSequence.new(Config.GasPuffColor)
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.35),
			NumberSequenceKeypoint.new(0.3, 1.4),
			NumberSequenceKeypoint.new(1, 3.2),
		})
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.25),
			NumberSequenceKeypoint.new(0.5, 0.6),
			NumberSequenceKeypoint.new(1, 1),
		})
		emitter.Lifetime = NumberRange.new(0.45, 0.85)
		emitter.Speed = NumberRange.new(16, 24)
		emitter.SpreadAngle = Vector2.new(10, 10)
		emitter.Rotation = NumberRange.new(0, 360)
		emitter.RotSpeed = NumberRange.new(-60, 60)
		emitter.EmissionDirection = direction
		emitter.Drag = 4
		emitter.Acceleration = Vector3.new(0, 2, 0) -- the cloud drifts up a little as it slows
		emitter.LightInfluence = 0.6
		emitter.Rate = 0
		emitter.Parent = attachment
		return emitter
	end
	task.spawn(function()
		if not Config.GasPuffs then
			return
		end
		local lowerTorso = character:WaitForChild("LowerTorso", 10)
		if lowerTorso then
			for _, name in ipairs({ "AOT_GasNozzleLeft", "AOT_GasNozzleRight" }) do
				local nozzle = lowerTorso:WaitForChild(name, 8)
				if nozzle and nozzle:IsA("Attachment") then
					-- The nozzle attachment looks along the gas: emit out of its front.
					table.insert(gasEmitters, makeGasEmitter(nozzle, Enum.NormalId.Front))
				end
			end
		end
		if #gasEmitters == 0 then
			local torso = character:FindFirstChild("UpperTorso")
			if not torso then
				return
			end
			local attachment = torso:FindFirstChild("BodyBackAttachment")
			if not attachment then
				attachment = Instance.new("Attachment")
				attachment.Name = "AOT_GasPuffAttachment"
				attachment.Position = Vector3.new(0, 0, torso.Size.Z / 2)
				attachment.Parent = torso
			end
			table.insert(gasEmitters, makeGasEmitter(attachment :: Attachment, Enum.NormalId.Back))
		end
	end)

	-- Hook impacts, from the server's ODM_State anchors.
	task.spawn(function()
		local stateFolder = character:WaitForChild(ODMConfig.StateFolderName, 15)
		if not stateFolder then
			return
		end
		for _, side in ipairs(ODMConfig.Sides) do
			local value = stateFolder:WaitForChild(side .. "Anchor", 5)
			if value and value:IsA("ObjectValue") then
				table.insert(connections, value.Changed:Connect(function(anchor)
					if anchor and anchor:IsA("Attachment") then
						hookImpact(anchor.WorldPosition, isLocal)
					end
				end))
			end
		end
	end)

	-- Blade arcs on every accepted swing.
	table.insert(connections, character:GetAttributeChangedSignal(CombatConfig.SlashAttribute):Connect(function()
		playBladeArc(character)
	end))

	-- Gas rate follows boosting and how many hooks are reeling.
	table.insert(connections, RunService.Heartbeat:Connect(function()
		if #gasEmitters == 0 then
			return
		end
		local rate = 0
		if character:GetAttribute(ODMConfig.BoostingAttribute) then
			rate += Config.GasPuffBoostRate
		end
		local stateFolder = character:FindFirstChild(ODMConfig.StateFolderName)
		if stateFolder then
			for _, side in ipairs(ODMConfig.Sides) do
				local value = stateFolder:FindFirstChild(side .. "Anchor")
				if value and value.Value then
					rate += Config.GasPuffReelRatePerHook
				end
			end
		end
		local perEmitter = rate * qualityScale() / #gasEmitters
		for _, emitter in ipairs(gasEmitters) do
			emitter.Rate = perEmitter
		end
	end))

	character.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			for _, connection in ipairs(connections) do
				connection:Disconnect()
			end
		end
	end)
end

local function watchPlayer(owner: Player)
	owner.CharacterAdded:Connect(function(character)
		setupCharacter(owner, character)
	end)
	if owner.Character then
		setupCharacter(owner, owner.Character)
	end
end

Players.PlayerAdded:Connect(watchPlayer)
for _, owner in ipairs(Players:GetPlayers()) do
	watchPlayer(owner)
end

-- Own hits ------------------------------------------------------------------------

task.spawn(function()
	local remotes = ReplicatedStorage:WaitForChild(CombatConfig.RemotesFolderName)
	local feedback = remotes:WaitForChild(CombatConfig.FeedbackRemote)
	feedback.OnClientEvent:Connect(function(kind: string)
		if kind == CombatConfig.Feedback.NapeKill then
			addTrauma(Config.ShakeOnNapeKill)
			killFlash()
		elseif kind == CombatConfig.Feedback.NapeHit then
			addTrauma(Config.ShakeOnNapeHit)
		end
	end)
end)

-- Titans --------------------------------------------------------------------------

type TitanFx = { height: number, nextStep: number, leftFoot: boolean, napeSteam: ParticleEmitter?, napeMarker: BillboardGui? }
local titanFx: { [Model]: TitanFx } = setmetatable({}, { __mode = "k" }) :: any

local function getTitanFx(titan: Model): TitanFx
	local fx = titanFx[titan]
	if not fx then
		fx = { height = titan:GetExtentsSize().Y, nextStep = 0, leftFoot = false, napeSteam = nil, napeMarker = nil }
		titanFx[titan] = fx
	end
	return fx
end

local function footstep(titan: Model, fx: TitanFx, localRoot: BasePart?)
	fx.leftFoot = not fx.leftFoot
	local foot = titan:FindFirstChild(fx.leftFoot and "LeftFoot" or "RightFoot")
	if not foot or not foot:IsA("BasePart") then
		return
	end
	local ground = foot.Position - Vector3.new(0, foot.Size.Y / 2, 0)
	local sizeFactor = fx.height / 30
	local cameraDistance = (ground - camera.CFrame.Position).Magnitude
	if cameraDistance <= Config.FootstepEffectRange then
		burst(ground, 14 * sizeFactor, dustProperties(1.4 * sizeFactor))
	end
	if localRoot then
		local distance = (ground - localRoot.Position).Magnitude
		if distance < Config.FootstepShakeRange then
			local falloff = 1 - distance / Config.FootstepShakeRange
			addTrauma(Config.FootstepShakeAt30Studs * sizeFactor * falloff * falloff)
		end
	end
end

local function updateTitans(now: number, localRoot: BasePart?)
	for _, titan in ipairs(CollectionService:GetTagged(Config.TitanTag)) do
		if not titan:IsA("Model") or titan:GetAttribute(Config.DummyAttribute) == true or not titan:IsDescendantOf(workspace) then
			continue
		end
		local fx = getTitanFx(titan)
		local alive = titan:GetAttribute(Config.DeadAttribute) ~= true

		if Config.TitanFootsteps and alive then
			local root = titan:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				local velocity = root.AssemblyLinearVelocity
				local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
				if speed > 2 and now >= fx.nextStep then
					-- Stride grows with size: one step every ~0.35 × height studs.
					fx.nextStep = now + math.clamp(fx.height * 0.35 / speed, 0.25, 2.5)
					footstep(titan, fx, localRoot)
				end
			end
		end

		-- White diamond over the nape: shows where to cut, through the body.
		local napePart = titan:FindFirstChild(Config.NapePartName, true)
		if napePart and napePart:IsA("BasePart") then
			if not fx.napeMarker then
				local marker = Instance.new("BillboardGui")
				marker.Name = "AOT_NapeMarker"
				marker.Size = UDim2.fromOffset(18, 18)
				marker.AlwaysOnTop = true
				marker.MaxDistance = Config.NapeMarkerDistance
				marker.LightInfluence = 0
				marker.Adornee = napePart
				local diamond = Instance.new("Frame")
				diamond.AnchorPoint = Vector2.new(0.5, 0.5)
				diamond.Position = UDim2.fromScale(0.5, 0.5)
				diamond.Size = UDim2.fromOffset(11, 11)
				diamond.Rotation = 45
				diamond.BackgroundColor3 = Color3.new(1, 1, 1)
				diamond.BorderSizePixel = 0
				diamond.Parent = marker
				local stroke = Instance.new("UIStroke")
				stroke.Color = Color3.new(0, 0, 0)
				stroke.Thickness = 1.5
				stroke.Parent = diamond
				marker.Parent = napePart
				fx.napeMarker = marker
			end
			fx.napeMarker.Enabled = Config.NapeMarkers and alive
		end

		if Config.NapeSteam then
			local nape = titan:FindFirstChild(Config.NapePartName, true)
			if nape and nape:IsA("BasePart") then
				if not fx.napeSteam then
					local steam = Instance.new("ParticleEmitter")
					steam.Name = "AOT_NapeSteam"
					steam.Color = ColorSequence.new(Color3.fromRGB(240, 236, 236))
					steam.Size = NumberSequence.new(nape.Size.X * 0.3, nape.Size.X * 0.9)
					steam.Transparency = NumberSequence.new(0.4, 1)
					steam.Lifetime = NumberRange.new(1, 2)
					steam.Speed = NumberRange.new(3, 7)
					steam.SpreadAngle = Vector2.new(30, 30)
					steam.EmissionDirection = Enum.NormalId.Top
					steam.Rate = 0
					steam.Parent = nape
					fx.napeSteam = steam
				end
				local health = titan:GetAttribute(Config.NapeHealthAttribute)
				local max = titan:GetAttribute(Config.NapeMaxHealthAttribute)
				local regenerating = alive and typeof(health) == "number" and typeof(max) == "number" and health < max
				fx.napeSteam.Rate = regenerating and 18 * qualityScale() or 0
			end
		end
	end
end

-- Per frame ---------------------------------------------------------------------------

local grabbedPulse = 0

RunService.Heartbeat:Connect(function(dt)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local alive = humanoid and humanoid.Health > 0 and root and root:IsA("BasePart")

	-- Speed lines while flying fast.
	local intensity = 0
	if alive and humanoid.FloorMaterial == Enum.Material.Air then
		local speed = root.AssemblyLinearVelocity.Magnitude
		intensity = math.clamp((speed - Config.SpeedLinesStartSpeed) / (ODMConfig.MaxSpeed - Config.SpeedLinesStartSpeed), 0, 1)
	end
	updateSpeedLines(dt, intensity)

	-- Vignettes: grabbed beats low gas.
	if alive and Config.GrabVignette and character:GetAttribute(Config.GrabbedAttribute) then
		grabbedPulse += dt
		setVignette(Color3.fromRGB(170, 0, 0), 0.25 + 0.2 * math.sin(grabbedPulse * 6))
	else
		grabbedPulse = 0
		local gas = character and character:GetAttribute(ODMConfig.GasAttribute)
		local maxGas = character and character:GetAttribute(ODMConfig.MaxGasAttribute) or ODMConfig.MaxGas
		if alive and Config.LowGasVignette and typeof(gas) == "number" and gas / maxGas < Config.LowGasFraction then
			setVignette(Color3.fromRGB(230, 120, 30), 0.65)
		else
			setVignette(Color3.new(0, 0, 0), 1)
		end
	end

	updateTitans(os.clock(), alive and root or nil)
end)
