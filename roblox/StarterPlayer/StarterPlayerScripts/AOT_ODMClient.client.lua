-- AOT ODM movement client.
-- LocalScript: StarterPlayer/StarterPlayerScripts/AOT_ODMClient
-- Requires: ReplicatedStorage/AOT_Shared/AOT_ODMConfig, AOT_ODMPhysics,
--           AOT_InputConfig, AOT_InputMode, AOT_Settings
--           ServerScriptService/AOT_ODMMovementServer (creates the remotes)
--
-- Controls (hold a hook to stay attached; let go to detach). Keys come from
-- AOT_InputConfig.Bindings:
--   Left hook   Q          | gamepad LT        | touch button
--   Right hook  E          | gamepad RT        | touch button
--   Gas boost   Space (in the air or while hooked) | gamepad LB or A | touch button
--   Gas dash    Left Shift (hold S for a backward dash) | gamepad B | touch button
--   Reel In     F, while hooked: free snap toward the hooks | left stick click | touch
--   Steer       move keys / left stick while hooked: W up, S down, A D sideways
-- Left Shift is taken by the dash, so shift lock (if enabled) is on Right Shift.
-- Hooks aim at the mouse cursor, or the screen centre on touch/gamepad. On a
-- gamepad, aim assist snaps to a valid hook point close to the centre.

local ContextActionService = game:GetService("ContextActionService")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local shared = ReplicatedStorage:WaitForChild("AOT_Shared")
local Config = require(shared:WaitForChild("AOT_ODMConfig"))
local Physics = require(shared:WaitForChild("AOT_ODMPhysics"))
local InputConfig = require(shared:WaitForChild("AOT_InputConfig"))
local InputMode = require(shared:WaitForChild("AOT_InputMode"))
local Settings = require(shared:WaitForChild("AOT_Settings"))

local remotes = ReplicatedStorage:WaitForChild(Config.RemotesFolderName)
local fireHookRemote = remotes:WaitForChild(Config.FireHookRemote)
local releaseHookRemote = remotes:WaitForChild(Config.ReleaseHookRemote)
local boostRemote = remotes:WaitForChild(Config.BoostRemote)
local dashRemote = remotes:WaitForChild(Config.DashRemote)

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local character: Model? = nil
local humanoid: Humanoid? = nil
local root: BasePart? = nil
local stateFolder: Folder? = nil

local held = { Left = false, Right = false }
local boostHeld = false
local boostInputs: { [any]: boolean } = {} -- several keys can boost at once
local sentBoost = false
local ropeLengths: { [Attachment]: number } = {}
local nextDashAt = 0
local nextReelInAt = 0

-- Roblox's control module: move input from keyboard, gamepad stick or the
-- touch thumbstick, already relative to the camera.
local controls = nil
task.spawn(function()
	local ok, module = pcall(function()
		local playerModule = player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 10)
		return playerModule and require(playerModule):GetControls()
	end)
	if ok and module then
		controls = module
	else
		warn("[AOT ODM] PlayerModule controls not found; steering while hooked is off.")
	end
end)

-- Move input as X = right, Y = forward, each -1..1.
local function moveInput(): Vector2
	if not controls or Settings.IsMenuOpen() then
		return Vector2.zero
	end
	local ok, vector = pcall(function()
		return controls:GetMoveVector()
	end)
	if not ok or typeof(vector) ~= "Vector3" then
		return Vector2.zero
	end
	return Vector2.new(vector.X, -vector.Z)
end

-- HUD -------------------------------------------------------------------------

local hud = Instance.new("ScreenGui")
hud.Name = "AOT_ODMHud"
hud.ResetOnSpawn = false
hud.IgnoreGuiInset = true -- so crosshair positions match viewport coordinates
hud.Parent = player:WaitForChild("PlayerGui")

-- Gear HUD, bottom-left: the gas bar here, the blade bar above it
-- (AOT_CombatClient). Both have a small icon drawn from frames.
local GAS_COLOR = Color3.fromRGB(120, 196, 236)
local GAS_LOW_COLOR = Color3.fromRGB(220, 90, 70)

local gasBack = Instance.new("Frame")
gasBack.Name = "GasBar"
gasBack.AnchorPoint = Vector2.new(0, 1)
gasBack.Position = UDim2.new(0, 58, 1, -26)
gasBack.Size = UDim2.fromOffset(250, 12)
gasBack.BackgroundColor3 = Color3.fromRGB(20, 20, 22)
gasBack.BackgroundTransparency = 0.35
gasBack.BorderSizePixel = 0
gasBack.Parent = hud
Instance.new("UICorner", gasBack).CornerRadius = UDim.new(1, 0)

local gasFill = Instance.new("Frame")
gasFill.Name = "Fill"
gasFill.Size = UDim2.fromScale(1, 1)
gasFill.BackgroundColor3 = GAS_COLOR
gasFill.BorderSizePixel = 0
gasFill.Parent = gasBack
Instance.new("UICorner", gasFill).CornerRadius = UDim.new(1, 0)

local gasLabel = Instance.new("TextLabel")
gasLabel.Name = "Label"
gasLabel.AnchorPoint = Vector2.new(0, 1)
gasLabel.Position = UDim2.new(0, 0, 0, -3)
gasLabel.Size = UDim2.fromOffset(260, 16)
gasLabel.TextXAlignment = Enum.TextXAlignment.Left
gasLabel.BackgroundTransparency = 1
gasLabel.Font = Enum.Font.GothamMedium
gasLabel.TextSize = 13
gasLabel.TextColor3 = Color3.fromRGB(235, 235, 235)
gasLabel.TextStrokeTransparency = 0.6
gasLabel.Text = "GAS"
gasLabel.Parent = gasBack

-- Gas canister icon: a tank with a valve on top.
local gasIcon = Instance.new("Frame")
gasIcon.Name = "GasIcon"
gasIcon.AnchorPoint = Vector2.new(0, 1)
gasIcon.Position = UDim2.new(0, 24, 1, -22)
gasIcon.Size = UDim2.fromOffset(24, 30)
gasIcon.BackgroundTransparency = 1
gasIcon.Parent = hud
local tank = Instance.new("Frame")
tank.AnchorPoint = Vector2.new(0.5, 1)
tank.Position = UDim2.fromScale(0.5, 1)
tank.Size = UDim2.fromOffset(16, 22)
tank.BackgroundColor3 = GAS_COLOR
tank.BorderSizePixel = 0
tank.Parent = gasIcon
Instance.new("UICorner", tank).CornerRadius = UDim.new(0, 5)
local tankStroke = Instance.new("UIStroke", tank)
tankStroke.Color = Color3.fromRGB(10, 10, 12)
tankStroke.Transparency = 0.3
local valve = Instance.new("Frame")
valve.AnchorPoint = Vector2.new(0.5, 1)
valve.Position = UDim2.new(0.5, 0, 1, -22)
valve.Size = UDim2.fromOffset(6, 6)
valve.BackgroundColor3 = Color3.fromRGB(200, 200, 205)
valve.BorderSizePixel = 0
valve.Parent = gasIcon

local crosshair = Instance.new("Frame")
crosshair.Name = "Crosshair"
crosshair.AnchorPoint = Vector2.new(0.5, 0.5)
crosshair.Size = UDim2.fromOffset(8, 8)
crosshair.BorderSizePixel = 0
crosshair.Parent = hud
Instance.new("UICorner", crosshair).CornerRadius = UDim.new(1, 0)
local crosshairStroke = Instance.new("UIStroke", crosshair)
crosshairStroke.Thickness = 1
crosshairStroke.Color = Color3.fromRGB(0, 0, 0)
crosshairStroke.Transparency = 0.4

local IN_RANGE_COLOR = Color3.fromRGB(255, 255, 255)
local OUT_OF_RANGE_COLOR = Color3.fromRGB(200, 70, 60)

-- Aiming ----------------------------------------------------------------------

local function getAimScreenPoint(): Vector2
	local viewport = camera.ViewportSize
	-- Go by the input in use, not the devices plugged in: a PC player on a
	-- controller still has a mouse, but should aim with the screen centre.
	local usesMouse = InputMode.Get() == "KeyboardMouse"
		and UserInputService.MouseBehavior ~= Enum.MouseBehavior.LockCenter
	if usesMouse then
		return UserInputService:GetMouseLocation()
	end
	return Vector2.new(viewport.X / 2, viewport.Y / 2)
end

local function characterExclusionList(): { Instance }
	local list = {}
	for _, other in ipairs(Players:GetPlayers()) do
		if other.Character then
			table.insert(list, other.Character)
		end
	end
	return list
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

-- Mirrors the server: the hook catches the first thing on the line from the
-- character toward the aim point. Returns that point if it's within range.
local function hookPointToward(rootPart: BasePart, aimPoint: Vector3, params: RaycastParams): Vector3?
	local offset = aimPoint - rootPart.Position
	if offset.Magnitude < 1e-3 then
		return nil
	end
	local hit = workspace:Raycast(rootPart.Position, offset.Unit * Config.MaxHookRange, params)
	if not hit or hasNoHookTag(hit.Instance) then
		return nil
	end
	if (hit.Position - rootPart.Position).Magnitude < Config.MinHookRange then
		return nil
	end
	return hit.Position
end

local function validateAim(rootPart: BasePart, origin: Vector3, direction: Vector3, reach: number, params: RaycastParams): Vector3?
	local aimHit = workspace:Raycast(origin, direction * reach, params)
	local aimPoint = aimHit and aimHit.Position or origin + direction * reach
	return hookPointToward(rootPart, aimPoint, params)
end

-- Nape assist: the nape of the titan closest to the crosshair, if it's within
-- NapeAssistDegrees of the aim and in range.
local function napeAssistPoint(rootPart: BasePart, origin: Vector3, direction: Vector3): Vector3?
	if not Config.NapeAssistEnabled then
		return nil
	end
	local best, bestAngle = nil, math.rad(Config.NapeAssistDegrees)
	for _, titan in ipairs(CollectionService:GetTagged(Config.TitanTag)) do
		local nape = titan:FindFirstChild(Config.NapePartName, true)
		if not (nape and nape:IsA("BasePart")) then
			continue
		end
		if (nape.Position - rootPart.Position).Magnitude > Config.MaxHookRange then
			continue
		end
		local toNape = nape.Position - origin
		local angle = math.acos(math.clamp(toNape.Unit:Dot(direction), -1, 1))
		if angle < bestAngle then
			best, bestAngle = nape.Position, angle
		end
	end
	return best
end

local function aimParams(): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = characterExclusionList()
	params.IgnoreWater = true
	return params
end

local function findHookTarget(): Vector3?
	if not root then
		return nil
	end
	local params = aimParams()

	local screenPoint = getAimScreenPoint()
	local ray = camera:ViewportPointToRay(screenPoint.X, screenPoint.Y)
	local napePoint = napeAssistPoint(root :: BasePart, ray.Origin, ray.Direction)
	if napePoint then
		local target = hookPointToward(root :: BasePart, napePoint, params)
		if target then
			return target
		end
	end

	local reach = Config.MaxHookRange + (camera.CFrame.Position - root.Position).Magnitude
	local target = validateAim(root :: BasePart, ray.Origin, ray.Direction, reach, params)
	if target or not (InputConfig.AimAssistEnabled and Settings.Get("AimAssist") and InputMode.IsGamepad()) then
		return target
	end

	-- Aim assist: try rings of directions around the crosshair, nearest first.
	local base = CFrame.lookAt(ray.Origin, ray.Origin + ray.Direction)
	local samples = InputConfig.AimAssistSamplesPerRing
	for _, ringDegrees in ipairs(InputConfig.AimAssistRingsDegrees) do
		local radius = math.rad(ringDegrees)
		for index = 0, samples - 1 do
			local angle = index / samples * 2 * math.pi
			local direction = (base * CFrame.Angles(math.sin(angle) * radius, math.cos(angle) * radius, 0)).LookVector
			target = validateAim(root :: BasePart, ray.Origin, direction, reach, params)
			if target then
				return target
			end
		end
	end
	return nil
end

-- Where to send a hook that has nothing in range to catch: full range along
-- the aim. The server flies it out and winds it back in.
local function missPoint(): Vector3?
	if not root then
		return nil
	end
	local screenPoint = getAimScreenPoint()
	local ray = camera:ViewportPointToRay(screenPoint.X, screenPoint.Y)
	local aimHit = workspace:Raycast(ray.Origin, ray.Direction * 2000, aimParams())
	local aimPoint = aimHit and aimHit.Position or ray.Origin + ray.Direction * 2000
	local offset = aimPoint - root.Position
	if offset.Magnitude < 1e-3 then
		return nil
	end
	return root.Position + offset.Unit * Config.MaxHookRange
end

-- Input -----------------------------------------------------------------------

local function handleHook(side: string, inputState: Enum.UserInputState)
	if inputState == Enum.UserInputState.Begin then
		if Settings.IsMenuOpen() then
			return Enum.ContextActionResult.Pass
		end
		held[side] = true
		-- Always fire: a hook with nothing to catch still flies out and back.
		local target = findHookTarget() or missPoint()
		if target then
			fireHookRemote:FireServer(side, target)
			-- Start drawing the hook now (AOT_HookVisualsClient); the server's
			-- answer follows. Local-only attributes: they never replicate.
			local gas = character and character:GetAttribute(Config.GasAttribute) or 0
			if character and gas > 0 and not character:GetAttribute(Config.GrabbedAttribute) then
				character:SetAttribute("ODM_PredictTarget_" .. side, target)
				character:SetAttribute("ODM_PredictShot_" .. side, (character:GetAttribute("ODM_PredictShot_" .. side) or 0) + 1)
			end
		end
	elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
		if held[side] then
			held[side] = false
			releaseHookRemote:FireServer(side)
		end
	end
	return Enum.ContextActionResult.Sink
end

local Bindings = InputConfig.Bindings

ContextActionService:BindAction("ODM_LeftHook", function(_, inputState)
	return handleHook("Left", inputState)
end, true, table.unpack(Bindings.LeftHook))

ContextActionService:BindAction("ODM_RightHook", function(_, inputState)
	return handleHook("Right", inputState)
end, true, table.unpack(Bindings.RightHook))

ContextActionService:BindAction("ODM_Boost", function(_, inputState, input)
	local key = input.KeyCode ~= Enum.KeyCode.Unknown and input.KeyCode or input.UserInputType
	boostInputs[key] = (inputState == Enum.UserInputState.Begin and not Settings.IsMenuOpen()) or nil
	boostHeld = next(boostInputs) ~= nil
	-- Pass so Space / A still jump when standing on the ground.
	return Enum.ContextActionResult.Pass
end, true, table.unpack(Bindings.Boost))

-- Hooks that are attached and still held (forward-declared helper below).
local activeAnchors: () -> { Attachment }

local function canUseGear(): boolean
	return character ~= nil and humanoid ~= nil and root ~= nil and humanoid.Health > 0
		and not Settings.IsMenuOpen()
		and not (character :: Model):GetAttribute(Config.GrabbedAttribute)
end

local function handleDash(inputState: Enum.UserInputState)
	if inputState ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end
	if not canUseGear() then
		return Enum.ContextActionResult.Pass
	end
	local now = os.clock()
	local gas = (character :: Model):GetAttribute(Config.GasAttribute) or 0
	local airborne = (humanoid :: Humanoid).FloorMaterial == Enum.Material.Air
	if now < nextDashAt or gas < Config.DashGasCost or not (airborne or #activeAnchors() > 0) then
		return Enum.ContextActionResult.Sink
	end
	nextDashAt = now + Config.DashCooldown
	local direction = camera.CFrame.LookVector
	local backward = moveInput().Y < -0.5
	if backward then
		direction = -direction
	end
	local rootPart = root :: BasePart
	rootPart.AssemblyLinearVelocity = Physics.Dash(rootPart.AssemblyLinearVelocity, direction, Config)
	dashRemote:FireServer(backward)
	return Enum.ContextActionResult.Sink
end

local function handleReelIn(inputState: Enum.UserInputState)
	if inputState ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end
	if not canUseGear() then
		return Enum.ContextActionResult.Pass
	end
	local now = os.clock()
	local anchors = activeAnchors()
	if now < nextReelInAt or #anchors == 0 then
		return Enum.ContextActionResult.Sink
	end
	local rootPart = root :: BasePart
	local toward = Vector3.zero
	for _, anchor in ipairs(anchors) do
		local offset = anchor.WorldPosition - rootPart.Position
		if offset.Magnitude > 1e-3 then
			toward += offset.Unit
		end
	end
	if toward.Magnitude < 1e-3 then
		return Enum.ContextActionResult.Sink
	end
	nextReelInAt = now + Config.ReelInCooldown
	if (humanoid :: Humanoid).FloorMaterial ~= Enum.Material.Air then
		(humanoid :: Humanoid):ChangeState(Enum.HumanoidStateType.Freefall)
	end
	rootPart.AssemblyLinearVelocity = Physics.ReelIn(rootPart.AssemblyLinearVelocity, toward.Unit, Config)
	return Enum.ContextActionResult.Sink
end

-- High priority so Left Shift dashes instead of toggling shift lock.
ContextActionService:BindActionAtPriority("ODM_Dash", function(_, inputState)
	return handleDash(inputState)
end, true, Enum.ContextActionPriority.High.Value, table.unpack(Bindings.Dash))

ContextActionService:BindAction("ODM_ReelIn", function(_, inputState)
	return handleReelIn(inputState)
end, true, table.unpack(Bindings.ReelIn))

ContextActionService:SetTitle("ODM_Dash", "DASH")
ContextActionService:SetTitle("ODM_ReelIn", "REEL")
ContextActionService:SetPosition("ODM_Dash", UDim2.new(1, -300, 1, -200))
ContextActionService:SetPosition("ODM_ReelIn", UDim2.new(1, -160, 1, -270))

ContextActionService:SetTitle("ODM_LeftHook", "L")
ContextActionService:SetTitle("ODM_RightHook", "R")
ContextActionService:SetTitle("ODM_Boost", "GAS")
ContextActionService:SetPosition("ODM_LeftHook", UDim2.new(1, -230, 1, -150))
ContextActionService:SetPosition("ODM_RightHook", UDim2.new(1, -160, 1, -200))
ContextActionService:SetPosition("ODM_Boost", UDim2.new(1, -230, 1, -230))

-- Character lifecycle -----------------------------------------------------------

local function setBoost(active: boolean)
	if active ~= sentBoost then
		sentBoost = active
		boostRemote:FireServer(active)
	end
end

local function onCharacterAdded(newCharacter: Model)
	character = newCharacter
	humanoid = newCharacter:WaitForChild("Humanoid") :: Humanoid
	root = newCharacter:WaitForChild("HumanoidRootPart") :: BasePart
	stateFolder = newCharacter:WaitForChild(Config.StateFolderName, 10) :: Folder?
	held.Left, held.Right = false, false
	boostHeld = false
	table.clear(boostInputs)
	sentBoost = false
	table.clear(ropeLengths)
	nextDashAt, nextReelInAt = 0, 0
	if not stateFolder then
		warn("[AOT ODM] ODM_State folder missing; is AOT_ODMMovementServer installed?")
	end
end

player.CharacterAdded:Connect(onCharacterAdded)

-- Opening the menu lets go of everything.
player:GetAttributeChangedSignal("AOT_MenuOpen"):Connect(function()
	if not Settings.IsMenuOpen() then
		return
	end
	for _, side in ipairs(Config.Sides) do
		if held[side] then
			held[side] = false
			releaseHookRemote:FireServer(side)
		end
	end
	table.clear(boostInputs)
	boostHeld = false
end)
if player.Character then
	task.spawn(onCharacterAdded, player.Character)
end

-- Alt-tab while holding a key may never send the key-up: let go of everything.
UserInputService.WindowFocusReleased:Connect(function()
	for _, side in ipairs(Config.Sides) do
		if held[side] then
			held[side] = false
			releaseHookRemote:FireServer(side)
		end
	end
	table.clear(boostInputs)
	boostHeld = false
end)

-- Per-frame movement ----------------------------------------------------------

function activeAnchors(): { Attachment }
	local anchors = {}
	if not stateFolder then
		return anchors
	end
	for _, side in ipairs(Config.Sides) do
		local value = stateFolder:FindFirstChild(side .. "Anchor")
		local anchor = value and value.Value
		-- Only pull while the button is still held; the server's release may
		-- still be in flight.
		if held[side] and anchor and anchor:IsA("Attachment") and anchor.Parent then
			table.insert(anchors, anchor)
		end
	end
	return anchors
end

RunService.Heartbeat:Connect(function(dt)
	-- HUD updates run even when the character is missing.
	local gas = character and character:GetAttribute(Config.GasAttribute) or 0
	local maxGas = character and character:GetAttribute(Config.MaxGasAttribute) or Config.MaxGas
	local gasFraction = math.clamp(gas / maxGas, 0, 1)
	gasFill.Size = UDim2.fromScale(gasFraction, 1)
	gasFill.BackgroundColor3 = gasFraction > 0.2 and GAS_COLOR or GAS_LOW_COLOR
	tank.BackgroundColor3 = gasFill.BackgroundColor3
	local gasText = ("GAS  %d%%"):format(math.floor(gasFraction * 100 + 0.5))
	if character and #activeAnchors() > 0 then
		local wait = nextReelInAt - os.clock()
		gasText ..= if wait > 0 then ("     REEL IN %.1fs"):format(wait) else "     REEL IN READY"
	end
	gasLabel.Text = gasText

	local target = findHookTarget()
	local aimPoint = getAimScreenPoint()
	if target and InputMode.IsGamepad() then
		-- Show where aim assist will actually hook.
		local screen, onScreen = camera:WorldToViewportPoint(target)
		if onScreen then
			aimPoint = Vector2.new(screen.X, screen.Y)
		end
	end
	crosshair.Position = UDim2.fromOffset(aimPoint.X, aimPoint.Y)
	crosshair.BackgroundColor3 = target and IN_RANGE_COLOR or OUT_OF_RANGE_COLOR

	if not (character and humanoid and root) or humanoid.Health <= 0 then
		setBoost(false)
		return
	end
	if character:GetAttribute(Config.GrabbedAttribute) then
		setBoost(false) -- held by a Titan: the server moves the character
		return
	end

	local anchors = activeAnchors()
	local hooked = #anchors > 0
	local airborne = humanoid.FloorMaterial == Enum.Material.Air
	local hasGas = gas > 0
	local boosting = boostHeld and hasGas and (airborne or hooked)
	setBoost(boosting)

	-- Forget rope lengths for anchors that are gone.
	for anchor in pairs(ropeLengths) do
		if not table.find(anchors, anchor) then
			ropeLengths[anchor] = nil
		end
	end

	if hooked and not airborne then
		-- Leave the ground so the Humanoid stops applying walking friction.
		humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	end

	if hooked or boosting then
		local inputAnchors = {}
		for index, anchor in ipairs(anchors) do
			local position = anchor.WorldPosition
			ropeLengths[anchor] = ropeLengths[anchor] or (position - root.Position).Magnitude
			inputAnchors[index] = { position = position, ropeLength = ropeLengths[anchor] }
		end

		local move = moveInput()
		local steer = (hooked and airborne and move.Magnitude > 0.05) and Vector3.new(move.X, move.Y, 0) or nil

		local velocity, lengths = Physics.Step({
			position = root.Position,
			velocity = root.AssemblyLinearVelocity,
			anchors = inputAnchors,
			boostDirection = boosting and camera.CFrame.LookVector or nil,
			steer = steer,
			steerRight = camera.CFrame.RightVector,
			hasGas = hasGas,
			dt = dt,
		}, Config)

		root.AssemblyLinearVelocity = velocity
		for index, anchor in ipairs(anchors) do
			ropeLengths[anchor] = lengths[index]
		end
	end

	-- Widen the field of view with speed while flying.
	local speed = root.AssemblyLinearVelocity.Magnitude
	local speedFraction = (airborne and Settings.Get("SpeedEffects")) and math.clamp(speed / Config.MaxSpeed, 0, 1) or 0
	local targetFov = Config.BaseFieldOfView + (Config.MaxFieldOfView - Config.BaseFieldOfView) * speedFraction
	local blend = math.clamp(Config.FieldOfViewLerpPerSecond * dt, 0, 1)
	camera.FieldOfView += (targetFov - camera.FieldOfView) * blend
end)
