-- GameManager (Server Script)
-- Remotes, leaderstats, Scout gear visuals, blade slash resolution (nape kills /
-- ankle stagger), resupply stations and the escalating Titan wave manager.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))
local TitanSpawner = require(ServerScriptService:WaitForChild("TitanSpawner"))

----------------------------------------------------------------
-- Remotes
----------------------------------------------------------------
local remotes = ReplicatedStorage:FindFirstChild("Remotes")
if not remotes then
	remotes = Instance.new("Folder")
	remotes.Name = "Remotes"
	remotes.Parent = ReplicatedStorage
end
local remote = {}
for _, name in ipairs(GameConfig.RemoteNames) do
	local r = remotes:FindFirstChild(name)
	if not r then
		r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = remotes
	end
	remote[name] = r
end

local function hudAll(payload)
	remote.HUDUpdate:FireAllClients(payload)
end

----------------------------------------------------------------
-- Player state
----------------------------------------------------------------
local playerState = {} -- [Player] = { Spares, Durability, LastSlash, LastReload }

local function getState(player)
	local s = playerState[player]
	if not s then
		s = {
			Spares = GameConfig.SpareBlades,
			Durability = GameConfig.BladeDurabilityMax,
			LastSlash = 0,
			LastResupply = 0,
		}
		playerState[player] = s
	end
	return s
end

local function syncBlades(player)
	local s = getState(player)
	player:SetAttribute("BladeDurability", s.Durability)
	player:SetAttribute("SpareBlades", s.Spares)
	remote.HUDUpdate:FireClient(player, { Kind = "Blades", Durability = s.Durability, Spares = s.Spares })
end

----------------------------------------------------------------
-- Scout gear visuals
----------------------------------------------------------------
local function weldTo(part0, part1, c0)
	part1.CFrame = part0.CFrame * c0
	local w = Instance.new("WeldConstraint")
	w.Part0 = part0
	w.Part1 = part1
	w.Parent = part1
end

local function decorPart(name, size, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

local function steamEmitter(parent, rate)
	local e = Instance.new("ParticleEmitter")
	e.Name = "ODMSteam"
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(240, 240, 240))
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.4),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Size = NumberSequence.new(0.4, 1.6)
	e.Lifetime = NumberRange.new(0.5, 1)
	e.Speed = NumberRange.new(3, 6)
	e.Rate = rate or 0
	e.EmissionDirection = Enum.NormalId.Back
	e.Parent = parent
	return e
end

local function attachScoutGear(character)
	if character:FindFirstChild("ScoutGear") then
		return
	end
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	local lower = character:FindFirstChild("LowerTorso") or torso
	if not torso then
		return
	end

	local gear = Instance.new("Model")
	gear.Name = "ScoutGear"

	-- Dark green Survey Corps cloak
	local cloak = decorPart("Cloak", Vector3.new(2.2, 3.2, 0.15), Color3.fromRGB(38, 74, 46), Enum.Material.Fabric)
	cloak.Parent = gear
	weldTo(torso, cloak, CFrame.new(0, -0.4, 0.6))
	local hood = decorPart("Hood", Vector3.new(1.4, 0.6, 0.9), Color3.fromRGB(34, 66, 42), Enum.Material.Fabric)
	hood.Parent = gear
	weldTo(torso, hood, CFrame.new(0, 0.9, 0.45))

	-- Wings of Freedom emblem (simple two-tone patch)
	local emblemL = decorPart("EmblemLeft", Vector3.new(0.45, 0.7, 0.05), Color3.fromRGB(70, 120, 200))
	emblemL.Parent = gear
	weldTo(cloak, emblemL, CFrame.new(-0.25, 0.6, 0.1))
	local emblemR = decorPart("EmblemRight", Vector3.new(0.45, 0.7, 0.05), Color3.fromRGB(230, 230, 230))
	emblemR.Parent = gear
	weldTo(cloak, emblemR, CFrame.new(0.25, 0.6, 0.1))

	-- Hip ODM canisters with steam
	for _, side in ipairs({ -1, 1 }) do
		local canister = decorPart(if side < 0 then "LeftCanister" else "RightCanister", Vector3.new(1.4, 0.55, 0.55), Color3.fromRGB(120, 122, 128), Enum.Material.Metal)
		canister.Shape = Enum.PartType.Cylinder
		canister.Parent = gear
		weldTo(lower, canister, CFrame.new(side * 1.25, -0.3, 0.1) * CFrame.Angles(0, math.rad(90), 0))
		steamEmitter(canister, 2)

		-- Blade boxes on the thighs
		local box = decorPart(if side < 0 then "LeftBladeBox" else "RightBladeBox", Vector3.new(0.35, 1.6, 0.6), Color3.fromRGB(60, 50, 40), Enum.Material.Leather)
		box.Parent = gear
		weldTo(lower, box, CFrame.new(side * 1.05, -1.0, 0))

		-- Dual steel blades angled forward
		local blade = decorPart(if side < 0 then "LeftBlade" else "RightBlade", Vector3.new(0.08, 0.35, 3.6), Color3.fromRGB(215, 220, 228), Enum.Material.Metal)
		blade.Reflectance = 0.25
		blade.Parent = gear
		weldTo(lower, blade, CFrame.new(side * 1.3, -0.9, -1.6) * CFrame.Angles(math.rad(-12), math.rad(side * 8), 0))

		local grip = decorPart(if side < 0 then "LeftGrip" else "RightGrip", Vector3.new(0.25, 0.25, 0.9), Color3.fromRGB(45, 40, 38))
		grip.Parent = gear
		weldTo(lower, grip, CFrame.new(side * 1.3, -0.8, 0.45))
	end

	gear.Parent = character
end

----------------------------------------------------------------
-- Players
----------------------------------------------------------------
local function setupPlayer(player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local kills = Instance.new("IntValue")
	kills.Name = "Kills"
	kills.Parent = stats
	local score = Instance.new("IntValue")
	score.Name = "Score"
	score.Parent = stats
	stats.Parent = player

	player:SetAttribute("Gas", GameConfig.GasMax)
	getState(player)

	local function onCharacter(character)
		local hum = character:WaitForChild("Humanoid", 10)
		if hum then
			hum.MaxHealth = GameConfig.PlayerMaxHealth
			hum.Health = GameConfig.PlayerMaxHealth
		end
		character:WaitForChild("HumanoidRootPart", 10)
		task.wait(0.2)
		attachScoutGear(character)
		local s = getState(player)
		s.Durability = GameConfig.BladeDurabilityMax
		s.Spares = GameConfig.SpareBlades
		syncBlades(player)
	end

	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
end

Players.PlayerAdded:Connect(setupPlayer)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(setupPlayer, p)
end
Players.PlayerRemoving:Connect(function(player)
	playerState[player] = nil
end)

----------------------------------------------------------------
-- Slash resolution
----------------------------------------------------------------
local function awardKill(player, titanType)
	local stats = player:FindFirstChild("leaderstats")
	if not stats then
		return
	end
	local cfg = GameConfig.TitanTypes[titanType] or GameConfig.TitanTypes["7m"]
	local kills = stats:FindFirstChild("Kills")
	local score = stats:FindFirstChild("Score")
	if kills then
		kills.Value += 1
	end
	if score then
		score.Value += cfg.Score
	end
end

remote.SlashRequest.OnServerEvent:Connect(function(player)
	local s = getState(player)
	local now = os.clock()
	if now - s.LastSlash < GameConfig.SlashCooldown * 0.8 then
		return
	end
	s.LastSlash = now

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then
		return
	end
	if s.Durability <= 0 then
		remote.HUDUpdate:FireClient(player, { Kind = "Message", Text = "Blades broken! Press R to reload" })
		return
	end

	s.Durability = math.max(0, s.Durability - GameConfig.BladeWearPerSlash)

	local speed = root.AssemblyLinearVelocity.Magnitude
	local look = root.CFrame.LookVector
	local range = GameConfig.SlashRange + math.min(speed * 0.05, 8)

	local titansFolder = workspace:FindFirstChild("Titans")
	local bestTitan, bestZone, bestDist = nil, nil, math.huge
	if titansFolder then
		for _, titan in ipairs(titansFolder:GetChildren()) do
			if titan:IsA("Model") and not titan:GetAttribute("Dead") then
				for _, part in ipairs(titan:GetChildren()) do
					if part:IsA("BasePart") then
						local zone = part:GetAttribute("HitZone")
						if zone then
							local offset = part.Position - root.Position
							local dist = offset.Magnitude
							-- Generous radius because titans are huge and players move fast
							local reach = range + part.Size.Magnitude * 0.5
							if dist < reach and dist < bestDist then
								local facing = dist < 3 or offset.Unit:Dot(look) > -0.25
								if facing then
									bestTitan, bestZone, bestDist = titan, zone, dist
								end
							end
						end
					end
				end
			end
		end
	end

	if bestTitan then
		s.Durability = math.max(0, s.Durability - GameConfig.BladeWearPerHit)
		local titanType = bestTitan:GetAttribute("TitanType")
		if bestZone == "Nape" then
			-- Velocity-scaled nape damage: fast ODM passes cut deeper
			local damage = GameConfig.NapeDamageBase + math.max(0, speed - 10) * GameConfig.NapeSpeedScale
			if speed >= GameConfig.NapeKillBaseSpeed then
				damage = damage * 1.5
			end
			local died = TitanSpawner.DamageNape(bestTitan, damage, player)
			if died then
				awardKill(player, titanType)
				remote.HUDUpdate:FireClient(player, {
					Kind = "Kill",
					Text = "NAPE SLICE!",
					Speed = math.floor(speed),
					TitanType = titanType,
				})
			else
				remote.HUDUpdate:FireClient(player, {
					Kind = "Hit",
					Text = string.format("Nape hit -%d", math.floor(damage)),
				})
			end
		elseif bestZone == "Leg" then
			TitanSpawner.Stagger(bestTitan)
			remote.HUDUpdate:FireClient(player, { Kind = "Hit", Text = "ANKLE CUT! Titan staggered" })
		end
		remote.EffectEvent:FireAllClients({ Kind = "Hit", Position = root.Position + look * 4 })
	end

	syncBlades(player)
end)

remote.ReloadRequest.OnServerEvent:Connect(function(player)
	local s = getState(player)
	if s.Spares > 0 and s.Durability < GameConfig.BladeDurabilityMax then
		s.Spares -= 1
		s.Durability = GameConfig.BladeDurabilityMax
		syncBlades(player)
	elseif s.Spares <= 0 then
		remote.HUDUpdate:FireClient(player, { Kind = "Message", Text = "No spare blades! Find a resupply station" })
	end
end)

----------------------------------------------------------------
-- Resupply
----------------------------------------------------------------
local function resupply(player)
	local s = getState(player)
	local now = os.clock()
	if now - s.LastResupply < 0.5 then
		return
	end
	s.LastResupply = now
	s.Spares = GameConfig.SpareBlades
	s.Durability = GameConfig.BladeDurabilityMax
	player:SetAttribute("Gas", GameConfig.GasMax)
	syncBlades(player)
	remote.HUDUpdate:FireClient(player, { Kind = "Resupply" })
end

local function nearStation(player, maxDist)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return false
	end
	local stations = workspace:FindFirstChild("ResupplyStations")
	if not stations then
		return false
	end
	for _, st in ipairs(stations:GetChildren()) do
		local anchor = st:IsA("BasePart") and st or st:FindFirstChildWhichIsA("BasePart", true)
		if anchor and (anchor.Position - root.Position).Magnitude <= maxDist then
			return true
		end
	end
	return false
end

local function hookStations()
	local stations = workspace:FindFirstChild("ResupplyStations")
	if not stations then
		warn("[GameManager] No ResupplyStations folder found")
		return
	end
	for _, st in ipairs(stations:GetDescendants()) do
		if st:IsA("ProximityPrompt") then
			st.Triggered:Connect(function(player)
				resupply(player)
			end)
		end
	end
end
hookStations()

-- G key fallback
remote.ResupplyRequest.OnServerEvent:Connect(function(player)
	if nearStation(player, 22) then
		resupply(player)
	else
		remote.HUDUpdate:FireClient(player, { Kind = "Message", Text = "Get closer to a green resupply station" })
	end
end)

----------------------------------------------------------------
-- Titan death bookkeeping
----------------------------------------------------------------
local titansAliveThisWave = 0
local currentWaveForHud = 0

TitanSpawner.OnTitanDied = function(_model, _killer)
	titansAliveThisWave = math.max(0, titansAliveThisWave - 1)
end

----------------------------------------------------------------
-- Wave manager
----------------------------------------------------------------
local function pickTitanType(wave)
	local pool = {}
	local weights = {
		["7m"] = math.max(1, 6 - wave),
		["10m"] = 2 + wave * 0.5,
		["Grinning"] = math.max(0, wave - 1) * 0.7,
		["15m"] = math.max(0, wave - 1) * 0.8,
		["Abnormal"] = math.max(0, wave - 2) * 0.6,
	}
	local total = 0
	for name, w in pairs(weights) do
		total += w
		table.insert(pool, { name, total })
	end
	local roll = math.random() * total
	for _, entry in ipairs(pool) do
		if roll <= entry[2] then
			return entry[1]
		end
	end
	return "7m"
end

local spawnPoints = {
	-- Street positions near the walls (avenues, not on top of buildings)
	Vector3.new(-270, 0, -270),
	Vector3.new(270, 0, -270),
	Vector3.new(-270, 0, 270),
	Vector3.new(270, 0, 270),
	Vector3.new(-30, 0, -270),
	Vector3.new(30, 0, 270),
	Vector3.new(-270, 0, 30),
	Vector3.new(270, 0, -30),
}

local function countdown(seconds, status)
	for i = seconds, 1, -1 do
		hudAll({ Kind = "Wave", Wave = currentWaveForHud, TitansLeft = 0, Status = status .. " (" .. i .. ")" })
		task.wait(1)
	end
end

task.spawn(function()
	task.wait(2)
	countdown(GameConfig.FirstWaveDelay, "Titans approaching")
	local wave = 0
	while true do
		wave += 1
		currentWaveForHud = wave
		local count = math.min(3 + wave * 2, 24)
		titansAliveThisWave = count
		hudAll({ Kind = "Wave", Wave = wave, TitansLeft = count, Status = "WAVE " .. wave })

		for i = 1, count do
			local point = spawnPoints[((i - 1) % #spawnPoints) + 1]
			local jitter = Vector3.new(math.random(-20, 20), 0, math.random(-20, 20))
			TitanSpawner.SpawnTitan(pickTitanType(wave), point + jitter)
			task.wait(0.6)
		end

		-- Wait for the wave to be cleared
		while titansAliveThisWave > 0 do
			titansAliveThisWave = TitanSpawner.GetAliveCount()
			hudAll({ Kind = "Wave", Wave = wave, TitansLeft = titansAliveThisWave, Status = "WAVE " .. wave })
			task.wait(1)
		end

		hudAll({ Kind = "Wave", Wave = wave, TitansLeft = 0, Status = "WAVE " .. wave .. " CLEARED" })
		-- Small score bonus for everyone who survived the wave
		for _, p in ipairs(Players:GetPlayers()) do
			local stats = p:FindFirstChild("leaderstats")
			local score = stats and stats:FindFirstChild("Score")
			if score then
				score.Value += 50 * wave
			end
		end
		task.wait(2)
		countdown(GameConfig.IntermissionSeconds, "Intermission - resupply!")
	end
end)
