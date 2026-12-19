-- AOT progression HUD.
-- LocalScript: StarterPlayer/StarterPlayerScripts/AOT_ProgressionClient
-- Requires: ReplicatedStorage/AOT_Shared/AOT_Progression
-- Shows rank and XP progress (bottom-left), "+XP" popups, and a promotion
-- banner with the new perk. Display only: all values come from Player
-- attributes set by AOT_ProgressionService.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Progression = require(ReplicatedStorage:WaitForChild("AOT_Shared"):WaitForChild("AOT_Progression"))
local Attributes = Progression.Attributes
local player = Players.LocalPlayer

local WHITE = Color3.fromRGB(240, 240, 240)
local GOLD = Color3.fromRGB(255, 205, 90)
local MUTED = Color3.fromRGB(180, 180, 180)

local gui = Instance.new("ScreenGui")
gui.Name = "AOT_ProgressionHud"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

-- Rank panel ------------------------------------------------------------------

local panel = Instance.new("Frame")
panel.Name = "RankPanel"
panel.AnchorPoint = Vector2.new(0, 1)
panel.Position = UDim2.new(0, 12, 1, -12)
panel.Size = UDim2.fromOffset(230, 52)
panel.BackgroundColor3 = Color3.fromRGB(18, 18, 20)
panel.BackgroundTransparency = 0.35
panel.BorderSizePixel = 0
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 8)

local rankLabel = Instance.new("TextLabel")
rankLabel.Position = UDim2.fromOffset(10, 5)
rankLabel.Size = UDim2.new(1, -20, 0, 18)
rankLabel.BackgroundTransparency = 1
rankLabel.Font = Enum.Font.GothamBold
rankLabel.TextSize = 15
rankLabel.TextColor3 = GOLD
rankLabel.TextXAlignment = Enum.TextXAlignment.Left
rankLabel.Parent = panel

local xpLabel = rankLabel:Clone()
xpLabel.Position = UDim2.fromOffset(10, 22)
xpLabel.Font = Enum.Font.Gotham
xpLabel.TextSize = 12
xpLabel.TextColor3 = MUTED
xpLabel.Parent = panel

local barBack = Instance.new("Frame")
barBack.Position = UDim2.new(0, 10, 1, -11)
barBack.Size = UDim2.new(1, -20, 0, 5)
barBack.BackgroundColor3 = Color3.fromRGB(50, 50, 54)
barBack.BorderSizePixel = 0
barBack.Parent = panel
Instance.new("UICorner", barBack).CornerRadius = UDim.new(1, 0)
local barFill = Instance.new("Frame")
barFill.Size = UDim2.fromScale(0, 1)
barFill.BackgroundColor3 = GOLD
barFill.BorderSizePixel = 0
barFill.Parent = barBack
Instance.new("UICorner", barFill).CornerRadius = UDim.new(1, 0)

local savingLabel = rankLabel:Clone()
savingLabel.Position = UDim2.new(0, 0, 0, -16)
savingLabel.Size = UDim2.new(1, 0, 0, 14)
savingLabel.Font = Enum.Font.Gotham
savingLabel.TextSize = 11
savingLabel.TextColor3 = Color3.fromRGB(230, 140, 110)
savingLabel.Text = "Progress is not being saved in this server"
savingLabel.Visible = false
savingLabel.Parent = panel

local function refresh()
	local xp = player:GetAttribute(Attributes.XP) or 0
	local rankIndex = Progression.RankIndexForXP(xp)
	local nextRank = Progression.Ranks[rankIndex + 1]
	local fraction, into, needed = Progression.RankProgress(xp)
	rankLabel.Text = Progression.Ranks[rankIndex].Name
	if nextRank then
		xpLabel.Text = ("%d / %d XP to %s"):format(into, needed, nextRank.Name)
	else
		xpLabel.Text = ("%d XP: highest rank"):format(xp)
	end
	barFill.Size = UDim2.fromScale(fraction, 1)
	savingLabel.Visible = player:GetAttribute(Attributes.Saving) == false
end

-- Popups ----------------------------------------------------------------------

local function floatText(text: string)
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0, 1)
	label.Position = UDim2.new(0, 16, 1, -72)
	label.Size = UDim2.fromOffset(200, 22)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 18
	label.TextColor3 = GOLD
	label.TextStrokeTransparency = 0.4
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = text
	label.Parent = gui
	local tween = TweenService:Create(label, TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.new(0, 16, 1, -120),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	})
	tween.Completed:Connect(function()
		label:Destroy()
	end)
	tween:Play()
end

local function promotionBanner(rank)
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.62)
	frame.Size = UDim2.fromOffset(600, 70)
	frame.BackgroundTransparency = 1
	frame.Parent = gui

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 40)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBlack
	title.TextSize = 32
	title.TextColor3 = GOLD
	title.TextStrokeTransparency = 0.3
	title.Text = "PROMOTED: " .. string.upper(rank.Name)
	title.Parent = frame

	local perk = title:Clone()
	perk.Position = UDim2.fromOffset(0, 40)
	perk.Size = UDim2.new(1, 0, 0, 24)
	perk.Font = Enum.Font.GothamMedium
	perk.TextSize = 18
	perk.TextColor3 = WHITE
	perk.Text = rank.Description .. " (from your next deployment)"
	perk.Parent = frame

	task.delay(4, function()
		local info = TweenInfo.new(1)
		for _, label in ipairs({ title, perk }) do
			TweenService:Create(label, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
		task.wait(1)
		frame:Destroy()
	end)
end

-- Watch attributes --------------------------------------------------------------

-- Until saved data has loaded, XP/rank changes are the saved totals
-- arriving, not rewards: track them silently as the baseline.
local function isLoaded(): boolean
	return player:GetAttribute(Attributes.Loaded) == true
end

local lastXP = player:GetAttribute(Attributes.XP) or 0
local lastRank = player:GetAttribute(Attributes.RankIndex) or 1

player:GetAttributeChangedSignal(Attributes.XP):Connect(function()
	local xp = player:GetAttribute(Attributes.XP) or 0
	if isLoaded() and xp > lastXP then
		floatText(("+%d XP"):format(xp - lastXP))
	end
	lastXP = xp
	refresh()
end)

player:GetAttributeChangedSignal(Attributes.RankIndex):Connect(function()
	local rankIndex = player:GetAttribute(Attributes.RankIndex) or 1
	if isLoaded() and rankIndex > lastRank and Progression.Ranks[rankIndex] then
		promotionBanner(Progression.Ranks[rankIndex])
	end
	lastRank = rankIndex
end)

player:GetAttributeChangedSignal(Attributes.Loaded):Connect(function()
	lastXP = player:GetAttribute(Attributes.XP) or 0
	lastRank = player:GetAttribute(Attributes.RankIndex) or 1
	refresh()
end)
player:GetAttributeChangedSignal(Attributes.Saving):Connect(refresh)
refresh()
