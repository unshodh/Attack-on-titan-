-- Titan AI + nape kill system (written by the project owner, fixed by Claude).
-- How to use: run AFTER 2_TitanRigGenerator.lua. Paste into Roblox Studio's
-- Command Bar (View > Command Bar) in one go and press Enter. It installs a
-- "TitanAI" Script and a red "Nape" hitbox on every titan in Workspace.
-- Touching the nape with any part whose name contains "blade" kills the titan;
-- blade hits elsewhere do 25 damage.
--
-- Fixes from the original paste:
--  * Only models whose name contains "Titan" get the AI. The original matched
--    any model with a Humanoid and Head, which would include player characters
--    and other NPCs.
--  * Chase and attack distance ignore height. The titan's root sits at its
--    chest (18 studs up at scale 1) and a player's root is ~3 studs up, so the
--    original 3D distance never got under ATTACK_RANGE (14) and the titan could
--    never hit anyone.
--  * The server takes physics ownership of the titan so a nearby player's
--    client can't move it.

-- TITAN AI + NAPE KILL SYSTEM
-- Command Bar, one paste

local function addTitanAI(model)
	local hum  = model:FindFirstChildOfClass("Humanoid")
	local head = model:FindFirstChild("Head")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not (hum and head and root) then
		warn("Skipping " .. model.Name .. " — missing Humanoid/Head/HumanoidRootPart")
		return
	end

	-- clear any old AI
	for _, n in ipairs(model:GetChildren()) do
		if n:IsA("Script") and n.Name == "TitanAI" then n:Destroy() end
	end
	local oldNape = head:FindFirstChild("Nape")
	if oldNape then oldNape:Destroy() end

	-- build nape hitbox (back of head, +Z in Roblox)
	local scale = head.Size.Y / 5.5
	local nape = Instance.new("Part")
	nape.Name         = "Nape"
	nape.Size         = Vector3.new(1.6, 1.6, 1.0) * scale
	nape.Color        = Color3.fromRGB(220, 60, 60)
	nape.Material     = Enum.Material.SmoothPlastic
	nape.Transparency = 0.55
	nape.CanCollide   = false
	nape.CanTouch     = true
	nape.Massless     = true
	nape.Anchored     = false
	nape.CFrame       = head.CFrame * CFrame.new(0, -head.Size.Y * 0.18, head.Size.Z * 0.55)
	nape.Parent       = head

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = head
	weld.Part1 = nape
	weld.Parent = nape

	-- AI source
	local src = [==[
		local model = script.Parent
		local hum   = model:FindFirstChildOfClass("Humanoid")
		local root  = model:FindFirstChild("HumanoidRootPart")
		local nape  = model:FindFirstChild("Nape", true)

		local CHASE_RANGE     = 500
		local ATTACK_RANGE    = 14
		local ATTACK_COOLDOWN = 1.5
		local ATTACK_DAMAGE   = 25
		local BODY_DAMAGE     = 25
		local BODY_HIT_CD     = 0.3

		local dead = false
		local lastAttack = 0
		local lastBodyHit = 0

		-- server owns the titan's physics
		pcall(function() root:SetNetworkOwner(nil) end)

		-- distance along the ground, ignoring height
		local function flatDistance(a, b)
			local d = a - b
			return Vector3.new(d.X, 0, d.Z).Magnitude
		end

		-- nape = one-shot kill
		if nape then
			nape.Touched:Connect(function(hit)
				if dead then return end
				if hit.Name:lower():find("blade") then
					dead = true
					hum.Health = 0
				end
			end)
		end

		-- body = chip damage
		for _, part in ipairs(model:GetDescendants()) do
			if part:IsA("BasePart") and part.Name ~= "Nape" and part ~= root then
				part.Touched:Connect(function(hit)
					if dead then return end
					if hit.Name:lower():find("blade") then
						if os.clock() - lastBodyHit > BODY_HIT_CD then
							lastBodyHit = os.clock()
							hum:TakeDamage(BODY_DAMAGE)
						end
					end
				end)
			end
		end

		hum.Died:Connect(function() dead = true end)

		while not dead and hum.Health > 0 do
			local target, bestDist = nil, CHASE_RANGE
			for _, plr in ipairs(game.Players:GetPlayers()) do
				local char = plr.Character
				if char then
					local hrp  = char:FindFirstChild("HumanoidRootPart")
					local phum = char:FindFirstChildOfClass("Humanoid")
					if hrp and phum and phum.Health > 0 then
						local d = flatDistance(hrp.Position, root.Position)
						if d < bestDist then
							bestDist = d
							target = char
						end
					end
				end
			end

			if target then
				local trp = target:FindFirstChild("HumanoidRootPart")
				if trp then
					if bestDist > ATTACK_RANGE then
						hum:MoveTo(trp.Position)
					else
						if os.clock() - lastAttack > ATTACK_COOLDOWN then
							lastAttack = os.clock()
							local thum = target:FindFirstChildOfClass("Humanoid")
							if thum then thum:TakeDamage(ATTACK_DAMAGE) end
						end
					end
				end
			end
			task.wait(0.15)
		end
	]==]

	local s = Instance.new("Script")
	s.Name   = "TitanAI"
	s.Source = src
	s.Parent = model
	print("Titan AI installed: " .. model.Name)
end

-- install on every Titan in Workspace (models named with "Titan")
for _, m in ipairs(workspace:GetDescendants()) do
	if m:IsA("Model") and m.Name:find("Titan") and m:FindFirstChild("Humanoid") and m:FindFirstChild("Head") then
		addTitanAI(m)
	end
end
