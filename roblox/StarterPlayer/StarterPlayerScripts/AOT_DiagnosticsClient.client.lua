-- AOT on-screen check panel (Studio only).
-- LocalScript: StarterPlayer/StarterPlayerScripts/AOT_DiagnosticsClient
-- Shows, on screen, whether each part of the game is running for you, what
-- happens when you press a hook key, and any script errors (client and
-- server, via AOT_DiagnosticsServer). Press F8 to hide or show it.
-- Does nothing in a published game. It requires no other AOT module, so it
-- still works when they fail.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LogService = game:GetService("LogService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

if not RunService:IsStudio() then
	return
end

local player = Players.LocalPlayer

local GREEN = Color3.fromRGB(120, 220, 120)
local RED = Color3.fromRGB(255, 110, 100)
local YELLOW = Color3.fromRGB(255, 210, 110)
local WHITE = Color3.fromRGB(235, 235, 235)

local gui = Instance.new("ScreenGui")
gui.Name = "AOT_Diagnostics"
gui.ResetOnSpawn = false
gui.DisplayOrder = 100
gui.IgnoreGuiInset = true

local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(1, 0)
panel.Position = UDim2.new(1, -10, 0, 50)
panel.Size = UDim2.fromOffset(440, 0)
panel.AutomaticSize = Enum.AutomaticSize.Y
panel.BackgroundColor3 = Color3.fromRGB(12, 12, 14)
panel.BackgroundTransparency = 0.2
panel.BorderSizePixel = 0
panel.Parent = gui
local padding = Instance.new("UIPadding")
padding.PaddingLeft = UDim.new(0, 8)
padding.PaddingRight = UDim.new(0, 8)
padding.PaddingTop = UDim.new(0, 6)
padding.PaddingBottom = UDim.new(0, 6)
padding.Parent = panel
local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 1)
layout.Parent = panel

local order = 0
local function line(text: string, color: Color3?): TextLabel
	order += 1
	local label = Instance.new("TextLabel")
	label.LayoutOrder = order
	label.Size = UDim2.new(1, 0, 0, 0)
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Code
	label.TextSize = 13
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextColor3 = color or WHITE
	label.Text = text
	label.Parent = panel
	return label
end

line("AOT CHECKS (Studio only, F8 hides)  - send a screenshot", YELLOW)

-- Each check returns (ok, detail). ok = nil means "can't tell yet".
type Check = { name: string, run: () -> (boolean?, string), label: TextLabel? }
local function characterPart(name: string): Instance?
	local character = player.Character
	return character and character:FindFirstChild(name)
end

local checks: { Check } = {
	{ name = "Character spawned", run = function()
		local character = player.Character
		return character ~= nil, character and character.Name or "no character"
	end },
	{ name = "Avatar is R15", run = function()
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not humanoid then
			return nil, "no Humanoid yet"
		end
		return humanoid.RigType == Enum.HumanoidRigType.R15, humanoid.RigType.Name .. " (Game Settings > Avatar must be R15)"
	end },
	{ name = "Shared modules (ReplicatedStorage.AOT_Shared)", run = function()
		local shared = ReplicatedStorage:FindFirstChild("AOT_Shared")
		return shared ~= nil and shared:FindFirstChild("AOT_ODMConfig") ~= nil, shared and (#shared:GetChildren() .. " modules") or "missing"
	end },
	{ name = "ODM server running (hook remotes)", run = function()
		local remotes = ReplicatedStorage:FindFirstChild("AOT_Remotes")
		return remotes ~= nil and remotes:FindFirstChild("ODM_FireHook") ~= nil, remotes and "found" or "AOT_Remotes missing: AOT_ODMMovementServer not running"
	end },
	{ name = "ODM state on character", run = function()
		return characterPart("ODM_State") ~= nil, "made by AOT_ODMMovementServer when you spawn"
	end },
	{ name = "Gas", run = function()
		local character = player.Character
		local gas = character and character:GetAttribute("ODM_Gas")
		if gas == nil then
			return false, "no gas attribute"
		end
		return gas > 0, ("%.0f"):format(gas)
	end },
	{ name = "Gear built (AOT_ODMGear)", run = function()
		return characterPart("AOT_ODMGear") ~= nil, "made by AOT_CharacterService"
	end },
	{ name = "Hook origins on hips", run = function()
		local lowerTorso = characterPart("LowerTorso")
		return lowerTorso ~= nil and lowerTorso:FindFirstChild("AOT_LeftCableOrigin") ~= nil, "attachments on LowerTorso"
	end },
	{ name = "ODM client running (gas HUD)", run = function()
		local playerGui = player:FindFirstChild("PlayerGui")
		return playerGui ~= nil and playerGui:FindFirstChild("AOT_ODMHud") ~= nil, "AOT_ODMClient"
	end },
	{ name = "Combat client running", run = function()
		local playerGui = player:FindFirstChild("PlayerGui")
		return playerGui ~= nil and playerGui:FindFirstChild("AOT_CombatHud") ~= nil, "AOT_CombatClient"
	end },
	{ name = "Menu closed (input allowed)", run = function()
		local open = player:GetAttribute("AOT_MenuOpen") == true
		return not open, open and "menu says it's OPEN: hooks are blocked" or "closed"
	end },
	{ name = "Hooks attached", run = function()
		local state = characterPart("ODM_State")
		if not state then
			return nil, "-"
		end
		local parts = {}
		for _, side in ipairs({ "Left", "Right" }) do
			local value = state:FindFirstChild(side .. "Anchor")
			table.insert(parts, side .. "=" .. ((value and value.Value) and "yes" or "no"))
		end
		return nil, table.concat(parts, "  ")
	end },
}

for _, check in ipairs(checks) do
	check.label = line(check.name)
end
local keyLine = line("Last key: (press Q or E)")
line("Errors and messages:", YELLOW)
local messageLines: { TextLabel } = {}
for _ = 1, 8 do
	table.insert(messageLines, line(""))
end

local messages: { { text: string, kind: string } } = {}
local function addMessage(text: string, kind: string, from: string)
	table.insert(messages, { text = from .. ": " .. text, kind = kind })
	while #messages > #messageLines do
		table.remove(messages, 1)
	end
	for index, label in ipairs(messageLines) do
		local entry = messages[index]
		label.Text = entry and entry.text:sub(1, 300) or ""
		label.TextColor3 = entry and (entry.kind == "error" and RED or entry.kind == "warning" and YELLOW or WHITE) or WHITE
	end
end

local function onLog(text: string, messageType: Enum.MessageType)
	if messageType == Enum.MessageType.MessageError then
		addMessage(text, "error", "client")
	elseif messageType == Enum.MessageType.MessageWarning then
		addMessage(text, "warning", "client")
	elseif text:find("^%[AOT") then
		addMessage(text, "info", "client")
	end
end
for _, entry in ipairs(LogService:GetLogHistory()) do
	onLog(entry.message, entry.messageType)
end
LogService.MessageOut:Connect(onLog)

task.spawn(function()
	local remote = ReplicatedStorage:WaitForChild("AOT_DiagnosticsLog", 30)
	if remote then
		remote.OnClientEvent:Connect(function(text, kind)
			addMessage(tostring(text), tostring(kind), "server")
		end)
	else
		addMessage("AOT_DiagnosticsServer isn't running, so server errors can't be shown here", "warning", "panel")
	end
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if input.KeyCode == Enum.KeyCode.F8 then
		panel.Visible = not panel.Visible
		return
	end
	local key = input.KeyCode
	if key == Enum.KeyCode.Q or key == Enum.KeyCode.E or key == Enum.KeyCode.ButtonL2 or key == Enum.KeyCode.ButtonR2 then
		keyLine.Text = ("Last key: %s at %.1fs%s"):format(key.Name, os.clock() % 1000, gameProcessed and "  (taken by a text box or GUI)" or "")
		keyLine.TextColor3 = gameProcessed and YELLOW or WHITE
	end
end)

local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 0.4 then
		return
	end
	elapsed = 0
	for _, check in ipairs(checks) do
		local ok, result, detail = pcall(check.run)
		local label = check.label :: TextLabel
		if not ok then
			label.Text = ("?  %s: check failed"):format(check.name)
			label.TextColor3 = YELLOW
		else
			local mark = result == true and "OK " or result == false and "NO " or "-  "
			label.Text = ("%s %s: %s"):format(mark, check.name, tostring(detail))
			label.TextColor3 = result == true and GREEN or result == false and RED or WHITE
		end
	end
end)

gui.Parent = player:WaitForChild("PlayerGui")
