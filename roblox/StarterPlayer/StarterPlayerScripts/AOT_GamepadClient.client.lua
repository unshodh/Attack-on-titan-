-- AOT controller extras: rumble and on-screen button hints.
-- LocalScript: StarterPlayer/StarterPlayerScripts/AOT_GamepadClient
-- Requires: ReplicatedStorage/AOT_Shared/AOT_InputConfig, AOT_InputMode,
--           AOT_ODMConfig, AOT_CombatConfig
--
-- Only active while the player is using a controller (AOT_InputMode). The
-- button layout itself lives in AOT_InputConfig.Bindings and is bound by the
-- ODM and combat clients; this script only adds feedback.
--
-- Rumble is driven by state other systems already replicate:
--   * own ODM_State anchors set         -> hook attach pulse
--   * own AOT_SlashAt attribute         -> slash pulse
--   * Combat_Feedback remote (own hits) -> hit / nape kill / broken blade pulses
--   * own ODM_Boosting attribute        -> light buzz while boosting
--   * own AOT_Grabbed attribute         -> heavy pulsing while grabbed
--   * walking Titans nearby             -> ground tremor
-- D-pad down turns rumble on and off. Rumble, button hints and aim assist are
-- player settings (AOT_Settings), saved with the player's data.

local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local HapticService = game:GetService("HapticService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local shared = ReplicatedStorage:WaitForChild("AOT_Shared")
local InputConfig = require(shared:WaitForChild("AOT_InputConfig"))
local InputMode = require(shared:WaitForChild("AOT_InputMode"))
local ODMConfig = require(shared:WaitForChild("AOT_ODMConfig"))
local CombatConfig = require(shared:WaitForChild("AOT_CombatConfig"))
local Settings = require(shared:WaitForChild("AOT_Settings"))

local player = Players.LocalPlayer
local Rumble = InputConfig.Rumble

local function rumbleOn(): boolean
	return InputConfig.RumbleEnabledByDefault and Settings.Get("Rumble") == true
end
local windowFocused = true

-- Rumble ------------------------------------------------------------------------

type Pulse = { motor: Enum.VibrationMotor, strength: number, endsAt: number }
local pulses: { Pulse } = {}

local function pulse(spec)
	if not spec or not rumbleOn() or not InputMode.IsGamepad() then
		return
	end
	table.insert(pulses, {
		motor = (Enum.VibrationMotor :: any)[spec.motor],
		strength = spec.strength,
		endsAt = os.clock() + spec.duration,
	})
end

local MOTORS = { Enum.VibrationMotor.Large, Enum.VibrationMotor.Small }
local sent: { [Enum.VibrationMotor]: number } = {}
local motorPad: Enum.UserInputType? = nil
local supported: { [Enum.VibrationMotor]: boolean } = {}

local function setPad(pad: Enum.UserInputType)
	if pad == motorPad then
		return
	end
	-- Silence the old pad before switching.
	if motorPad then
		for _, motor in ipairs(MOTORS) do
			if supported[motor] then
				HapticService:SetMotor(motorPad, motor, 0)
			end
		end
	end
	motorPad = pad
	table.clear(sent)
	local vibrates = HapticService:IsVibrationSupported(pad)
	for _, motor in ipairs(MOTORS) do
		supported[motor] = vibrates and HapticService:IsMotorSupported(pad, motor)
	end
end

local function applyMotors(levels: { [Enum.VibrationMotor]: number })
	setPad(InputMode.LastGamepad())
	for _, motor in ipairs(MOTORS) do
		local level = math.clamp(levels[motor] or 0, 0, 1)
		local previous = sent[motor] or 0
		if supported[motor] and (math.abs(level - previous) > 0.02 or (level == 0 and previous ~= 0)) then
			HapticService:SetMotor(motorPad :: Enum.UserInputType, motor, level)
			sent[motor] = level
		end
	end
end

-- Titan tremor: the nearest walking Titan sets the strength.
local titanHeights: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

local function titanTremor(root: BasePart): number
	local strongest = 0
	for _, titan in ipairs(CollectionService:GetTagged(CombatConfig.TitanTag)) do
		if not titan:IsA("Model")
			or titan:GetAttribute(CombatConfig.DeadAttribute) == true
			or titan:GetAttribute(CombatConfig.TrainingDummyAttribute) == true
			or not titan:IsDescendantOf(workspace)
		then
			continue
		end
		local titanRoot = titan:FindFirstChild("HumanoidRootPart")
		if not titanRoot or not titanRoot:IsA("BasePart") then
			continue
		end
		local velocity = titanRoot.AssemblyLinearVelocity
		if Vector3.new(velocity.X, 0, velocity.Z).Magnitude < 2 then
			continue
		end
		local distance = (titanRoot.Position - root.Position).Magnitude
		if distance < InputConfig.RumbleTitanRange then
			local height = titanHeights[titan]
			if not height then
				height = titan:GetExtentsSize().Y
				titanHeights[titan] = height
			end
			local falloff = 1 - distance / InputConfig.RumbleTitanRange
			strongest = math.max(strongest, InputConfig.RumbleTitanStrength * (height / 30) * falloff * falloff)
		end
	end
	return strongest
end

RunService.Heartbeat:Connect(function()
	local now = os.clock()
	local levels = { [Enum.VibrationMotor.Large] = 0, [Enum.VibrationMotor.Small] = 0 }

	for index = #pulses, 1, -1 do
		local active = pulses[index]
		if now >= active.endsAt then
			table.remove(pulses, index)
		else
			levels[active.motor] = math.max(levels[active.motor], active.strength)
		end
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if character and humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		local large = Enum.VibrationMotor.Large
		local small = Enum.VibrationMotor.Small
		if character:GetAttribute(ODMConfig.GrabbedAttribute) then
			levels[large] = math.max(levels[large], InputConfig.RumbleGrabbedStrength * (0.6 + 0.4 * math.sin(now * 9)))
		end
		if character:GetAttribute(ODMConfig.BoostingAttribute) then
			levels[small] = math.max(levels[small], InputConfig.RumbleBoostStrength)
		end
		levels[large] = math.max(levels[large], titanTremor(root))
	end

	if not (rumbleOn() and windowFocused and InputMode.IsGamepad() and not Settings.IsMenuOpen()) then
		table.clear(pulses)
		levels[Enum.VibrationMotor.Large] = 0
		levels[Enum.VibrationMotor.Small] = 0
	end
	applyMotors(levels)
end)

UserInputService.WindowFocusReleased:Connect(function()
	windowFocused = false
end)
UserInputService.WindowFocused:Connect(function()
	windowFocused = true
end)

-- Own hooks and slashes --------------------------------------------------------------

local function setupCharacter(character: Model)
	local connections = {}
	table.insert(connections, character:GetAttributeChangedSignal(CombatConfig.SlashAttribute):Connect(function()
		pulse(Rumble.Slash)
	end))
	task.spawn(function()
		local stateFolder = character:WaitForChild(ODMConfig.StateFolderName, 15)
		if not stateFolder then
			return
		end
		for _, side in ipairs(ODMConfig.Sides) do
			local value = stateFolder:WaitForChild(side .. "Anchor", 5)
			if value and value:IsA("ObjectValue") then
				table.insert(connections, value.Changed:Connect(function(anchor)
					if anchor then
						pulse(Rumble.HookAttach)
					end
				end))
			end
		end
	end)
	character.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			for _, connection in ipairs(connections) do
				connection:Disconnect()
			end
		end
	end)
end

player.CharacterAdded:Connect(setupCharacter)
if player.Character then
	setupCharacter(player.Character)
end

task.spawn(function()
	local remotes = ReplicatedStorage:WaitForChild(CombatConfig.RemotesFolderName)
	local feedback = remotes:WaitForChild(CombatConfig.FeedbackRemote)
	local Feedback = CombatConfig.Feedback
	local specs = {
		[Feedback.NapeKill] = Rumble.NapeKill,
		[Feedback.NapeHit] = Rumble.NapeHit,
		[Feedback.LimbHit] = Rumble.LimbHit,
		[Feedback.BodyHit] = Rumble.BodyHit,
		[Feedback.BladeBroken] = Rumble.BladeBroken,
	}
	feedback.OnClientEvent:Connect(function(kind: string)
		pulse(specs[kind])
	end)
end)

-- Button hints ---------------------------------------------------------------------------

local FALLBACK_NAMES = {
	[Enum.KeyCode.ButtonA] = "A",
	[Enum.KeyCode.ButtonB] = "B",
	[Enum.KeyCode.ButtonX] = "X",
	[Enum.KeyCode.ButtonY] = "Y",
	[Enum.KeyCode.ButtonL1] = "LB",
	[Enum.KeyCode.ButtonR1] = "RB",
	[Enum.KeyCode.ButtonL2] = "LT",
	[Enum.KeyCode.ButtonR2] = "RT",
	[Enum.KeyCode.ButtonL3] = "LS",
	[Enum.KeyCode.ButtonDPadDown] = "D-pad Down",
	[Enum.KeyCode.ButtonDPadUp] = "D-pad Up",
}

-- The first gamepad key bound to an action.
local function padKey(action: string): Enum.KeyCode?
	for _, key in ipairs(InputConfig.Bindings[action] or {}) do
		if typeof(key) == "EnumItem" and key.EnumType == Enum.KeyCode and key.Name:sub(1, 6) == "Button" then
			return key
		end
	end
	return nil
end

local hud = Instance.new("ScreenGui")
hud.Name = "AOT_ControllerHints"
hud.ResetOnSpawn = false
hud.IgnoreGuiInset = true
hud.Parent = player:WaitForChild("PlayerGui")

local list = Instance.new("Frame")
list.Name = "Hints"
list.AnchorPoint = Vector2.new(1, 1)
list.Position = UDim2.new(1, -24, 1, -24)
list.Size = UDim2.fromOffset(240, 0)
list.AutomaticSize = Enum.AutomaticSize.Y
list.BackgroundTransparency = 1
list.Parent = hud

local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Vertical
layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local function glyph(key: Enum.KeyCode, parent: Instance, order: number)
	local ok, image = pcall(function()
		return UserInputService:GetImageForKeyCode(key)
	end)
	if ok and typeof(image) == "string" and image ~= "" then
		local icon = Instance.new("ImageLabel")
		icon.Size = UDim2.fromOffset(30, 30)
		icon.BackgroundTransparency = 1
		icon.Image = image
		icon.LayoutOrder = order
		icon.Parent = parent
	else
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromOffset(0, 30)
		label.AutomaticSize = Enum.AutomaticSize.X
		label.BackgroundColor3 = Color3.fromRGB(235, 235, 235)
		label.TextColor3 = Color3.fromRGB(20, 20, 22)
		label.Font = Enum.Font.GothamBold
		label.TextSize = 16
		label.Text = " " .. (FALLBACK_NAMES[key] or key.Name) .. " "
		label.LayoutOrder = order
		label.Parent = parent
		Instance.new("UICorner", label).CornerRadius = UDim.new(0, 6)
	end
end

local function hintRow(keys: { Enum.KeyCode }, text: string, order: number): TextLabel?
	if #keys == 0 then
		return nil
	end
	local row = Instance.new("Frame")
	row.Size = UDim2.fromOffset(0, 30)
	row.AutomaticSize = Enum.AutomaticSize.X
	row.BackgroundTransparency = 1
	row.LayoutOrder = order
	row.Parent = list
	local rowLayout = Instance.new("UIListLayout")
	rowLayout.FillDirection = Enum.FillDirection.Horizontal
	rowLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	rowLayout.Padding = UDim.new(0, 6)
	rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rowLayout.Parent = row
	for index, key in ipairs(keys) do
		glyph(key, row, index)
	end
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromOffset(0, 30)
	label.AutomaticSize = Enum.AutomaticSize.X
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 18
	label.TextColor3 = Color3.fromRGB(240, 240, 240)
	label.TextStrokeTransparency = 0.5
	label.Text = text
	label.LayoutOrder = 100
	label.Parent = row
	return label
end

local function keysFor(...: string): { Enum.KeyCode }
	local keys = {}
	for _, action in ipairs({ ... }) do
		local key = padKey(action)
		if key then
			table.insert(keys, key)
		end
	end
	return keys
end

hintRow(keysFor("LeftHook", "RightHook"), "Hooks (hold)", 1)
hintRow(keysFor("Boost"), "Gas", 2)
hintRow(keysFor("Dash"), "Dash", 3)
hintRow(keysFor("ReelIn"), "Reel In", 4)
hintRow(keysFor("Slash"), "Cut", 5)
hintRow(keysFor("Reload"), "Reload", 6)
hintRow(keysFor("Menu"), "Menu", 8)
local rumbleLabel = hintRow(keysFor("ToggleRumble"), "", 7)

local function refreshHints()
	hud.Enabled = InputConfig.ShowControllerHints
		and Settings.Get("ControllerHints") == true
		and InputMode.IsGamepad()
		and not Settings.IsMenuOpen()
	if rumbleLabel then
		rumbleLabel.Text = rumbleOn() and "Rumble: on" or "Rumble: off"
	end
end

InputMode.Changed:Connect(refreshHints)
Settings.Changed:Connect(refreshHints)
player:GetAttributeChangedSignal("AOT_MenuOpen"):Connect(refreshHints)
refreshHints()

-- Rumble toggle ------------------------------------------------------------------------

ContextActionService:BindAction("AOT_ToggleRumble", function(_, inputState)
	if Settings.IsMenuOpen() then
		return Enum.ContextActionResult.Pass -- the D-pad navigates the menu
	end
	if inputState == Enum.UserInputState.Begin and not Settings.IsMenuOpen() then
		Settings.Set("Rumble", not Settings.Get("Rumble"))
		if rumbleOn() then
			pulse({ motor = "Small", strength = 0.4, duration = 0.12 }) -- confirm it works
		end
	end
	return Enum.ContextActionResult.Sink
end, false, table.unpack(InputConfig.Bindings.ToggleRumble))
