-- AOT diagnostics relay (Studio only).
-- Script: ServerScriptService/AOT_DiagnosticsServer
-- Sends server errors and warnings to the players' screens, so the on-screen
-- check panel (AOT_DiagnosticsClient) can show them without the Output window.
-- Does nothing in a published game. Has no dependencies, so it keeps working
-- even when other scripts fail.

local LogService = game:GetService("LogService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

if not RunService:IsStudio() then
	return
end

local remote = Instance.new("RemoteEvent")
remote.Name = "AOT_DiagnosticsLog"
remote.Parent = ReplicatedStorage

local recent: { { text: string, kind: string } } = {}
local MAX_RECENT = 30

local function interesting(text: string, messageType: Enum.MessageType): string?
	if messageType == Enum.MessageType.MessageError then
		return "error"
	elseif messageType == Enum.MessageType.MessageWarning then
		return "warning"
	elseif text:find("^%[AOT") then
		return "info" -- our own prints, e.g. why a hook was refused
	end
	return nil
end

local function record(text: string, messageType: Enum.MessageType)
	local kind = interesting(text, messageType)
	if not kind then
		return
	end
	table.insert(recent, { text = text, kind = kind })
	if #recent > MAX_RECENT then
		table.remove(recent, 1)
	end
	remote:FireAllClients(text, kind)
end

for _, entry in ipairs(LogService:GetLogHistory()) do
	record(entry.message, entry.messageType)
end
LogService.MessageOut:Connect(record)

-- Players who join late get what happened before.
Players.PlayerAdded:Connect(function(player)
	task.wait(3)
	for _, entry in ipairs(recent) do
		remote:FireClient(player, entry.text, entry.kind)
	end
end)
