-- AOT Roblox Studio asset hierarchy bootstrap
-- Place in ServerScriptService and run once in Studio.
-- Idempotently creates organizational folders; it does not import or create meshes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local function ensureFolder(parent: Instance, name: string): Folder
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA("Folder") then
		return existing
	end
	if existing then
		warn(("[AOT Setup] %s exists under %s but is not a Folder"):format(name, parent:GetFullName()))
		return existing :: any
	end
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

local replicatedAssets = ensureFolder(ReplicatedStorage, "AOT_Assets")
for _, name in ipairs({
	"Uniforms",
	"ODM",
	"Weapons",
	"Accessories",
	"Shared",
}) do
	ensureFolder(replicatedAssets, name)
end

local serverAssets = ensureFolder(ServerStorage, "AOT_ServerAssets")
for _, name in ipairs({
	"ODM", -- AOT_ODMEquipmentService waits for this folder
	"Titans",
	"HumanNPCs",
	"EnvironmentModules",
	"PrivateAssets",
}) do
	ensureFolder(serverAssets, name)
end

local world = ensureFolder(Workspace, "AOT_World")
for _, name in ipairs({
	"Districts",
	"Walls",
	"Gates",
	"SpawnLocations",
	"Runtime",
}) do
	ensureFolder(world, name)
end

print("[AOT Setup] Asset and world folder hierarchy is ready.")
