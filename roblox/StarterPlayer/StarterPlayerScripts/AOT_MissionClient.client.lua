-- AOT mission HUD.
-- LocalScript: StarterPlayer/StarterPlayerScripts/AOT_MissionClient
-- Requires: ReplicatedStorage/AOT_Shared/AOT_MissionConfig
--           ReplicatedStorage/AOT_MissionState (created by AOT_MissionService)
-- Shows the mission panel (title, objective, progress, timer, squad lives)
-- and a banner when a mission starts or ends. Display only: all mission
-- state comes from the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("AOT_Shared"):WaitForChild("AOT_MissionConfig"))
local Phases = Config.Phases
local state = ReplicatedStorage:WaitForChild(Config.StateFolderName)
local player = Players.LocalPlayer

local WHITE = Color3.fromRGB(240, 240, 240)
local GOLD = Color3.fromRGB(255, 205, 90)
local RED = Color3.fromRGB(230, 80, 70)
local MUTED = Color3.fromRGB(190, 190, 190)

-- Layout ----------------------------------------------------------------------

local gui = Instance.new("ScreenGui")
gui.Name = "AOT_MissionHud"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0)
panel.Position = UDim2.new(0.5, 0, 0, 8)
panel.Size = UDim2.fromOffset(380, 92)
panel.BackgroundColor3 = Color3.fromRGB(18, 18, 20)
panel.BackgroundTransparency = 0.35
panel.BorderSizePixel = 0
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 8)
local padding = Instance.new("UIPadding", panel)
padding.PaddingLeft = UDim.new(0, 12)
padding.PaddingRight = UDim.new(0, 12)
padding.PaddingTop = UDim.new(0, 8)

local function label(name: string, y: number, size: number, font: Enum.Font, xAlign: Enum.TextXAlignment): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.Position = UDim2.fromOffset(0, y)
	l.Size = UDim2.new(1, 0, 0, size + 4)
	l.BackgroundTransparency = 1
	l.Font = font
	l.TextSize = size
	l.TextColor3 = WHITE
	l.TextXAlignment = xAlign
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Parent = panel
	return l
end

local titleLabel = label("Title", 0, 17, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
local timerLabel = label("Timer", 0, 17, Enum.Font.GothamBold, Enum.TextXAlignment.Right)
local objectiveLabel = label("Objective", 24, 14, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)
local livesLabel = label("Lives", 24, 14, Enum.Font.GothamMedium, Enum.TextXAlignment.Right)
local statusLabel = label("Status", 62, 13, Enum.Font.Gotham, Enum.TextXAlignment.Left)
statusLabel.TextColor3 = MUTED

local barBack = Instance.new("Frame")
barBack.Name = "ProgressBar"
barBack.Position = UDim2.fromOffset(0, 46)
barBack.Size = UDim2.new(1, 0, 0, 8)
barBack.BackgroundColor3 = Color3.fromRGB(50, 50, 54)
barBack.BorderSizePixel = 0
barBack.Parent = panel
Instance.new("UICorner", barBack).CornerRadius = UDim.new(1, 0)
local barFill = Instance.new("Frame")
barFill.Name = "Fill"
barFill.Size = UDim2.fromScale(0, 1)
barFill.BackgroundColor3 = GOLD
barFill.BorderSizePixel = 0
barFill.Parent = barBack
Instance.new("UICorner", barFill).CornerRadius = UDim.new(1, 0)

local banner = Instance.new("TextLabel")
banner.Name = "Banner"
banner.AnchorPoint = Vector2.new(0.5, 0.5)
banner.Position = UDim2.fromScale(0.5, 0.28)
banner.Size = UDim2.fromOffset(700, 60)
banner.BackgroundTransparency = 1
banner.Font = Enum.Font.GothamBlack
banner.TextSize = 40
banner.TextStrokeTransparency = 0.3
banner.TextTransparency = 1
banner.Parent = gui

local subBanner = banner:Clone()
subBanner.Name = "SubBanner"
subBanner.Size = UDim2.fromOffset(700, 30)
subBanner.Font = Enum.Font.GothamMedium
subBanner.TextSize = 18
subBanner.TextWrapped = true
subBanner.Parent = gui
subBanner.Position = UDim2.new(0.5, 0, 0.28, 44)

local bannerTweens = {}

local function showBanner(text: string, sub: string, color: Color3)
	for _, tween in ipairs(bannerTweens) do
		tween:Cancel()
	end
	table.clear(bannerTweens)
	banner.Text, subBanner.Text = text, sub
	banner.TextColor3, subBanner.TextColor3 = color, WHITE
	local info = TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 3.5)
	for _, l in ipairs({ banner, subBanner }) do
		l.TextTransparency = 0
		l.TextStrokeTransparency = 0.3
		local tween = TweenService:Create(l, info, { TextTransparency = 1, TextStrokeTransparency = 1 })
		tween:Play()
		table.insert(bannerTweens, tween)
	end
end

-- Banners on phase changes -----------------------------------------------------------

local function onPhaseChanged()
	local phase = state:GetAttribute("Phase")
	if phase == Phases.Active then
		showBanner(string.upper(state:GetAttribute("MissionTitle") or "Mission"), state:GetAttribute("Briefing") or "", GOLD)
	elseif phase == Phases.Result then
		local success = state:GetAttribute("Result") == "Success"
		showBanner(success and "MISSION COMPLETE" or "MISSION FAILED", state:GetAttribute("Status") or "", success and GOLD or RED)
	end
end
state:GetAttributeChangedSignal("Phase"):Connect(onPhaseChanged)

-- Panel ---------------------------------------------------------------------------

local function formatTime(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	return ("%d:%02d"):format(seconds // 60, seconds % 60)
end

RunService.Heartbeat:Connect(function()
	local phase = state:GetAttribute("Phase")
	local title = state:GetAttribute("MissionTitle") or ""
	local endsAt = state:GetAttribute("PhaseEndsAt") or 0
	local remaining = endsAt - workspace:GetServerTimeNow()
	local progress = state:GetAttribute("Progress") or 0
	local goal = state:GetAttribute("Goal") or 0
	local status = state:GetAttribute("Status") or ""

	if phase == Phases.Active then
		titleLabel.Text = title
		timerLabel.Text = formatTime(remaining)
		timerLabel.TextColor3 = remaining <= 30 and RED or WHITE
		local objectiveName = state:GetAttribute("ObjectiveLabel") or ""
		if state:GetAttribute("ProgressAsPercent") then
			objectiveLabel.Text = ("%s  %d%%"):format(objectiveName, math.floor(progress / math.max(goal, 1) * 100))
		else
			objectiveLabel.Text = ("%s  %d / %d"):format(objectiveName, math.floor(progress), goal)
		end
		local lives = state:GetAttribute("Lives") or 0
		livesLabel.Text = ("Squad lives  %d"):format(lives)
		livesLabel.TextColor3 = lives <= 1 and RED or WHITE
		barBack.Visible = true
		barFill.Size = UDim2.fromScale(goal > 0 and math.clamp(progress / goal, 0, 1) or 0, 1)
	elseif phase == Phases.Result then
		local success = state:GetAttribute("Result") == "Success"
		titleLabel.Text = success and "Mission complete" or "Mission failed"
		timerLabel.Text = ""
		objectiveLabel.Text = title
		livesLabel.Text = ""
		barBack.Visible = false
	else
		titleLabel.Text = title ~= "" and ("Next: " .. title) or "Intermission"
		timerLabel.Text = formatTime(remaining)
		timerLabel.TextColor3 = WHITE
		objectiveLabel.Text = state:GetAttribute("Briefing") or ""
		livesLabel.Text = ""
		barBack.Visible = false
	end
	statusLabel.Text = status
end)
