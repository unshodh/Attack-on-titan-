-- ODM swing physics (§7a from the v0.4 build notes, written by the project owner).
-- How to use: run AFTER 6_ODMBladeSystemHUD.lua. Paste into Roblox Studio's
-- Command Bar (View > Command Bar) in one go and press Enter.
-- Right-click to fire a grapple, hold to reel in, let go to release.
-- Uses the same "Gas" player attribute as the blade (see §7b, already applied
-- in 6_ODMBladeSystemHUD.lua).

-- Fixes from the original paste:
--  * RopeConstraint.Color takes a BrickColor, not a Color3, so the rope colour
--    line would stop the script. It now uses BrickColor.new(ROPE_COLOR).
--  * Re-running also removes the old GasInit script, so it isn't added twice.

-- ODM SWING PHYSICS SYSTEM
local RS  = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local SPS = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")

local fireRE    = RS:FindFirstChild("ODMFire")    or Instance.new("RemoteEvent")
fireRE.Name    = "ODMFire"
fireRE.Parent  = RS

local reelRE    = RS:FindFirstChild("ODMReel")    or Instance.new("RemoteEvent")
reelRE.Name    = "ODMReel"
reelRE.Parent  = RS

local releaseRE = RS:FindFirstChild("ODMRelease") or Instance.new("RemoteEvent")
releaseRE.Name = "ODMRelease"
releaseRE.Parent = RS

for _, obj in ipairs(SSS:GetChildren()) do
    if obj.Name == "ODMSystem" or obj.Name == "GasInit" then obj:Destroy() end
end
for _, obj in ipairs(SPS:GetChildren()) do
    if obj.Name == "ODMClient" then obj:Destroy() end
end

local serverScript = Instance.new("Script")
serverScript.Name = "ODMSystem"
serverScript.Source = [==[
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local fireRE    = RS:WaitForChild("ODMFire")
local reelRE    = RS:WaitForChild("ODMReel")
local releaseRE = RS:WaitForChild("ODMRelease")

local MAX_RANGE       = 300
local LAUNCH_SPEED    = 150
local REEL_SPEED      = 60
local MIN_ROPE_LENGTH = 8
local GAS_PER_SECOND  = 5
local MAX_GAS         = 100
local ROPE_THICKNESS  = 0.15
local ROPE_COLOR      = Color3.fromRGB(80, 80, 80)

local state = {}

local function clearGrapple(player)
    local s = state[player]
    if not s then return end
    if s.rope then s.rope:Destroy() end
    if s.attachA then s.attachA:Destroy() end
    if s.attachB then s.attachB:Destroy() end
    if s.anchorPart then s.anchorPart:Destroy() end
    local char = player.Character
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then hum.PlatformStand = false end
    end
    state[player] = nil
    player:SetAttribute("ODMGrappling", false)
end

local function fire(player, targetPos)
    local char = player.Character
    if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    local hum  = char:FindFirstChildOfClass("Humanoid")
    if not (root and hum and hum.Health > 0) then return end

    local gas = player:GetAttribute("Gas") or 0
    if gas <= 0 then return end

    local dist = (targetPos - root.Position).Magnitude
    if dist > MAX_RANGE then return end

    if state[player] then clearGrapple(player) end

    local anchorPart = Instance.new("Part")
    anchorPart.Name = "ODMAnchor"
    anchorPart.Size = Vector3.new(0.5, 0.5, 0.5)
    anchorPart.Transparency = 1
    anchorPart.Anchored = true
    anchorPart.CanCollide = false
    anchorPart.CanTouch = false
    anchorPart.CanQuery = false
    anchorPart.CFrame = CFrame.new(targetPos)
    anchorPart.Parent = workspace

    local attachB = Instance.new("Attachment")
    attachB.Name = "ODMB"
    attachB.Parent = anchorPart

    local attachA = Instance.new("Attachment")
    attachA.Name = "ODMA"
    attachA.Parent = root

    local rope = Instance.new("RopeConstraint")
    rope.Name = "ODMRope"
    rope.Attachment0 = attachA
    rope.Attachment1 = attachB
    rope.Length = math.max(dist, MIN_ROPE_LENGTH)
    rope.Visible = true
    rope.Color = BrickColor.new(ROPE_COLOR)
    rope.Thickness = ROPE_THICKNESS
    rope.Restitution = 0
    rope.Parent = root

    local dir = (targetPos - root.Position).Unit
    root.AssemblyLinearVelocity = dir * LAUNCH_SPEED

    hum.PlatformStand = true

    local s = {
        rope = rope,
        attachA = attachA,
        attachB = attachB,
        anchorPart = anchorPart,
        reeling = false,
    }
    state[player] = s
    player:SetAttribute("ODMGrappling", true)

    task.spawn(function()
        while state[player] == s do
            local g = player:GetAttribute("Gas") or 0
            if g <= 0 then
                clearGrapple(player)
                break
            end
            player:SetAttribute("Gas", math.max(0, g - GAS_PER_SECOND * 0.1))
            task.wait(0.1)
        end
    end)

    task.spawn(function()
        while state[player] == s do
            if s.reeling then
                s.rope.Length = math.max(MIN_ROPE_LENGTH, s.rope.Length - REEL_SPEED * 0.1)
            end
            task.wait(0.1)
        end
    end)
end

fireRE.OnServerEvent:Connect(function(player, targetPos)
    if typeof(targetPos) ~= "Vector3" then return end
    fire(player, targetPos)
end)

reelRE.OnServerEvent:Connect(function(player, on)
    local s = state[player]
    if not s then return end
    s.reeling = on and true or false
end)

releaseRE.OnServerEvent:Connect(function(player)
    clearGrapple(player)
end)

Players.PlayerRemoving:Connect(clearGrapple)
]==]
serverScript.Parent = SSS

local clientScript = Instance.new("LocalScript")
clientScript.Name = "ODMClient"
clientScript.Source = [==[
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")

local fireRE    = RS:WaitForChild("ODMFire")
local reelRE    = RS:WaitForChild("ODMReel")
local releaseRE = RS:WaitForChild("ODMRelease")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local MAX_RANGE = 300
local HOOK_KEY  = Enum.UserInputType.MouseButton2

local attached = false

local function tryFire()
    if attached then return end
    local char = player.Character
    if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    local hum  = char:FindFirstChildOfClass("Humanoid")
    if not (root and hum and hum.Health > 0) then return end

    local origin    = camera.CFrame.Position
    local direction = camera.CFrame.LookVector * MAX_RANGE

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { char }
    params.IgnoreWater = true

    local result = workspace:Raycast(origin, direction, params)
    if not result then return end
    if (result.Position - root.Position).Magnitude > MAX_RANGE then return end

    fireRE:FireServer(result.Position)
    attached = true
    reelRE:FireServer(true)
end

local function release()
    if not attached then return end
    reelRE:FireServer(false)
    releaseRE:FireServer()
    attached = false
end

UIS.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.UserInputType == HOOK_KEY then tryFire() end
end)

UIS.InputEnded:Connect(function(input, processed)
    if input.UserInputType == HOOK_KEY then release() end
end)

player:GetAttributeChangedSignal("Gas"):Connect(function()
    if (player:GetAttribute("Gas") or 0) <= 0 then
        attached = false
        reelRE:FireServer(false)
    end
end)

local function onChar(char)
    local hum = char:WaitForChild("Humanoid")
    hum.Died:Connect(function() attached = false end)
end
if player.Character then onChar(player.Character) end
player.CharacterAdded:Connect(onChar)
]==]
clientScript.Parent = SPS

local initScript = Instance.new("Script")
initScript.Name = "GasInit"
initScript.Source = [==[
local Players = game:GetService("Players")
local MAX_GAS = 100

local function init(player)
    if player:GetAttribute("Gas") == nil then
        player:SetAttribute("Gas", MAX_GAS)
        player:SetAttribute("MaxGas", MAX_GAS)
    end
end

Players.PlayerAdded:Connect(init)
for _, p in ipairs(Players:GetPlayers()) do init(p) end
]==]
initScript.Parent = SSS

print("ODM swing system installed.")
