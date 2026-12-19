-- AOT blade combat client.
-- LocalScript: StarterPlayer/StarterPlayerScripts/AOT_CombatClient
-- Requires: ReplicatedStorage/AOT_Shared/AOT_CombatConfig, AOT_CombatMath, AOT_InputConfig
--           ServerScriptService/AOT_CombatServer (creates the remotes)
--
-- Controls (keys come from AOT_InputConfig.Bindings):
--   Slash   Left mouse button | gamepad RB or X | touch "CUT"
--   Reload  R                 | gamepad Y       | touch "RLD"
-- The client picks the nearest Titan part in reach (preferring the nape) and
-- asks the server to cut it. The server decides whether it hit and how hard.

local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local shared = ReplicatedStorage:WaitForChild("AOT_Shared")
local Config = require(shared:WaitForChild("AOT_CombatConfig"))
local CombatMath = require(shared:WaitForChild("AOT_CombatMath"))
local InputConfig = require(shared:WaitForChild("AOT_InputConfig"))
local Settings = require(shared:WaitForChild("AOT_Settings"))
local Feedback = Config.Feedback

local remotes = ReplicatedStorage:WaitForChild(Config.RemotesFolderName)
local slashRemote = remotes:WaitForChild(Config.SlashRemote)
local reloadRemote = remotes:WaitForChild(Config.ReloadRemote)
local feedbackRemote = remotes:WaitForChild(Config.FeedbackRemote)

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

-- The nape wins over a closer part if it is at most this much further away,
-- so cutting from behind the neck reliably hits the nape.
local NAPE_PREFERENCE_MARGIN = 2

local lastSlash = 0
local wasGrabbed = false

-- HUD -------------------------------------------------------------------------

local hud = Instance.new("ScreenGui")
hud.Name = "AOT_CombatHud"
hud.ResetOnSpawn = false
hud.IgnoreGuiInset = true
hud.Parent = player:WaitForChild("PlayerGui")

local bladeLabel = Instance.new("TextLabel")
bladeLabel.Name = "Blades"
bladeLabel.AnchorPoint = Vector2.new(0.5, 1)
bladeLabel.Position = UDim2.new(0.5, 0, 1, -54)
bladeLabel.Size = UDim2.fromOffset(260, 18)
bladeLabel.BackgroundTransparency = 1
bladeLabel.Font = Enum.Font.GothamMedium
bladeLabel.TextSize = 14
bladeLabel.TextColor3 = Color3.fromRGB(235, 235, 235)
bladeLabel.TextStrokeTransparency = 0.6
bladeLabel.Parent = hud

local popup = Instance.new("TextLabel")
popup.Name = "HitPopup"
popup.AnchorPoint = Vector2.new(0.5, 0.5)
popup.Position = UDim2.fromScale(0.5, 0.38)
popup.Size = UDim2.fromOffset(420, 44)
popup.BackgroundTransparency = 1
popup.Font = Enum.Font.GothamBlack
popup.TextSize = 26
popup.TextStrokeTransparency = 0.3
popup.TextTransparency = 1
popup.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
popup.Parent = hud

local popupTween: Tween? = nil

local function showPopup(text: string, color: Color3, size: number)
	if popupTween then
		popupTween:Cancel()
	end
	popup.Text = text
	popup.TextColor3 = color
	popup.TextSize = size
	popup.TextTransparency = 0
	popup.TextStrokeTransparency = 0.3
	popupTween = TweenService:Create(
		popup,
		TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.35),
		{ TextTransparency = 1, TextStrokeTransparency = 1 }
	)
	popupTween:Play()
end

local WHITE = Color3.fromRGB(240, 240, 240)
local GOLD = Color3.fromRGB(255, 205, 90)
local RED = Color3.fromRGB(230, 80, 70)
local GREY = Color3.fromRGB(180, 180, 180)

feedbackRemote.OnClientEvent:Connect(function(kind: string, value: any, extra: any)
	if kind == Feedback.NapeKill then
		showPopup(("NAPE CUT!  %d"):format(value), GOLD, 34)
		camera.FieldOfView += 6 -- the ODM client eases it back
	elseif kind == Feedback.NapeHit then
		local left = typeof(extra) == "number" and math.floor(extra * 100 + 0.5) or 0
		showPopup(("NAPE  -%d   (%d%% left)"):format(value, left), WHITE, 26)
	elseif kind == Feedback.LimbHit then
		showPopup(("%s CUT  -%d"):format(extra == "Leg" and "LEG" or "ARM", value), WHITE, 24)
	elseif kind == Feedback.BodyHit then
		showPopup(("-%d"):format(value), GREY, 22)
	elseif kind == Feedback.BladeBroken then
		showPopup(value > 0 and "BLADES DULL: RELOAD" or "BLADES DULL: NO SPARES", RED, 24)
	elseif kind == Feedback.NoBlades then
		showPopup(value > 0 and "BLADES DULL: RELOAD" or "NO SPARE BLADES", RED, 24)
	elseif kind == Feedback.Reloaded then
		showPopup(("BLADES READY  (%d spare)"):format(value), WHITE, 22)
	elseif kind == Feedback.Resupplied then
		showPopup(("RESUPPLIED  (%d spare)"):format(value), GOLD, 22)
	end
end)

-- Targeting -------------------------------------------------------------------

local function livingTitans(): { Instance }
	local titans = {}
	for _, titan in ipairs(CollectionService:GetTagged(Config.TitanTag)) do
		if titan:IsA("Model") and titan:IsDescendantOf(workspace) and titan:GetAttribute(Config.DeadAttribute) ~= true then
			table.insert(titans, titan)
		end
	end
	return titans
end

local function pickTarget(root: BasePart): BasePart?
	local titans = livingTitans()
	if #titans == 0 then
		return nil
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = titans

	local nearest: BasePart? = nil
	local nearestDistance = math.huge
	local nape: BasePart? = nil
	local napeDistance = math.huge
	for _, part in ipairs(workspace:GetPartBoundsInRadius(root.Position, Config.SlashRange, params)) do
		local distance = CombatMath.DistanceToBox(root.Position, part.CFrame, part.Size)
		if distance <= Config.SlashRange then
			if part.Name == Config.NapePartName and distance < napeDistance then
				nape, napeDistance = part, distance
			end
			if distance < nearestDistance then
				nearest, nearestDistance = part, distance
			end
		end
	end

	if nape and napeDistance <= nearestDistance + NAPE_PREFERENCE_MARGIN then
		return nape
	end
	return nearest
end

-- Input -----------------------------------------------------------------------

local function getAliveRoot(): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

ContextActionService:BindAction("Combat_Slash", function(_, inputState)
	if inputState ~= Enum.UserInputState.Begin or Settings.IsMenuOpen() then
		return Enum.ContextActionResult.Pass
	end
	local root = getAliveRoot()
	local now = os.clock()
	if not root or now - lastSlash < Config.SlashCooldown then
		return Enum.ContextActionResult.Sink
	end
	lastSlash = now
	slashRemote:FireServer(pickTarget(root))
	camera.FieldOfView += 1.5 -- small swing punch; the ODM client eases it back
	return Enum.ContextActionResult.Sink
end, true, table.unpack(InputConfig.Bindings.Slash))

ContextActionService:BindAction("Combat_Reload", function(_, inputState)
	if inputState == Enum.UserInputState.Begin and getAliveRoot() and not Settings.IsMenuOpen() then
		reloadRemote:FireServer()
	end
	return Enum.ContextActionResult.Sink
end, true, table.unpack(InputConfig.Bindings.Reload))

ContextActionService:SetTitle("Combat_Slash", "CUT")
ContextActionService:SetTitle("Combat_Reload", "RLD")
ContextActionService:SetPosition("Combat_Slash", UDim2.new(1, -95, 1, -150))
ContextActionService:SetPosition("Combat_Reload", UDim2.new(1, -95, 1, -230))

-- Blade HUD -------------------------------------------------------------------

RunService.Heartbeat:Connect(function()
	local character = player.Character
	if not character then
		bladeLabel.Text = ""
		return
	end
	local grabbed = character:GetAttribute(Config.GrabbedAttribute) == true
	if grabbed and not wasGrabbed then
		showPopup("GRABBED! A TEAMMATE MUST CUT THE ARM", RED, 26)
	end
	wasGrabbed = grabbed

	local durability = character:GetAttribute(Config.DurabilityAttribute) or 0
	local spares = character:GetAttribute(Config.SpareBladesAttribute) or 0
	if character:GetAttribute(Config.ReloadingAttribute) then
		bladeLabel.Text = "RELOADING..."
		bladeLabel.TextColor3 = GREY
		return
	end
	local bladeMax = character:GetAttribute(Config.BladeMaxAttribute) or Config.BladeDurability
	local bar = string.rep("|", durability) .. string.rep(".", math.max(0, bladeMax - durability))
	bladeLabel.Text = ("BLADES  %s   x%d"):format(bar, spares)
	bladeLabel.TextColor3 = durability > 0 and WHITE or RED
end)
