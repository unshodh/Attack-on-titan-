-- AOT Titan AI controller.
-- ModuleScript: ServerScriptService/AOT_TitanController
-- Requires: ReplicatedStorage/AOT_Shared/AOT_TitanConfig
--
-- One controller per Titan, updated by AOT_TitanService every TickSeconds.
-- Behaviour:
--   wander  - stroll to random points around the spawn when nobody is near
--   chase   - walk at the chosen player (Abnormals sometimes pick a random one
--             and charge); head turns to watch the target
--   grab    - telegraphed: the right arm rises for GrabWindup seconds, then
--             catches anyone near the hand
--   hold    - the player is held in the hand for HoldSeconds; cutting the arm
--             (AOT_DisarmedUntil) frees them, otherwise they are eaten
--   limbs   - leg cuts (AOT_CrippledUntil) stop it walking; arm cuts stop grabs
--   death   - when AOT_Dead is set (nape cut) it topples, steams and fades
-- Movement follows PathfindingService paths through the streets, and goes
-- straight at nearby goals or when no path exists.

local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("AOT_Shared"):WaitForChild("AOT_TitanConfig"))

local Controller = {}
Controller.__index = Controller

local DEFAULT_R15_HEIGHT = 5.3 -- approximate height of an unscaled R15 rig
local MAX_NECK_YAW = math.rad(70)
local MAX_NECK_PITCH = math.rad(45)
local ARM_RAISE_ANGLE = math.rad(100)

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function aliveCharacterRoot(player: Player): (Model?, Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return character, humanoid, root
	end
	return nil, nil, nil
end

function Controller.new(model: Model, spawnPosition: Vector3, wanderRadius: number, onRemoved: () -> ())
	local typeName = model:GetAttribute(Config.TitanTypeAttribute)
	local typeConfig = Config.Types[typeName] or Config.Types.Pure
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local head = model:FindFirstChild("Head") :: BasePart
	local upperTorso = model:FindFirstChild("UpperTorso") :: BasePart
	local rightUpperArm = model:FindFirstChild("RightUpperArm")
	local neck = head and head:FindFirstChild("Neck")
	local shoulder = rightUpperArm and rightUpperArm:FindFirstChild("RightShoulder")

	local self = setmetatable({
		model = model,
		typeConfig = typeConfig,
		height = (function()
			local h = model:GetAttribute(Config.HeightAttribute)
			return if typeof(h) == "number" and h > 0 then h else typeConfig.Height
		end)(),
		humanoid = humanoid,
		root = model:FindFirstChild("HumanoidRootPart") :: BasePart,
		head = head,
		upperTorso = upperTorso,
		rightHand = model:FindFirstChild("RightHand") :: BasePart,
		neck = neck and neck:IsA("Motor6D") and neck or nil,
		shoulder = shoulder and shoulder:IsA("Motor6D") and shoulder or nil,
		spawnPosition = spawnPosition,
		wanderRadius = wanderRadius,
		onRemoved = onRemoved,

		dead = false,
		target = nil :: Player?,
		retargetAt = 0,
		wanderGoal = nil :: Vector3?,
		nextWanderAt = 0,
		unstickUntil = 0,
		progressPosition = Vector3.zero,
		progressTime = os.clock(),
		chargeUntil = 0,
		nextChargeAt = 0,
		windupEndsAt = nil :: number?,
		grabCooldownUntil = 0,
		held = nil,
		neckYaw = 0,
		neckPitch = 0,
		armRaise = 0,
		animations = {},

		path = nil :: Path?,
		pathPending = false,
		waypoints = nil :: { Vector3 }?,
		waypointIndex = 0,
		pathGoal = nil :: Vector3?,
		pathExpiresAt = 0,
	}, Controller)

	if Config.UsePathfinding then
		self.path = PathfindingService:CreatePath({
			AgentRadius = self.height * Config.PathAgentRadiusFraction,
			AgentHeight = self.height,
			AgentCanJump = false,
			AgentCanClimb = false,
			WaypointSpacing = 12,
		})
	end

	self.neckC0 = self.neck and self.neck.C0
	self.shoulderC0 = self.shoulder and self.shoulder.C0
	self.progressPosition = self.root.Position
	self:_loadAnimations()

	humanoid.Died:Connect(function()
		self:_die()
	end)
	return self
end

-- Animations ------------------------------------------------------------------

function Controller:_loadAnimations()
	local animator = self.humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end
	for key, id in pairs({ idle = Config.IdleAnimationId, walk = Config.WalkAnimationId }) do
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local ok, track = pcall(function()
			return animator:LoadAnimation(animation)
		end)
		if ok and track then
			track.Looped = true
			self.animations[key] = track
		end
	end
	if self.animations.idle then
		self.animations.idle:Play()
	end
end

function Controller:_updateAnimations()
	local walk = self.animations.walk
	if not walk then
		return
	end
	local speed = flat(self.root.AssemblyLinearVelocity).Magnitude
	if speed > 0.5 then
		if not walk.IsPlaying then
			walk:Play(0.3)
		end
		-- Match stride to size: a default rig walks at 16 studs/s at speed 1.
		local scale = self.height / DEFAULT_R15_HEIGHT
		walk:AdjustSpeed(math.clamp(speed / (16 * scale), 0.05, 3))
	elseif walk.IsPlaying then
		walk:Stop(0.4)
	end
end

-- Targeting ---------------------------------------------------------------------

function Controller:_isValidTarget(player: Player?, range: number): boolean
	if not player or player.Parent == nil then
		return false
	end
	local character, _, root = aliveCharacterRoot(player)
	if not character or character:GetAttribute(Config.GrabbedAttribute) then
		return false
	end
	return (root.Position - self.root.Position).Magnitude <= range
end

function Controller:_chooseTarget(now: number)
	local range = self.typeConfig.DetectionRange
	if now < self.retargetAt and self:_isValidTarget(self.target, range * 1.25) then
		return -- keep chasing; a little extra range so targets aren't dropped at the edge
	end

	local candidates = {}
	local nearest, nearestDistance = nil, math.huge
	for _, player in ipairs(Players:GetPlayers()) do
		if self:_isValidTarget(player, range) then
			table.insert(candidates, player)
			local _, _, root = aliveCharacterRoot(player)
			local distance = (root.Position - self.root.Position).Magnitude
			if distance < nearestDistance then
				nearest, nearestDistance = player, distance
			end
		end
	end

	if #candidates > 1 and math.random() < self.typeConfig.IgnoreNearestChance then
		self.target = candidates[math.random(1, #candidates)]
	else
		self.target = nearest
	end
	self.retargetAt = now + self.typeConfig.RetargetSeconds
end

-- Grabbing ----------------------------------------------------------------------

function Controller:_groundY(): number
	return self.root.Position.Y - self.humanoid.HipHeight - self.root.Size.Y / 2
end

function Controller:_canStartGrab(targetRoot: BasePart, now: number, disarmed: boolean): boolean
	if disarmed or now < self.grabCooldownUntil or not self.rightHand then
		return false
	end
	local horizontal = flat(targetRoot.Position - self.root.Position).Magnitude
	local heightAboveGround = targetRoot.Position.Y - self:_groundY()
	return horizontal <= self.height * self.typeConfig.GrabTriggerFraction
		and heightAboveGround <= self.height * self.typeConfig.GrabReachFraction
end

function Controller:_resolveGrab(now: number)
	self.windupEndsAt = nil
	self.grabCooldownUntil = now + self.typeConfig.GrabCooldown
	local radius = self.height * self.typeConfig.GrabRadiusFraction
	local handPosition = self.rightHand.Position

	-- Catch whoever is closest to the hand, not only the chased target.
	local best, bestDistance = nil, radius
	for _, player in ipairs(Players:GetPlayers()) do
		local character, _, root = aliveCharacterRoot(player)
		if character and not character:GetAttribute(Config.GrabbedAttribute) then
			local distance = (root.Position - handPosition).Magnitude
			if distance <= bestDistance then
				best, bestDistance = player, distance
			end
		end
	end
	if best then
		self:_grab(best, now)
	end
end

function Controller:_grab(player: Player, now: number)
	local character, humanoid, root = aliveCharacterRoot(player)
	if not character then
		return
	end
	character:SetAttribute(Config.GrabbedAttribute, true)
	humanoid.PlatformStand = true
	pcall(function()
		root:SetNetworkOwner(nil) -- the server moves a held player
	end)

	local weld = Instance.new("Weld")
	weld.Name = "AOT_TitanGrip"
	weld.Part0 = self.rightHand
	weld.Part1 = root
	weld.C0 = CFrame.new(0, -self.rightHand.Size.Y * 0.6, 0)
	weld.Parent = self.rightHand

	self.held = {
		player = player,
		character = character,
		humanoid = humanoid,
		root = root,
		weld = weld,
		releaseAt = now + self.typeConfig.HoldSeconds,
	}
end

function Controller:_release(now: number)
	local held = self.held
	if not held then
		return
	end
	self.held = nil
	self.grabCooldownUntil = now + self.typeConfig.GrabCooldown
	held.weld:Destroy()
	if held.character.Parent then
		held.character:SetAttribute(Config.GrabbedAttribute, nil)
		held.humanoid.PlatformStand = false
		-- Toss them clear so they aren't immediately grabbed again.
		held.root.AssemblyLinearVelocity = self.root.CFrame.LookVector * 35 + Vector3.new(0, 45, 0)
		if held.player.Parent then
			pcall(function()
				held.root:SetNetworkOwner(held.player)
			end)
		end
	end
end

function Controller:_updateHold(now: number, disarmed: boolean)
	local held = self.held
	if disarmed or held.character.Parent == nil or held.humanoid.Health <= 0 or held.player.Parent == nil then
		self:_release(now) -- a teammate cut the arm, or the player is gone
	elseif now >= held.releaseAt then
		held.humanoid:TakeDamage(self.typeConfig.EatDamage)
		self:_release(now)
	end
end

-- Movement ----------------------------------------------------------------------

function Controller:_pickWanderGoal(now: number)
	local angle = math.random() * math.pi * 2
	local distance = math.sqrt(math.random()) * self.wanderRadius
	self.wanderGoal = self.spawnPosition + Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance)
	self.nextWanderAt = now + math.random(6, 11)
end

function Controller:_checkStuck(now: number, tryingToMove: boolean)
	if not tryingToMove then
		self.progressPosition = self.root.Position
		self.progressTime = now
		return
	end
	if flat(self.root.Position - self.progressPosition).Magnitude > 2 then
		self.progressPosition = self.root.Position
		self.progressTime = now
	elseif now - self.progressTime > Config.StuckSeconds then
		-- Blocked by something: hop and wander elsewhere for a moment.
		self.humanoid.Jump = true
		self:_pickWanderGoal(now)
		self.unstickUntil = now + 3
		self.progressPosition = self.root.Position
		self.progressTime = now
	end
end

-- Pathfinding -------------------------------------------------------------------

function Controller:_requestPath(goal: Vector3, now: number)
	self.pathPending = true
	local start = self.root.Position
	-- ComputeAsync yields, so it runs off the shared AI loop.
	task.spawn(function()
		local ok = pcall(function()
			self.path:ComputeAsync(start, goal)
		end)
		if self.dead then
			return
		end
		self.pathPending = false
		self.pathGoal = goal
		if ok and self.path.Status == Enum.PathStatus.Success then
			self.waypoints = {}
			for _, waypoint in ipairs(self.path:GetWaypoints()) do
				table.insert(self.waypoints, waypoint.Position)
			end
			self.waypointIndex = 2 -- the first waypoint is the start position
			self.pathExpiresAt = os.clock() + Config.PathRecomputeSeconds
		else
			-- No route (often a target on a rooftop): walk straight and let the
			-- stuck handling take over; retry less often.
			self.waypoints = nil
			self.pathExpiresAt = os.clock() + Config.PathRecomputeSeconds * 2
		end
	end)
end

function Controller:_moveToward(goal: Vector3, now: number)
	-- Path to the ground under the target: a flying player is often 50-150
	-- studs up, and a path to a point in the air comes back empty.
	goal = Vector3.new(goal.X, self:_groundY(), goal.Z)
	if not self.path or flat(goal - self.root.Position).Magnitude <= Config.PathDirectRange then
		self.humanoid:MoveTo(goal)
		return
	end

	local goalMoved = not self.pathGoal or flat(goal - self.pathGoal).Magnitude > Config.PathGoalMoveThreshold
	-- At most two path requests a second: a flyer "moves" every tick.
	if not self.pathPending and now >= (self.nextPathAt or 0) and (goalMoved or now >= self.pathExpiresAt) then
		self.nextPathAt = now + 0.5
		self:_requestPath(goal, now)
	end

	-- Keep following the current path until a fresh one arrives.
	local waypoints = self.waypoints
	if not waypoints then
		self.humanoid:MoveTo(goal) -- until a fresh path arrives
		return
	end
	while self.waypointIndex <= #waypoints
		and flat(waypoints[self.waypointIndex] - self.root.Position).Magnitude <= Config.PathWaypointReach do
		self.waypointIndex += 1
	end
	if self.waypointIndex > #waypoints then
		self.humanoid:MoveTo(goal)
	else
		self.humanoid:MoveTo(waypoints[self.waypointIndex])
	end
end

-- Head and arm poses --------------------------------------------------------------

function Controller:_updatePose(dt: number, lookAt: Vector3?, armTarget: number)
	local blend = math.clamp(dt * 6, 0, 1)

	if self.neck and self.neckC0 and self.upperTorso then
		local yaw, pitch = 0, 0
		if lookAt then
			local direction = self.upperTorso.CFrame:VectorToObjectSpace(lookAt - self.head.Position)
			if direction.Magnitude > 1e-3 then
				direction = direction.Unit
				yaw = math.clamp(math.atan2(-direction.X, -direction.Z), -MAX_NECK_YAW, MAX_NECK_YAW)
				pitch = math.clamp(math.asin(direction.Y), -MAX_NECK_PITCH, MAX_NECK_PITCH)
			end
		end
		self.neckYaw += (yaw - self.neckYaw) * blend
		self.neckPitch += (pitch - self.neckPitch) * blend
		self.neck.C0 = self.neckC0 * CFrame.Angles(0, self.neckYaw, 0) * CFrame.Angles(self.neckPitch, 0, 0)
	end

	if self.shoulder and self.shoulderC0 then
		self.armRaise += (armTarget - self.armRaise) * math.clamp(dt * 8, 0, 1)
		self.shoulder.C0 = self.shoulderC0 * CFrame.Angles(ARM_RAISE_ANGLE * self.armRaise, 0, 0)
	end
end

-- Main update ---------------------------------------------------------------------

function Controller:Update(now: number, dt: number)
	if self.dead then
		return
	end
	if not self.model.Parent or not self.root.Parent then
		self:_die()
		return
	end
	if self.model:GetAttribute(Config.DeadAttribute) == true or self.humanoid.Health <= 0 then
		self:_die()
		return
	end

	local serverNow = workspace:GetServerTimeNow()
	local crippled = (self.model:GetAttribute(Config.CrippledUntilAttribute) or 0) > serverNow
	local disarmed = (self.model:GetAttribute(Config.DisarmedUntilAttribute) or 0) > serverNow
	local config = self.typeConfig

	local lookAt: Vector3? = nil
	local armTarget = 0
	local speed = config.WalkSpeed
	local moveGoal: Vector3? = nil

	if self.held then
		self:_updateHold(now, disarmed)
		armTarget = self.held and 0.75 or 0
		speed = 0
		lookAt = self.rightHand.Position
	else
		self:_chooseTarget(now)
		local targetRoot: BasePart? = nil
		if self.target then
			targetRoot = select(3, aliveCharacterRoot(self.target))
		end

		if self.windupEndsAt then
			if disarmed then
				self.windupEndsAt = nil -- arm cut mid-reach
				self.grabCooldownUntil = now + config.GrabCooldown
			elseif now >= self.windupEndsAt then
				self:_resolveGrab(now)
			else
				armTarget = 1
				speed = config.WalkSpeed * 0.3 -- keep turning toward the target
			end
		end

		if targetRoot and now >= self.unstickUntil then
			lookAt = targetRoot.Position
			moveGoal = targetRoot.Position
			if not self.windupEndsAt and not self.held and self:_canStartGrab(targetRoot, now, disarmed) then
				self.windupEndsAt = now + config.GrabWindup
				armTarget = 1
			end

			if config.ChargeSpeed then
				local distance = flat(targetRoot.Position - self.root.Position).Magnitude
				if now >= self.nextChargeAt and distance > config.ChargeMinDistance then
					self.chargeUntil = now + config.ChargeSeconds
					self.nextChargeAt = now + config.ChargeCooldown
				end
				if now < self.chargeUntil and not self.windupEndsAt then
					speed = config.ChargeSpeed
					if math.random() < 0.1 * Config.TickSeconds then
						self.humanoid.Jump = true -- Abnormals lurch unpredictably
					end
				end
			end
		else
			if not self.wanderGoal or now >= self.nextWanderAt
				or flat(self.wanderGoal - self.root.Position).Magnitude < 8 then
				self:_pickWanderGoal(now)
			end
			moveGoal = self.wanderGoal
			speed = config.WalkSpeed * 0.6
		end
	end

	if crippled then
		speed = 0
	end
	self.humanoid.WalkSpeed = speed
	if moveGoal and speed > 0 then
		self:_moveToward(moveGoal, now)
	else
		self.humanoid:MoveTo(self.root.Position)
	end

	self:_checkStuck(now, moveGoal ~= nil and speed > 0)
	self:_updatePose(dt, lookAt, armTarget)
	self:_updateAnimations()
end

-- Death ---------------------------------------------------------------------------

function Controller:_die()
	if self.dead then
		return
	end
	self.dead = true
	self:_release(os.clock())
	for _, track in pairs(self.animations) do
		track:Stop(0.2)
	end
	if self.humanoid.Parent and self.humanoid.Health > 0 then
		self.humanoid.Health = 0
	end
	self.model:SetAttribute(Config.DeadAttribute, true)

	if self.model.Parent and self.upperTorso and self.upperTorso.Parent then
		local steam = Instance.new("ParticleEmitter")
		steam.Name = "DeathSteam"
		steam.Color = ColorSequence.new(Color3.fromRGB(240, 235, 235))
		steam.Size = NumberSequence.new(self.height * 0.08, self.height * 0.3)
		steam.Transparency = NumberSequence.new(0.3, 1)
		steam.Lifetime = NumberRange.new(1.5, 3)
		steam.Speed = NumberRange.new(4, 10)
		steam.Rate = 30
		steam.SpreadAngle = Vector2.new(180, 180)
		steam.Parent = self.upperTorso

		local fade = TweenInfo.new(Config.DespawnSeconds * 0.8, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, Config.DespawnSeconds * 0.2)
		for _, part in ipairs(self.model:GetDescendants()) do
			if part:IsA("BasePart") and part.Transparency < 1 then
				TweenService:Create(part, fade, { Transparency = 1 }):Play()
			end
		end
	end

	task.delay(Config.DespawnSeconds, function()
		self.model:Destroy()
		self.onRemoved()
	end)
end

return Controller
