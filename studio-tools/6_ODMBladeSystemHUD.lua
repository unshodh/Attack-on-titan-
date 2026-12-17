-- ODM blade system + HUD (written by the project owner, fixed by Claude).
-- How to use: paste into Roblox Studio's Command Bar (View > Command Bar) in
-- one go and press Enter. Adds an "ODMBlade" tool to StarterPack (click to
-- swing, R to resupply), a BladeResupply RemoteEvent, and a gas/blade HUD.
-- The blade part is named "Blade", which is what 5_TitanAINapeKill.lua checks
-- for, so blade hits kill at the nape and do chip damage elsewhere.
--
-- Fixes from the original paste:
--  * Re-running now removes the old BladeHUD script too, so the HUD doesn't
--    appear twice.
--  * The HUD now shows full gas/blade as soon as you join. Before, the stats
--    were only sent once the tool was equipped, so it started at "GAS 0 / 100".
--  * §7b from the v0.4 notes is applied: gas is no longer a local variable.
--    The player's "Gas" attribute is the one shared number that the blade,
--    the ODM swing system (7_ODMSwingPhysics.lua) and the HUD all use.
--    The GasInit script from step 7 fills it up when a player joins.

-- ODM BLADE SYSTEM + HUD
-- Command Bar, one paste

local RS   = game:GetService("ReplicatedStorage")
local SP   = game:GetService("StarterPack")
local SPS  = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")

-- 1. RemoteEvent for resupply
local re = RS:FindFirstChild("BladeResupply") or Instance.new("RemoteEvent")
re.Name   = "BladeResupply"
re.Parent = RS

-- 2. Tool
local old = SP:FindFirstChild("ODMBlade")
if old then old:Destroy() end
local oldHud = SPS:FindFirstChild("BladeHUD")
if oldHud then oldHud:Destroy() end

local tool = Instance.new("Tool")
tool.Name         = "ODMBlade"
tool.RequiresHandle = true
tool.CanBeDropped = false
tool.ToolTip      = "ODM Blade — click to swing, R to resupply"

local handle = Instance.new("Part")
handle.Name        = "Handle"
handle.Size        = Vector3.new(0.4, 0.4, 0.4)
handle.Transparency = 1
handle.CanCollide  = false
handle.Massless    = true
handle.Parent      = tool

local blade = Instance.new("Part")
blade.Name        = "Blade"
blade.Size        = Vector3.new(0.25, 0.4, 6)
blade.Color       = Color3.fromRGB(200, 200, 210)
blade.Material    = Enum.Material.Metal
blade.CanCollide  = false
blade.CanTouch    = true
blade.Massless    = true
blade.TopSurface  = Enum.SurfaceType.Smooth
blade.BottomSurface = Enum.SurfaceType.Smooth
blade.Parent      = tool

local motor = Instance.new("Motor6D")
motor.Name   = "BladeMotor"
motor.Part0  = handle
motor.Part1  = blade
motor.C0     = CFrame.new(0, 0, -3)
motor.C1     = CFrame.new()
motor.Parent = handle

blade.CFrame = handle.CFrame * CFrame.new(0, 0, -3)

-- 3. Server logic
local serverScript = Instance.new("Script")
serverScript.Name = "BladeServer"
serverScript.Source = [==[
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local tool   = script.Parent
local handle = tool:WaitForChild("Handle")
local blade  = tool:WaitForChild("Blade")
local motor  = handle:WaitForChild("BladeMotor")
local resupplyRE = game:GetService("ReplicatedStorage"):WaitForChild("BladeResupply")

local MAX_GAS        = 100
local MAX_DURABILITY = 10
local GAS_PER_SWING  = 2
local SWING_COOLDOWN = 0.4
local TOUCH_COOLDOWN = 0.25
local REPAIR_TIME    = 3

local durability  = MAX_DURABILITY
local lastSwing   = 0
local lastTouch   = 0
local broken      = false
local baseC0      = motor.C0
local swingTween  = nil

-- The owning player, whether the tool is equipped (in the character) or
-- still in the Backpack.
local function getPlayer()
	local parent = tool.Parent
	if parent and parent:IsA("Backpack") then
		local plr = parent.Parent
		if plr and plr:IsA("Player") then return plr end
		return nil
	end
	if parent and parent:IsA("Model") then
		return Players:GetPlayerFromCharacter(parent)
	end
	return nil
end

local function sync()
	local plr = getPlayer()
	if plr then
		plr:SetAttribute("BladeDurability", durability)
		plr:SetAttribute("MaxBladeDurability", MAX_DURABILITY)
		plr:SetAttribute("BladeBroken", broken)
	end
end

local function breakBlade()
	if broken then return end
	broken = true
	blade.Transparency = 0.85
	blade.CanTouch = false
	sync()
	task.wait(REPAIR_TIME)
	durability = MAX_DURABILITY
	broken = false
	blade.Transparency = 0
	blade.CanTouch = true
	sync()
end

local function swing()
	if broken then return end
	local plrG = getPlayer()
	if not plrG then return end
	local now = os.clock()
	if now - lastSwing < SWING_COOLDOWN then return end
	local gas = plrG:GetAttribute("Gas") or 0
	if gas < GAS_PER_SWING then return end
	lastSwing = now
	plrG:SetAttribute("Gas", math.max(0, gas - GAS_PER_SWING))
	sync()

	if swingTween then swingTween:Cancel() end
	local down = baseC0 * CFrame.Angles(math.rad(-100), 0, 0)
	swingTween = TweenService:Create(motor, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {C0 = down})
	swingTween:Play()
	task.delay(0.12, function()
		if broken then return end
		local back = TweenService:Create(motor, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {C0 = baseC0})
		back:Play()
	end)
end

tool.Activated:Connect(swing)

blade.Touched:Connect(function(hit)
	if broken then return end
	local now = os.clock()
	if now - lastTouch < TOUCH_COOLDOWN then return end
	local model = hit:FindFirstAncestorOfClass("Model")
	if not model then return end
	if not model:FindFirstChildOfClass("Humanoid") then return end
	if model == tool.Parent then return end
	if Players:GetPlayerFromCharacter(model) then return end -- no friendly fire
	lastTouch = now
	durability -= 1
	if durability <= 0 then
		durability = 0
		sync()
		breakBlade()
	else
		sync()
	end
end)

resupplyRE.OnServerEvent:Connect(function(plr)
	if plr ~= getPlayer() then return end
	plr:SetAttribute("Gas", MAX_GAS)
	if not broken then durability = MAX_DURABILITY end
	sync()
end)

tool.Equipped:Connect(sync)
tool.AncestryChanged:Connect(sync)
sync()
]==]
serverScript.Parent = tool

-- 4. Client: R = resupply
local clientScript = Instance.new("LocalScript")
clientScript.Name = "BladeClient"
clientScript.Source = [==[
local UserInputService = game:GetService("UserInputService")
local tool = script.Parent
local resupplyRE = game:GetService("ReplicatedStorage"):WaitForChild("BladeResupply")

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.R then
		if tool.Parent and tool.Parent:IsA("Model") then
			resupplyRE:FireServer()
		end
	end
end)
]==]
clientScript.Parent = tool

tool.Parent = SP

-- 5. HUD
local hudScript = Instance.new("LocalScript")
hudScript.Name = "BladeHUD"
hudScript.Source = [==[
local Players = game:GetService("Players")
local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "BladeHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 260, 0, 90)
frame.Position = UDim2.new(0, 20, 1, -120)
frame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
frame.BackgroundTransparency = 0.4
frame.BorderSizePixel = 0
frame.Parent = gui

local gasLabel = Instance.new("TextLabel")
gasLabel.Size = UDim2.new(1, -20, 0, 20)
gasLabel.Position = UDim2.new(0, 10, 0, 8)
gasLabel.BackgroundTransparency = 1
gasLabel.Font = Enum.Font.GothamBold
gasLabel.TextSize = 14
gasLabel.TextColor3 = Color3.fromRGB(200, 220, 255)
gasLabel.TextXAlignment = Enum.TextXAlignment.Left
gasLabel.Text = "GAS"
gasLabel.Parent = frame

local gasBar = Instance.new("Frame")
gasBar.Size = UDim2.new(1, -20, 0, 14)
gasBar.Position = UDim2.new(0, 10, 0, 30)
gasBar.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
gasBar.BorderSizePixel = 0
gasBar.Parent = frame

local gasFill = Instance.new("Frame")
gasFill.Size = UDim2.new(1, 0, 1, 0)
gasFill.BackgroundColor3 = Color3.fromRGB(120, 200, 255)
gasFill.BorderSizePixel = 0
gasFill.Parent = gasBar

local durLabel = Instance.new("TextLabel")
durLabel.Size = UDim2.new(1, -20, 0, 20)
durLabel.Position = UDim2.new(0, 10, 0, 50)
durLabel.BackgroundTransparency = 1
durLabel.Font = Enum.Font.GothamBold
durLabel.TextSize = 14
durLabel.TextColor3 = Color3.fromRGB(255, 200, 200)
durLabel.TextXAlignment = Enum.TextXAlignment.Left
durLabel.Text = "BLADE"
durLabel.Parent = frame

local durBar = Instance.new("Frame")
durBar.Size = UDim2.new(1, -20, 0, 14)
durBar.Position = UDim2.new(0, 10, 0, 72)
durBar.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
durBar.BorderSizePixel = 0
durBar.Parent = frame

local durFill = Instance.new("Frame")
durFill.Size = UDim2.new(1, 0, 1, 0)
durFill.BackgroundColor3 = Color3.fromRGB(220, 100, 100)
durFill.BorderSizePixel = 0
durFill.Parent = durBar

local function updateGas()
	local gas = player:GetAttribute("Gas") or 0
	local max = player:GetAttribute("MaxGas") or 100
	gasFill.Size = UDim2.new(math.clamp(gas / max, 0, 1), 0, 1, 0)
	gasLabel.Text = string.format("GAS  %d / %d", gas, max)
end

local function updateDur()
	local d   = player:GetAttribute("BladeDurability") or 0
	local max = player:GetAttribute("MaxBladeDurability") or 10
	durFill.Size = UDim2.new(math.clamp(d / max, 0, 1), 0, 1, 0)
	local broken = player:GetAttribute("BladeBroken")
	durLabel.Text = broken and "BLADE  BROKEN" or string.format("BLADE  %d / %d", d, max)
end

player:GetAttributeChangedSignal("Gas"):Connect(updateGas)
player:GetAttributeChangedSignal("MaxGas"):Connect(updateGas)
player:GetAttributeChangedSignal("BladeDurability"):Connect(updateDur)
player:GetAttributeChangedSignal("MaxBladeDurability"):Connect(updateDur)
player:GetAttributeChangedSignal("BladeBroken"):Connect(updateDur)
updateGas()
updateDur()
]==]
hudScript.Parent = SPS

print("Blade system installed.")
