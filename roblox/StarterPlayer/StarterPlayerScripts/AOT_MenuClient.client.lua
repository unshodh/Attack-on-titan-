-- AOT main menu, settings and controls screens.
-- LocalScript: StarterPlayer/StarterPlayerScripts/AOT_MenuClient
-- Requires: ReplicatedStorage/AOT_Shared/AOT_Settings, AOT_SettingsConfig,
--           AOT_InputConfig, AOT_InputMode
--
-- * Title screen on join: a slow camera flight over the district behind a
--   blurred backdrop, with PLAY, CUSTOMIZE, SETTINGS and CONTROLS.
-- * Reopen at any time with M, D-pad up or the MENU button (PLAY becomes
--   RESUME). The game keeps running behind it: it's multiplayer.
-- * While open, the player's movement, hooks and blades are disabled and the
--   Player attribute AOT_MenuOpen is true (read by the ODM, combat and
--   gamepad clients).
-- * Settings step through fixed choices with < and > (works with mouse,
--   touch and controller) and save automatically (AOT_Settings).
-- * CUSTOMIZE: outfit, skin tone, regiment cloak and hair, with the camera
--   on your own character so you see each change as you make it (applied by
--   the server's AOT_CharacterService).
-- * Applies the HUD size setting to every AOT HUD.
-- Controller: the stick or D-pad moves between buttons, A selects, B goes back.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local shared = ReplicatedStorage:WaitForChild("AOT_Shared")
local Settings = require(shared:WaitForChild("AOT_Settings"))
local SettingsConfig = require(shared:WaitForChild("AOT_SettingsConfig"))
local InputConfig = require(shared:WaitForChild("AOT_InputConfig"))
local InputMode = require(shared:WaitForChild("AOT_InputMode"))

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local playerGui = player:WaitForChild("PlayerGui")

local GAME_TITLE = "ATTACK ON TITAN"
local SUBTITLE = "DISTRICT 01"

-- Title-screen camera: circles the district (centred on the origin).
local ORBIT_CENTER = Vector3.new(0, 20, 0)
local ORBIT_RADIUS = 720
local ORBIT_HEIGHT = 260
local ORBIT_SPEED = 0.04 -- radians per second

-- CUSTOMIZE camera: in front of the character, framed so it stands on the
-- left of the screen with the options panel on the right.
local PREVIEW_DISTANCE = 10
local PREVIEW_HEIGHT = 1.5
local PREVIEW_SIDE = 3

local COLORS = {
	backdrop = Color3.fromRGB(10, 11, 14),
	panel = Color3.fromRGB(28, 30, 36),
	panelHover = Color3.fromRGB(44, 47, 56),
	text = Color3.fromRGB(238, 236, 230),
	dim = Color3.fromRGB(150, 150, 150),
	accent = Color3.fromRGB(205, 172, 108),
	stroke = Color3.fromRGB(70, 72, 80),
}

-- Base layout size; the whole menu scales to fit the screen.
local MENU_WIDTH = 760
local MENU_HEIGHT = 660

-- State -------------------------------------------------------------------------

local isOpen = false
local firstTime = true -- the join title screen: PLAY, camera flight, no closing with B
local currentPage = "Title"
local ignoreDeselectUntil = 0

local controls = nil
task.spawn(function()
	local ok, result = pcall(function()
		local playerModule = require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule") :: ModuleScript)
		return playerModule:GetControls()
	end)
	if ok then
		controls = result
		if isOpen then
			controls:Disable()
		end
	else
		warn("[AOT Menu] Could not reach PlayerModule controls: " .. tostring(result))
	end
end)

-- GUI helpers -----------------------------------------------------------------------

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	local instance = Instance.new(className)
	for key, value in pairs(props) do
		(instance :: any)[key] = value
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

local function corner(parent: Instance, radius: number)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end

local function label(parent: Instance, text: string, size: number, color: Color3, font: Enum.Font?, props: { [string]: any }?): TextLabel
	local l = make("TextLabel", {
		BackgroundTransparency = 1,
		Text = text,
		TextSize = size,
		TextColor3 = color,
		Font = font or Enum.Font.GothamMedium,
		Size = UDim2.new(1, 0, 0, size + 8),
	}, parent)
	for key, value in pairs(props or {}) do
		(l :: any)[key] = value
	end
	return l
end

-- A button that highlights for mouse hover and controller selection alike.
local function button(parent: Instance, text: string, size: UDim2, order: number?): TextButton
	local b = make("TextButton", {
		Size = size,
		BackgroundColor3 = COLORS.panel,
		AutoButtonColor = false,
		Text = text,
		TextColor3 = COLORS.text,
		Font = Enum.Font.GothamBold,
		TextSize = 24,
		LayoutOrder = order or 0,
	}, parent)
	corner(b, 8)
	local stroke = make("UIStroke", {
		Color = COLORS.stroke,
		Thickness = 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, b)
	local hovered, selected = false, false
	local function refresh()
		local active = hovered or selected
		b.BackgroundColor3 = active and COLORS.panelHover or COLORS.panel
		stroke.Color = active and COLORS.accent or COLORS.stroke
	end
	b.MouseEnter:Connect(function()
		hovered = true
		refresh()
	end)
	b.MouseLeave:Connect(function()
		hovered = false
		refresh()
	end)
	b.SelectionGained:Connect(function()
		selected = true
		refresh()
	end)
	b.SelectionLost:Connect(function()
		selected = false
		refresh()
	end)
	-- The stroke is the highlight; hide Roblox's default selection box.
	b.SelectionImageObject = make("Frame", { BackgroundTransparency = 1 })
	return b
end

-- Root ----------------------------------------------------------------------------

local gui = make("ScreenGui", {
	Name = "AOT_Menu",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 50,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

local backdrop = make("Frame", {
	Name = "Backdrop",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = COLORS.backdrop,
	BackgroundTransparency = 0.35,
	BorderSizePixel = 0,
}, gui)

-- A visible Modal button frees the mouse cursor (shift-lock, first person).
make("TextButton", {
	Name = "FreeMouse",
	Size = UDim2.fromOffset(0, 0),
	BackgroundTransparency = 1,
	Text = "",
	Modal = true,
	Selectable = false,
}, gui)

local root = make("Frame", {
	Name = "Menu",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(MENU_WIDTH, MENU_HEIGHT),
	BackgroundTransparency = 1,
}, gui)
local rootScale = make("UIScale", {}, root)

local function fitToScreen()
	local viewport = camera.ViewportSize
	rootScale.Scale = math.clamp(math.min(viewport.X * 0.95 / MENU_WIDTH, viewport.Y * 0.92 / MENU_HEIGHT), 0.45, 1.6)
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fitToScreen)
fitToScreen()

local blur = make("BlurEffect", { Name = "AOT_MenuBlur", Size = 0 }, camera)

local pages: { [string]: Frame } = {}
local defaultButtons: { [string]: GuiObject } = {}

local function page(name: string, parent: Instance?): Frame
	local frame = make("Frame", {
		Name = name,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Visible = false,
	}, parent or root)
	pages[name] = frame
	return frame
end

local function pageHeader(parent: Instance, text: string)
	label(parent, text, 40, COLORS.text, Enum.Font.GothamBlack, {
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, 0, 0, 56),
	})
	make("Frame", {
		Position = UDim2.new(0.5, -60, 0, 58),
		Size = UDim2.fromOffset(120, 3),
		BackgroundColor3 = COLORS.accent,
		BorderSizePixel = 0,
	}, parent)
end

-- Title page -------------------------------------------------------------------------

local titlePage = page("Title")

label(titlePage, GAME_TITLE, 68, COLORS.text, Enum.Font.GothamBlack, {
	Position = UDim2.fromOffset(0, 70),
	Size = UDim2.new(1, 0, 0, 80),
	TextStrokeTransparency = 0.6,
})
label(titlePage, SUBTITLE, 24, COLORS.accent, Enum.Font.GothamBold, {
	Position = UDim2.fromOffset(0, 150),
})
label(titlePage, "Fan game", 16, COLORS.dim, Enum.Font.Gotham, {
	Position = UDim2.fromOffset(0, 180),
})

local titleButtons = make("Frame", {
	Position = UDim2.fromOffset(0, 226),
	Size = UDim2.new(1, 0, 0, 300),
	BackgroundTransparency = 1,
}, titlePage)
make("UIListLayout", {
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	Padding = UDim.new(0, 14),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, titleButtons)

local BIG = UDim2.fromOffset(340, 60)
local playButton = button(titleButtons, "PLAY", BIG, 1)
playButton.TextSize = 28
local customizeButton = button(titleButtons, "CUSTOMIZE", BIG, 2)
local settingsButton = button(titleButtons, "SETTINGS", BIG, 3)
local controlsButton = button(titleButtons, "CONTROLS", BIG, 4)
defaultButtons.Title = playButton

local titleHint = label(titlePage, "", 16, COLORS.dim, Enum.Font.Gotham, {
	Position = UDim2.new(0, 0, 1, -30),
})

-- Settings and Customize pages ------------------------------------------------------------
-- Both are lists of < value > rows built from AOT_SettingsConfig.List:
-- SETTINGS shows SettingsConfig.Sections, CUSTOMIZE shows CharacterSections.

local rowRefreshers: { [string]: () -> () } = {}
local order = 0

local function nextOrder(): number
	order += 1
	return order
end

local function stepSetting(setting, direction: number)
	local options = setting.Options
	local index = table.find(options, Settings.Get(setting.Key)) or 1
	if setting.Format == "onoff" then
		index = index % #options + 1 -- either arrow flips it
	elseif setting.Format == "choice" then
		index = (index - 1 + direction) % #options + 1 -- wraps around
	else
		index = math.clamp(index + direction, 1, #options)
	end
	Settings.Set(setting.Key, options[index])
end

local function inSections(setting, sections: { string }): boolean
	return table.find(sections, setting.Section) ~= nil
end

-- Builds a list page. Returns the page, its first row button (controller
-- default) and its BACK button.
local function listPage(name: string, header: string, sections: { string }, parent: Instance?): (Frame, GuiObject?, TextButton)
	local listPageFrame = page(name, parent)
	pageHeader(listPageFrame, header)

	local list = make("ScrollingFrame", {
		Position = UDim2.fromOffset(20, 80),
		Size = UDim2.new(1, -40, 1, -170),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = COLORS.accent,
		CanvasSize = UDim2.fromOffset(0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Selectable = false,
	}, listPageFrame)
	make("UIListLayout", {
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	}, list)
	make("UIPadding", { PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, list)

	local firstButton: GuiObject? = nil
	for _, section in ipairs(sections) do
		label(list, string.upper(section), 18, COLORS.accent, Enum.Font.GothamBold, {
			Size = UDim2.new(1, 0, 0, 30),
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = nextOrder(),
		})
		for _, setting in ipairs(SettingsConfig.List) do
			if setting.Section ~= section then
				continue
			end
			local row = make("Frame", {
				Name = setting.Key,
				Size = UDim2.new(1, 0, 0, 56),
				BackgroundColor3 = COLORS.panel,
				BackgroundTransparency = 0.25,
				LayoutOrder = nextOrder(),
			}, list)
			corner(row, 8)
			label(row, setting.Label, 22, COLORS.text, Enum.Font.GothamMedium, {
				Position = UDim2.fromOffset(18, 0),
				Size = UDim2.new(1, -300, 1, 0),
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			local less = button(row, "<", UDim2.fromOffset(52, 44))
			less.AnchorPoint = Vector2.new(1, 0.5)
			less.Position = UDim2.new(1, -206, 0.5, 0)
			local value = label(row, "", 22, COLORS.text, Enum.Font.GothamBold, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -66, 0.5, 0),
				Size = UDim2.fromOffset(136, 44),
				TextScaled = true,
			})
			make("UITextSizeConstraint", { MaxTextSize = 22 }, value)
			local more = button(row, ">", UDim2.fromOffset(52, 44))
			more.AnchorPoint = Vector2.new(1, 0.5)
			more.Position = UDim2.new(1, -8, 0.5, 0)
			-- Left/right on the stick moves between < and >; up/down between rows.
			less.NextSelectionRight = more
			more.NextSelectionLeft = less

			less.Activated:Connect(function()
				stepSetting(setting, -1)
			end)
			more.Activated:Connect(function()
				stepSetting(setting, 1)
			end)
			rowRefreshers[setting.Key] = function()
				local current = Settings.Get(setting.Key)
				value.Text = SettingsConfig.FormatValue(setting, current)
				if setting.Format ~= "onoff" and setting.Format ~= "choice" then
					local index = table.find(setting.Options, current) or 1
					less.TextTransparency = index == 1 and 0.7 or 0
					more.TextTransparency = index == #setting.Options and 0.7 or 0
				end
			end
			rowRefreshers[setting.Key]()
			firstButton = firstButton or more
		end
	end

	local footer = make("Frame", {
		Position = UDim2.new(0, 0, 1, -76),
		Size = UDim2.new(1, 0, 0, 60),
		BackgroundTransparency = 1,
	}, listPageFrame)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 16),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, footer)
	local resetButton = button(footer, "RESET", UDim2.fromOffset(200, 54), 1)
	resetButton.TextSize = 20
	local backButton = button(footer, "BACK", UDim2.fromOffset(200, 54), 2)

	-- RESET puts back the defaults of this page's settings only.
	resetButton.Activated:Connect(function()
		local tenFoot = GuiService:IsTenFootInterface()
		for _, setting in ipairs(SettingsConfig.List) do
			if inSections(setting, sections) then
				local default = setting.Default
				if tenFoot and setting.ConsoleDefault ~= nil then
					default = setting.ConsoleDefault
				end
				Settings.Set(setting.Key, default)
			end
		end
	end)

	defaultButtons[name] = firstButton or backButton
	return listPageFrame, firstButton, backButton
end

local _, _, settingsBack = listPage("Settings", "SETTINGS", SettingsConfig.Sections)

-- The CUSTOMIZE panel sits on the right of the screen (not in the centred
-- menu) so the character can be seen on the left.
local CUSTOMIZE_WIDTH, CUSTOMIZE_HEIGHT = 540, 600
local customizeHolder = make("Frame", {
	Name = "CustomizePanel",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -24, 0.5, 0),
	Size = UDim2.fromOffset(CUSTOMIZE_WIDTH, CUSTOMIZE_HEIGHT),
	BackgroundColor3 = COLORS.backdrop,
	BackgroundTransparency = 0.25,
	Visible = false,
}, gui)
corner(customizeHolder, 12)
local customizeScale = make("UIScale", {}, customizeHolder)
local function fitCustomize()
	local viewport = camera.ViewportSize
	customizeScale.Scale = math.clamp(math.min(viewport.X * 0.5 / CUSTOMIZE_WIDTH, viewport.Y * 0.9 / CUSTOMIZE_HEIGHT), 0.45, 1.4)
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fitCustomize)
fitCustomize()

local customizePage, _, customizeBack = listPage("Customize", "CUSTOMIZE", SettingsConfig.CharacterSections, customizeHolder)
customizePage.Position = UDim2.fromOffset(0, 12)
customizePage.Size = UDim2.new(1, 0, 1, -12)
label(customizePage, "Changes show on your character straight away.", 15, COLORS.dim, Enum.Font.Gotham, {
	Position = UDim2.new(0, 0, 1, -100),
	Size = UDim2.new(1, 0, 0, 20),
})

Settings.Changed:Connect(function(key)
	local refresh = rowRefreshers[key]
	if refresh then
		refresh()
	end
end)

-- Controls page ---------------------------------------------------------------------------

local controlsPage = page("Controls")
pageHeader(controlsPage, "CONTROLS")

local PAD_NAMES = {
	ButtonA = "A",
	ButtonB = "B",
	ButtonX = "X",
	ButtonY = "Y",
	ButtonL1 = "LB",
	ButtonR1 = "RB",
	ButtonL2 = "LT",
	ButtonR2 = "RT",
	ButtonL3 = "Left stick click",
	ButtonDPadUp = "D-pad up",
	ButtonDPadDown = "D-pad down",
	ButtonDPadLeft = "D-pad left",
	ButtonDPadRight = "D-pad right",
}
local OTHER_NAMES = {
	MouseButton1 = "Left click",
	MouseButton2 = "Right click",
	Space = "Space",
	LeftShift = "Left Shift",
}

local ACTION_LABELS = {
	{ "LeftHook", "Left hook (hold)" },
	{ "RightHook", "Right hook (hold)" },
	{ "Boost", "Gas boost (hold)" },
	{ "Dash", "Gas dash (hold S: back)" },
	{ "ReelIn", "Reel In launch (hooked)" },
	{ "Slash", "Slash" },
	{ "Reload", "Reload blades" },
	{ "ToggleRumble", "Rumble on / off" },
	{ "Menu", "Menu" },
}

local function keyNames(action: string): (string, string)
	local keyboard, pad = {}, {}
	for _, key in ipairs(InputConfig.Bindings[action] or {}) do
		local name = key.Name
		if PAD_NAMES[name] then
			table.insert(pad, PAD_NAMES[name])
		else
			table.insert(keyboard, OTHER_NAMES[name] or name)
		end
	end
	local function join(names)
		return #names > 0 and table.concat(names, " / ") or "-"
	end
	return join(keyboard), join(pad)
end

local controlsTable = make("Frame", {
	Position = UDim2.fromOffset(20, 84),
	Size = UDim2.new(1, -40, 1, -200),
	BackgroundTransparency = 1,
}, controlsPage)
make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, controlsTable)

local function controlsRow(action: string, keyboard: string, pad: string, header: boolean?)
	local row = make("Frame", {
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundColor3 = COLORS.panel,
		BackgroundTransparency = header and 1 or 0.35,
		LayoutOrder = nextOrder(),
	}, controlsTable)
	corner(row, 6)
	local color = header and COLORS.accent or COLORS.text
	local font = header and Enum.Font.GothamBold or Enum.Font.GothamMedium
	local columns = { { action, 0, 0.42 }, { keyboard, 0.42, 0.29 }, { pad, 0.71, 0.29 } }
	for _, column in ipairs(columns) do
		label(row, column[1], 18, color, font, {
			Position = UDim2.new(column[2], 14, 0, 0),
			Size = UDim2.new(column[3], -14, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Left,
		})
	end
end

controlsRow("ACTION", "KEYBOARD / MOUSE", "CONTROLLER", true)
controlsRow("Move", "W A S D", "Left stick")
controlsRow("Camera and aim", "Mouse (right-drag)", "Right stick")
controlsRow("Jump", "Space", "A")
controlsRow("Steer while hooked", "W up, S down, A D sideways", "Left stick")
for _, entry in ipairs(ACTION_LABELS) do
	local keyboard, pad = keyNames(entry[1])
	controlsRow(entry[2], keyboard, pad)
end

label(controlsPage, "Hooks aim at the crosshair. Cut the nape to kill a titan. Refill gas and blades at SUPPLY wagons.", 16, COLORS.dim, Enum.Font.Gotham, {
	Position = UDim2.new(0, 30, 1, -112),
	Size = UDim2.new(1, -60, 0, 36),
	TextWrapped = true,
})

local controlsBack = button(controlsPage, "BACK", UDim2.fromOffset(220, 54))
controlsBack.AnchorPoint = Vector2.new(0.5, 0)
controlsBack.Position = UDim2.new(0.5, 0, 1, -66)
defaultButtons.Controls = controlsBack

-- In-game MENU button (mouse and touch) ---------------------------------------------------

local hudGui = make("ScreenGui", {
	Name = "AOT_MenuButton",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
}, playerGui)
local menuButton = button(hudGui, "MENU", UDim2.fromOffset(84, 36))
menuButton.Name = "MenuButton"
menuButton.TextSize = 16
menuButton.AnchorPoint = Vector2.new(0, 0.5)
menuButton.Position = UDim2.new(0, 12, 0.42, 0)
menuButton.Selectable = false

-- Title camera flight -------------------------------------------------------------------------

local orbitAngle = 0
local orbiting = false

local function startOrbit()
	if orbiting then
		return
	end
	orbiting = true
	RunService:BindToRenderStep("AOT_MenuCamera", Enum.RenderPriority.Camera.Value + 2, function(dt)
		orbitAngle += dt * ORBIT_SPEED
		local position = ORBIT_CENTER + Vector3.new(math.cos(orbitAngle) * ORBIT_RADIUS, ORBIT_HEIGHT, math.sin(orbitAngle) * ORBIT_RADIUS)
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.lookAt(position, ORBIT_CENTER)
	end)
end

local function stopOrbit()
	if not orbiting then
		return
	end
	orbiting = false
	RunService:UnbindFromRenderStep("AOT_MenuCamera")
	camera.CameraType = Enum.CameraType.Custom
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		camera.CameraSubject = humanoid
	end
end

-- CUSTOMIZE camera: looks at the player's own character.

local previewing = false

local function startPreview(): boolean
	if previewing then
		return true
	end
	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not rootPart then
		return false
	end
	previewing = true
	RunService:BindToRenderStep("AOT_PreviewCamera", Enum.RenderPriority.Camera.Value + 3, function()
		local current = player.Character
		local part = current and current:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not part then
			return
		end
		local frame = part.CFrame
		local position = frame.Position + frame.LookVector * PREVIEW_DISTANCE + frame.UpVector * PREVIEW_HEIGHT
		local target = frame.Position + frame.UpVector * 1 - frame.RightVector * PREVIEW_SIDE
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.lookAt(position, target)
	end)
	return true
end

local function stopPreview()
	if not previewing then
		return
	end
	previewing = false
	RunService:UnbindFromRenderStep("AOT_PreviewCamera")
	if firstTime then
		return -- the title flight takes the camera back
	end
	camera.CameraType = Enum.CameraType.Custom
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		camera.CameraSubject = humanoid
	end
end

-- Open / close and navigation ----------------------------------------------------------------

local function selectDefault()
	if isOpen and InputMode.IsGamepad() then
		GuiService.SelectedObject = defaultButtons[currentPage]
	end
end

local function updateHints()
	if InputMode.IsGamepad() then
		titleHint.Text = firstTime and "A  select" or "A  select      B  back to game"
	else
		titleHint.Text = firstTime and "" or "Press M to return to the game"
	end
	menuButton.Visible = not isOpen and not InputMode.IsGamepad()
end

local function showPage(name: string)
	ignoreDeselectUntil = os.clock() + 0.3
	local customizing = name == "Customize"
	if customizing and not startPreview() then
		return -- no character yet: stay where we are
	end
	currentPage = name
	for pageName, frame in pairs(pages) do
		frame.Visible = pageName == name
	end
	customizeHolder.Visible = customizing
	root.Visible = not customizing
	if customizing then
		if orbiting then
			RunService:UnbindFromRenderStep("AOT_MenuCamera")
			orbiting = false
		end
		backdrop.BackgroundTransparency = 1
		TweenService:Create(blur, TweenInfo.new(0.2), { Size = 0 }):Play()
	else
		stopPreview()
		if firstTime then
			startOrbit()
		end
		if isOpen then
			backdrop.BackgroundTransparency = firstTime and 0.55 or 0.4
			TweenService:Create(blur, TweenInfo.new(0.2), { Size = firstTime and 8 or 14 }):Play()
		end
	end
	selectDefault()
end

local function closeMenu()
	if not isOpen then
		return
	end
	isOpen = false
	ignoreDeselectUntil = os.clock() + 0.3
	if currentPage == "Customize" then
		showPage("Title")
	end
	if firstTime then
		firstTime = false
		stopOrbit()
	end
	GuiService.SelectedObject = nil
	gui.Enabled = false
	TweenService:Create(blur, TweenInfo.new(0.25), { Size = 0 }):Play()
	player:SetAttribute(SettingsConfig.MenuOpenAttribute, false)
	if controls then
		controls:Enable()
	end
	updateHints()
end

local function openMenu()
	if isOpen then
		return
	end
	isOpen = true
	gui.Enabled = true
	player:SetAttribute(SettingsConfig.MenuOpenAttribute, true)
	if controls then
		controls:Disable()
	end
	playButton.Text = firstTime and "PLAY" or "RESUME"
	backdrop.BackgroundTransparency = firstTime and 0.55 or 0.4
	TweenService:Create(blur, TweenInfo.new(0.25), { Size = firstTime and 8 or 14 }):Play()
	if firstTime then
		startOrbit()
	end
	updateHints()
	showPage("Title")
end

local function back()
	if not isOpen then
		return
	end
	if currentPage ~= "Title" then
		showPage("Title")
	elseif not firstTime then
		closeMenu()
	end
end

playButton.Activated:Connect(closeMenu)
customizeButton.Activated:Connect(function()
	showPage("Customize")
end)
settingsButton.Activated:Connect(function()
	showPage("Settings")
end)
controlsButton.Activated:Connect(function()
	showPage("Controls")
end)
settingsBack.Activated:Connect(back)
customizeBack.Activated:Connect(back)
controlsBack.Activated:Connect(back)
menuButton.Activated:Connect(openMenu)

ContextActionService:BindAction("AOT_Menu", function(_, inputState, input)
	if inputState ~= Enum.UserInputState.Begin or UserInputService:GetFocusedTextBox() then
		return Enum.ContextActionResult.Pass
	end
	if isOpen and input.KeyCode == Enum.KeyCode.ButtonDPadUp then
		return Enum.ContextActionResult.Pass -- in the menu the D-pad moves between buttons; B or M leave
	end
	if isOpen then
		back()
		if isOpen and currentPage == "Title" and not firstTime then
			closeMenu()
		end
	else
		openMenu()
	end
	return Enum.ContextActionResult.Sink
end, false, table.unpack(InputConfig.Bindings.Menu))

-- B goes back. Roblox may also use B to leave button selection, so if the
-- selection is lost while the menu is open on a controller, put it back.
ContextActionService:BindActionAtPriority("AOT_MenuBack", function(_, inputState)
	if not isOpen then
		return Enum.ContextActionResult.Pass
	end
	if inputState == Enum.UserInputState.Begin then
		back()
	end
	return Enum.ContextActionResult.Sink
end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)

GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
	if isOpen and GuiService.SelectedObject == nil and os.clock() > ignoreDeselectUntil then
		task.defer(selectDefault)
	end
end)

InputMode.Changed:Connect(function()
	updateHints()
	if InputMode.IsGamepad() then
		selectDefault()
	end
end)

-- HUD size ------------------------------------------------------------------------------------
-- Every AOT HUD element gets a UIScale. Named layout elements also have their
-- pixel offsets from the screen edge scaled, so neighbours don't overlap.
-- The crosshair is left alone (it is positioned in screen pixels).

local HUD_GUIS = {
	AOT_ODMHud = true,
	AOT_CombatHud = true,
	AOT_ProgressionHud = true,
	AOT_ControllerHints = true,
	AOT_MenuButton = true,
}
local NOT_SCALED = { Crosshair = true }

type Scaled = { scale: UIScale, basePosition: UDim2? }
local scaled: { [GuiObject]: Scaled } = setmetatable({}, { __mode = "k" }) :: any

local function applyScale(object: GuiObject, entry: Scaled)
	local factor = Settings.Get("HudScale") / 100
	entry.scale.Scale = factor
	local base = entry.basePosition
	if base then
		object.Position = UDim2.new(base.X.Scale, base.X.Offset * factor, base.Y.Scale, base.Y.Offset * factor)
	end
end

local function trackHudChild(child: Instance)
	if not child:IsA("GuiObject") or NOT_SCALED[child.Name] or scaled[child] then
		return
	end
	local uiScale = make("UIScale", { Name = "AOT_HudScale" }, child)
	-- Unnamed elements are short-lived popups whose position is tweened by
	-- their own script; they only get the size scale.
	local isLayout = child.Name ~= child.ClassName
	local entry = { scale = uiScale, basePosition = isLayout and child.Position or nil }
	scaled[child] = entry
	applyScale(child, entry)
end

local function trackHudGui(screen: Instance)
	if not (screen:IsA("ScreenGui") and HUD_GUIS[screen.Name]) then
		return
	end
	for _, child in ipairs(screen:GetChildren()) do
		trackHudChild(child)
	end
	screen.ChildAdded:Connect(function(child)
		-- Wait a frame so the creating script has set its name and position.
		task.defer(trackHudChild, child)
	end)
end

for _, screen in ipairs(playerGui:GetChildren()) do
	trackHudGui(screen)
end
playerGui.ChildAdded:Connect(trackHudGui)

Settings.Changed:Connect(function(key)
	if key == "HudScale" then
		for object, entry in pairs(scaled) do
			applyScale(object, entry)
		end
	end
end)

-- Start on the title screen ---------------------------------------------------------------------

gui.Enabled = false
openMenu()
