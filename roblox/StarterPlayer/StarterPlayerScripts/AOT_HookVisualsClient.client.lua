-- AOT hook visuals: draws every player's ODM hooks and cables on this screen.
-- LocalScript: StarterPlayer/StarterPlayerScripts/AOT_HookVisualsClient
-- Requires: ReplicatedStorage/AOT_Shared/AOT_ODMConfig, AOT_HookHeadLayout
--           ServerScriptService/AOT_ODMMovementServer (publishes hook phases)
--
-- The server decides what each hook does and publishes it on the character:
--   ODM_HookShot_<side>   counts shots (a change = a new shot)
--   ODM_HookPhase_<side>  "out" | "hooked" | "back" | nil
--   ODM_HookTarget_<side> where the hook is flying, or where it bit
--   ODM_State/<side>Anchor  the anchor Attachment while hooked
-- This script animates the harpoon head and wire locally every frame, so hooks
-- fly smoothly on every screen. For your own character it starts the hook the
-- moment you press the key (AOT_ODMClient sets ODM_PredictShot_/Target_<side>
-- locally), then follows what the server decides.
--
-- Look: a harpoon (four-blade broadhead, built from AOT_HookHeadLayout), a thin
-- steel wire that whips while it flies and snaps straight when it bites, and a
-- puff of gas from the launcher on every shot.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local shared = ReplicatedStorage:WaitForChild("AOT_Shared")
local Config = require(shared:WaitForChild("AOT_ODMConfig"))
local HookLayout = require(shared:WaitForChild("AOT_HookHeadLayout"))

local localPlayer = Players.LocalPlayer

local SPEED = Config.HookTravelSpeed
local RETRACT_SPEED = Config.HookTravelSpeed * Config.HookRetractSpeedMultiplier
local SERVER_WAIT = 0.8 -- how long a predicted hook waits at its target for the server
local BITE = HookLayout.TipDepth * 0.55 -- how deep the point sinks into what it hits
local WHIP_AMPLITUDE = 0.07 -- × distance still to fly, capped below
local WHIP_MAX = 2.2
local SNAP_WOBBLE = 1.1 -- studs of wobble when the hook bites
local SMOKE_TEXTURE = "rbxasset://textures/particles/smoke_main.dds" -- ships with the Roblox client

local visualsFolder = Instance.new("Folder")
visualsFolder.Name = "AOT_HookVisuals"
visualsFolder.Parent = workspace

-- Harpoon template ----------------------------------------------------------------

local function buildHeadTemplate(): Model
	local model = Instance.new("Model")
	model.Name = "ODM_Hook"
	for _, piece in ipairs(HookLayout.Pieces) do
		local part: BasePart
		if piece.Shape == "Wedge" then
			part = Instance.new("WedgePart")
		else
			local p = Instance.new("Part")
			p.Shape = (Enum.PartType :: any)[piece.Shape] or Enum.PartType.Block
			part = p
		end
		part.Name = piece.Name
		part.Size = piece.Size
		part.Color = piece.Color
		local ok, material = pcall(function()
			return (Enum.Material :: any)[piece.Material]
		end)
		part.Material = if ok and material then material else Enum.Material.Metal
		part.Reflectance = piece.Reflectance or 0
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part:SetAttribute("Offset", CFrame.new(piece.Offset) * CFrame.Angles(piece.Rotation.X, piece.Rotation.Y, piece.Rotation.Z))
		part.Parent = model
	end
	return model
end

local headTemplate = buildHeadTemplate()

-- Per-side visual ------------------------------------------------------------------

type SideVisual = {
	side: string,
	mode: string, -- "hidden" | "flying" | "stuck" | "retracting"
	pos: Vector3, -- where the point of the hook is
	goal: Vector3,
	flyStart: number,
	arrivedAt: number?,
	stuckAt: number,
	seenShot: number, -- last server shot number seen
	expectShot: number, -- the server shot this visual belongs to
	predicted: boolean,
	model: Model,
	parts: { BasePart },
	offsets: { CFrame },
	cframes: { CFrame },
	endAttachment: Attachment,
	beam: Beam,
	puff: ParticleEmitter?,
}

local function newSideVisual(side: string): SideVisual
	local model = headTemplate:Clone()
	local parts, offsets, cframes = {}, {}, {}
	for _, child in ipairs(model:GetChildren()) do
		if child:IsA("BasePart") then
			table.insert(parts, child)
			table.insert(offsets, child:GetAttribute("Offset") or CFrame.identity)
			table.insert(cframes, CFrame.identity)
		end
	end

	local endAttachment = Instance.new("Attachment")
	endAttachment.Name = "ODM_HookEnd_" .. side
	endAttachment.Parent = workspace.Terrain

	local beam = Instance.new("Beam")
	beam.Name = "ODM_Cable_" .. side
	beam.Attachment1 = endAttachment
	beam.Width0 = Config.CableWidth
	beam.Width1 = Config.CableWidth
	beam.Color = ColorSequence.new(Config.CableColor)
	beam.LightInfluence = 0.4 -- a little shading, never lost in shadow or fog
	beam.Brightness = 1.2
	beam.FaceCamera = true
	beam.Segments = 16
	beam.Enabled = false
	beam.Parent = visualsFolder

	return {
		side = side,
		mode = "hidden",
		pos = Vector3.zero,
		goal = Vector3.zero,
		flyStart = 0,
		arrivedAt = nil,
		stuckAt = 0,
		seenShot = 0,
		expectShot = 0,
		predicted = false,
		model = model,
		parts = parts,
		offsets = offsets,
		cframes = cframes,
		endAttachment = endAttachment,
		beam = beam,
		puff = nil,
	}
end

local function destroySideVisual(vis: SideVisual)
	vis.model:Destroy()
	vis.beam:Destroy()
	vis.endAttachment:Destroy()
	if vis.puff then
		vis.puff:Destroy()
	end
end

-- Where the cable leaves the character: the hip launcher, else the hand, else the hips.
local function launcherAttachment(character: Model, side: string): Attachment?
	local partName = side == "Left" and Config.LeftCableBodyPart or Config.RightCableBodyPart
	local attachmentName = side == "Left" and Config.LeftCableAttachment or Config.RightCableAttachment
	local body = character:FindFirstChild(partName)
	local attachment = body and body:FindFirstChild(attachmentName)
	if attachment and attachment:IsA("Attachment") then
		return attachment
	end
	local hand = character:FindFirstChild(side .. "Hand")
	attachment = hand and hand:FindFirstChild(side .. "GripAttachment")
	if attachment and attachment:IsA("Attachment") then
		return attachment
	end
	return nil
end

local function gasPuff(vis: SideVisual, origin: Attachment)
	if not vis.puff or vis.puff.Parent ~= origin then
		if vis.puff then
			vis.puff:Destroy()
		end
		local puff = Instance.new("ParticleEmitter")
		puff.Name = "ODM_HookPuff"
		puff.Texture = SMOKE_TEXTURE
		puff.Color = ColorSequence.new(Color3.fromRGB(235, 236, 240))
		puff.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.25),
			NumberSequenceKeypoint.new(1, 1.4),
		})
		puff.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.35),
			NumberSequenceKeypoint.new(1, 1),
		})
		puff.Lifetime = NumberRange.new(0.25, 0.45)
		puff.Speed = NumberRange.new(6, 14)
		puff.SpreadAngle = Vector2.new(18, 18)
		puff.Drag = 5
		puff.EmissionDirection = Enum.NormalId.Front
		puff.Rate = 0
		puff.LightInfluence = 0.5
		puff.Parent = origin
		vis.puff = puff
	end
	(vis.puff :: ParticleEmitter):Emit(10)
end

local function startFlight(vis: SideVisual, origin: Attachment?, from: Vector3, goal: Vector3, now: number)
	vis.mode = "flying"
	vis.pos = from
	vis.goal = goal
	vis.flyStart = now
	vis.arrivedAt = nil
	vis.model.Parent = visualsFolder
	vis.beam.Enabled = true
	if origin then
		gasPuff(vis, origin)
	end
end

local function hide(vis: SideVisual)
	vis.mode = "hidden"
	vis.model.Parent = nil
	vis.beam.Enabled = false
	vis.predicted = false
end

local function step(current: Vector3, goal: Vector3, distance: number): (Vector3, boolean)
	local toGo = goal - current
	if toGo.Magnitude <= distance then
		return goal, true
	end
	return current + toGo.Unit * distance, false
end

-- Per-character tracking -------------------------------------------------------

type Tracked = {
	character: Model,
	isLocal: boolean,
	sides: { [string]: SideVisual },
	connections: { RBXScriptConnection },
}

local tracked: { [Model]: Tracked } = {}

local function untrack(character: Model)
	local entry = tracked[character]
	if not entry then
		return
	end
	tracked[character] = nil
	for _, connection in ipairs(entry.connections) do
		connection:Disconnect()
	end
	for _, vis in pairs(entry.sides) do
		destroySideVisual(vis)
	end
end

local function track(character: Model, isLocal: boolean)
	if tracked[character] then
		return
	end
	local entry: Tracked = { character = character, isLocal = isLocal, sides = {}, connections = {} }
	for _, side in ipairs(Config.Sides) do
		local vis = newSideVisual(side)
		vis.seenShot = character:GetAttribute("ODM_HookShot_" .. side) or 0
		vis.expectShot = vis.seenShot
		entry.sides[side] = vis
		if isLocal then
			-- Your own shots start the moment you press the key.
			table.insert(entry.connections, character:GetAttributeChangedSignal("ODM_PredictShot_" .. side):Connect(function()
				local target = character:GetAttribute("ODM_PredictTarget_" .. side)
				local origin = launcherAttachment(character, side)
				if typeof(target) ~= "Vector3" or not origin then
					return
				end
				vis.predicted = true
				vis.expectShot = vis.seenShot + 1
				startFlight(vis, origin, origin.WorldPosition, target, os.clock())
			end))
		end
	end
	table.insert(entry.connections, character.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			untrack(character)
		end
	end))
	tracked[character] = entry
end

local function watchPlayer(player: Player)
	local function onCharacter(character: Model)
		track(character, player == localPlayer)
	end
	if player.Character then
		onCharacter(player.Character)
	end
	player.CharacterAdded:Connect(onCharacter)
	player.CharacterRemoving:Connect(untrack)
end

for _, player in ipairs(Players:GetPlayers()) do
	watchPlayer(player)
end
Players.PlayerAdded:Connect(watchPlayer)

-- Per-frame update ---------------------------------------------------------------

local function anchorFor(character: Model, side: string): Attachment?
	local stateFolder = character:FindFirstChild(Config.StateFolderName)
	local value = stateFolder and stateFolder:FindFirstChild(side .. "Anchor")
	local anchor = value and (value :: ObjectValue).Value
	if anchor and anchor:IsA("Attachment") and anchor.Parent then
		return anchor
	end
	return nil
end

local function updateSide(entry: Tracked, vis: SideVisual, now: number, dt: number)
	local character = entry.character
	local side = vis.side
	local origin = launcherAttachment(character, side)
	local phase = character:GetAttribute("ODM_HookPhase_" .. side)
	local shot = character:GetAttribute("ODM_HookShot_" .. side) or 0
	local serverTarget = character:GetAttribute("ODM_HookTarget_" .. side)

	-- A new shot from the server.
	if shot ~= vis.seenShot then
		vis.seenShot = shot
		if entry.isLocal and vis.predicted and shot <= vis.expectShot and vis.mode == "flying" then
			-- The shot we already drew: aim at what the server's hook really caught.
			if typeof(serverTarget) == "Vector3" then
				vis.goal = serverTarget
			end
		elseif phase == "out" or phase == "hooked" then
			vis.predicted = false
			vis.expectShot = shot
			local from = if origin then origin.WorldPosition else vis.pos
			startFlight(vis, origin, from, if typeof(serverTarget) == "Vector3" then serverTarget else from, now)
		end
	end

	local current = vis.seenShot >= vis.expectShot -- the server has caught up with this shot
	local anchor = if current and phase == "hooked" then anchorFor(character, side) else nil
	local originPos = if origin then origin.WorldPosition else vis.pos

	if vis.mode == "hidden" then
		return
	elseif vis.mode == "flying" then
		if current and (phase == "back" or (phase == nil and not anchor and vis.arrivedAt == nil and now - vis.flyStart > 0.1)) then
			vis.mode = "retracting"
		else
			local goal = if anchor then anchor.WorldPosition else vis.goal
			local arrived
			vis.pos, arrived = step(vis.pos, goal, SPEED * dt)
			if arrived then
				vis.arrivedAt = vis.arrivedAt or now
				if anchor then
					vis.mode = "stuck"
					vis.stuckAt = now
				elseif current and phase == "out" then
					-- The server's hook is still on its way: wait for it.
				elseif now - (vis.arrivedAt :: number) > SERVER_WAIT then
					vis.mode = "retracting" -- the server never took the shot
				end
			end
		end
	elseif vis.mode == "stuck" then
		if anchor then
			vis.pos = anchor.WorldPosition
		else
			vis.mode = "retracting"
		end
	end
	if vis.mode == "retracting" then
		local done
		vis.pos, done = step(vis.pos, originPos, RETRACT_SPEED * dt)
		if done or (vis.pos - originPos).Magnitude < 1.5 then
			hide(vis)
			return
		end
	end

	-- Draw: the eye sits behind the point; the head points along the wire.
	local along = vis.pos - originPos
	local direction = if along.Magnitude > 1e-3 then along.Unit else Vector3.new(0, 0, -1)
	local eye = if vis.mode == "stuck" then vis.pos - direction * BITE else vis.pos - direction * HookLayout.TipDepth
	local root = CFrame.lookAt(eye, eye + direction)
	for index, part in ipairs(vis.parts) do
		vis.cframes[index] = root * vis.offsets[index]
	end
	workspace:BulkMoveTo(vis.parts, vis.cframes, Enum.BulkMoveMode.FireCFrameChanged)
	vis.endAttachment.WorldPosition = eye

	-- The wire: whips while flying, wobbles once when it bites, then straight.
	local beam = vis.beam
	if origin and beam.Attachment0 ~= origin then
		beam.Attachment0 = origin
	end
	beam.Enabled = origin ~= nil
	local curve = 0
	if vis.mode == "flying" then
		local remaining = (vis.goal - vis.pos).Magnitude
		curve = math.min(WHIP_MAX, remaining * WHIP_AMPLITUDE) * math.sin((now - vis.flyStart) * 28)
	elseif vis.mode == "stuck" then
		local t = now - vis.stuckAt
		curve = SNAP_WOBBLE * math.exp(-t * 12) * math.sin(t * 45)
	elseif vis.mode == "retracting" then
		curve = math.min(1.2, along.Magnitude * 0.03) * math.sin(now * 22)
	end
	beam.CurveSize0 = curve
	beam.CurveSize1 = -curve
end

RunService.RenderStepped:Connect(function(dt)
	local now = os.clock()
	for _, entry in pairs(tracked) do
		for _, vis in pairs(entry.sides) do
			updateSide(entry, vis, now, dt)
		end
	end
end)
