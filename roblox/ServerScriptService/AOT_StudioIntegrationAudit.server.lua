-- Read-only Studio integration audit.
-- Place as a Script in ServerScriptService.
-- Reports missing project folders, empty asset categories, and non-R15 characters.
-- It does not create assets or certify mesh fit, rig deformation, or gameplay.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local shared = ReplicatedStorage:FindFirstChild("AOT_Shared")
local manifestModule = shared and shared:FindFirstChild("AOT_ProjectAssetManifest")
if not manifestModule or not manifestModule:IsA("ModuleScript") then
	warn("[AOT Audit] Missing ReplicatedStorage/AOT_Shared/AOT_ProjectAssetManifest")
	return
end

local ok, Manifest = pcall(require, manifestModule)
if not ok then
	warn("[AOT Audit] Could not load manifest:", Manifest)
	return
end

local function findPath(root, names)
	local current = root
	for _, name in ipairs(names) do
		current = current and current:FindFirstChild(name)
		if not current then return nil end
	end
	return current
end

local function auditFolders(root, names, label)
	for _, name in ipairs(names) do
		if not root:FindFirstChild(name) then
			warn(("[AOT Audit] Missing %s folder: %s"):format(label, name))
		end
	end
end

auditFolders(ReplicatedStorage, Manifest.RootFolders.ReplicatedStorage, "ReplicatedStorage")
auditFolders(ServerStorage, Manifest.RootFolders.ServerStorage, "ServerStorage")
auditFolders(Workspace, Manifest.RootFolders.Workspace, "Workspace")

local serverAssets = ServerStorage:FindFirstChild("AOT_ServerAssets")
if serverAssets then
	for _, category in ipairs(Manifest.AssetFolders) do
		local folder = serverAssets:FindFirstChild(category)
		if not folder then
			warn("[AOT Audit] Missing asset category:", category)
		elseif #folder:GetChildren() == 0 then
			warn("[AOT Audit] Asset category is empty:", category)
		end
	end
end

local function auditCharacter(player, character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		warn(("[AOT Audit] %s does not have an R15 Humanoid"):format(player.Name))
		return
	end

	local missing = {}
	for _, partName in ipairs(Manifest.RequiredR15Parts) do
		if not character:FindFirstChild(partName) then
			table.insert(missing, partName)
		end
	end

	if #missing > 0 then
		warn(("[AOT Audit] %s missing R15 body parts: %s"):format(
			player.Name,
			table.concat(missing, ", ")
		))
	else
		print(("[AOT Audit] %s: R15 body-part structure found"):format(player.Name))
	end
end

local function watchPlayer(player)
	player.CharacterAdded:Connect(function(character)
		task.defer(auditCharacter, player, character)
	end)
	if player.Character then
		task.defer(auditCharacter, player, player.Character)
	end
end

for _, player in ipairs(Players:GetPlayers()) do
	watchPlayer(player)
end
Players.PlayerAdded:Connect(watchPlayer)

print("[AOT Audit] Read-only project integration audit started.")
