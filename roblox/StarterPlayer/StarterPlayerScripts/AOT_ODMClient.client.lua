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

-- HUD -------------------------------------------------------------------------

local hud = Instance.new("ScreenGui")
hud.Name = "AOT_ODMHud"
hud.ResetOnSpawn = false
hud.IgnoreGuiInset = true -- so crosshair positions match viewport coordinates
hud.Parent = player:WaitForChild("PlayerGui")

local gasBack = Instance.new("Frame")
gasBack.Name = "GasBar"
gasBack.AnchorPoint = Vector2.new(0.5, 1)
gasBack.Position = UDim2.new(0.5, 0, 1, -24)
gasBack.Size = UDim2.fromOffset(260, 10)
gasBack.BackgroundColor3 = Color3.fromRGB(20, 20, 22)
gasBack.BackgroundTransparency = 0.35
gasBack.BorderSizePixel = 0
gasBack.Parent = hud
Instance.new("UICorner", gasBack).CornerRadius = UDim.new(1, 0)

local gasFill = Instance.new("Frame")
gasFill.Name = "Fill"
gasFill.Size = UDim2.fromScale(1, 1)
gasFill.BackgroundColor3 = Color3.fromRGB(225, 230, 235)
gasFill.BorderSizePixel = 0
gasFill.Parent = gasBack
Instance.new("UICorner", gasFill).CornerRadius = UDim.new(1, 0)

local gasLabel = Instance.new("TextLabel")
gasLabel.Name = "Label"
gasLabel.AnchorPoint = Vector2.new(0.5, 1)
gasLabel.Position = UDim2.new(0.5, 0, 0, -4)
gasLabel.Size = UDim2.fromOffset(120, 16)
gasLabel.BackgroundTransparency = 1
gasLabel.Font = Enum.Font.GothamMedium
gasLabel.TextSize = 13
gasLabel.TextColor3 = Color3.fromRGB(235, 235, 235)
gasLabel.TextStrokeTransparency = 0.6
gasLabel.Text = "GAS"
gasLabel.Parent = gasBack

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

-- Mirrors the server's checks so the crosshair only shows "in range" for
-- hooks the server will accept.
local function validateAim(rootPart: BasePart, origin: Vector3, direction: Vector3, reach: number, params: RaycastParams): Vector3?
	local aimHit = workspace:Raycast(origin, direction * reach, params)
	if not aimHit or hasNoHookTag(aimHit.Instance) then
		return nil
	end

	local offset = aimHit.Position - rootPart.Position
	local distance = offset.Magnitude
	if distance < Config.MinHookRange or distance > Config.MaxHookRange then
		return nil
	end

	-- The server casts from the character, not the camera: check the same line.
	local lineHit = workspace:Raycast(rootPart.Position, offset.Unit * math.min(distance + 1, Config.MaxHookRange), params)
	if not lineHit or (lineHit.Position - aimHit.Position).Magnitude > Config.HookServerTolerance * 0.5 then
		return nil
	end
	return aimHit.Position
end

local function findHookTarget(): Vector3?
	if not root then
		return nil
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = characterExclusionList()
	params.IgnoreWater = true

	local screenPoint = getAimScreenPoint()
	local ray = camera:ViewportPointToRay(screenPoint.X, screenPoint.Y)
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

-- Input -----------------------------------------------------------------------

local function handleHook(side: string, inputState: Enum.UserInputState)
	if inputState == Enum.UserInputState.Begin then
		if Settings.IsMenuOpen() then
			return Enum.ContextActionResult.Pass
		end
		held[side] = true
		local target = findHookTarget()
		if target then
			fireHookRemote:FireServer(side, target)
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

-- Per-frame movement ----------------------------------------------------------

local function activeAnchors(): { Attachment }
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
	gasFill.BackgroundColor3 = gasFraction > 0.2 and Color3.fromRGB(225, 230, 235) or Color3.fromRGB(220, 90, 70)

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

		local velocity, lengths = Physics.Step({
			position = root.Position,
			velocity = root.AssemblyLinearVelocity,
			anchors = inputAnchors,
			boostDirection = boosting and camera.CFrame.LookVector or nil,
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
