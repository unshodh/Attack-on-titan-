-- Titan rig generator (written by the project owner, fixed by Claude).
-- How to use: paste into Roblox Studio's Command Bar (View > Command Bar) and
-- press Enter, or run it once from a Script. Builds a block titan in Workspace.
--
-- Changes from the original paste:
--  * Added a real "Torso" part. The original used HumanoidRootPart as the torso
--    and had no "Neck" joint, so the R6 Humanoid would die as soon as it spawned
--    (Humanoid.RequiresNeck is on by default).
--  * Joints now use the standard R6 names (RootJoint, Neck, Left/Right Shoulder,
--    Left/Right Hip) so the Humanoid and R6 tools recognise them.
--  * HipHeight: for R6 rigs it is an offset on top of the standard 2-stud legs,
--    so the original value (full leg length) would float the titan. It is now
--    the leg length minus 2. Still to verify in Studio.
--  * Added an optional `height` (total studs) that sets the scale for you.
--    scale = 1 is 28.5 studs tall, not 15 (legs 13 + torso 10 + head 5.5).

local function makeTitan(opts)
	opts = opts or {}
	local BASE_HEIGHT = 13 + 10 + 5.5 -- legs + torso + head at scale 1
	local s    = opts.height and (opts.height / BASE_HEIGHT) or (opts.scale or 1)
	local pos  = opts.position or Vector3.new(0, 0, 0)
	local skin = opts.color or Color3.fromRGB(214, 178, 156)
	local nm   = opts.name or "Titan"

	local function newPart(name, size, color)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Anchored = false
		p.CanCollide = true
		return p
	end

	local model = Instance.new("Model")
	model.Name = nm

	local torsoSize = Vector3.new(8, 10, 5) * s
	local headSize  = Vector3.new(5.5, 5.5, 5.5) * s
	local armSize   = Vector3.new(3, 12, 3) * s
	local legSize   = Vector3.new(3.5, 13, 3.5) * s

	local rootCF = CFrame.new(pos + Vector3.new(0, legSize.Y + torsoSize.Y / 2, 0))

	-- Invisible root, like a standard R6 rig.
	local root = newPart("HumanoidRootPart", torsoSize, skin)
	root.Transparency = 1
	root.CanCollide = false
	root.CFrame = rootCF
	root.Parent = model

	local torso = newPart("Torso", torsoSize, skin)
	torso.CFrame = rootCF
	torso.Parent = model

	local rootJoint = Instance.new("Motor6D")
	rootJoint.Name = "RootJoint"
	rootJoint.Part0 = root
	rootJoint.Part1 = torso
	rootJoint.Parent = root

	local function addLimb(partName, jointName, size, offset)
		local p = newPart(partName, size, skin)
		p.Massless = true
		p.CFrame = rootCF * offset
		p.Parent = model

		local m = Instance.new("Motor6D")
		m.Name = jointName
		m.Part0 = torso
		m.Part1 = p
		m.C0 = offset
		m.C1 = CFrame.new()
		m.Parent = torso
		return p
	end

	addLimb("Head", "Neck", headSize, CFrame.new(0, torsoSize.Y / 2 + headSize.Y / 2, 0))
	addLimb("Left Arm", "Left Shoulder", armSize,
		CFrame.new(-(torsoSize.X / 2 + armSize.X / 2), torsoSize.Y / 2 - armSize.Y / 2, 0))
	addLimb("Right Arm", "Right Shoulder", armSize,
		CFrame.new((torsoSize.X / 2 + armSize.X / 2), torsoSize.Y / 2 - armSize.Y / 2, 0))
	addLimb("Left Leg", "Left Hip", legSize,
		CFrame.new(-(legSize.X / 2 + 0.3 * s), -(torsoSize.Y / 2 + legSize.Y / 2), 0))
	addLimb("Right Leg", "Right Hip", legSize,
		CFrame.new((legSize.X / 2 + 0.3 * s), -(torsoSize.Y / 2 + legSize.Y / 2), 0))

	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R6
	hum.HipHeight = legSize.Y - 2 -- R6: offset above the standard 2-stud legs
	hum.WalkSpeed = 8
	hum.MaxHealth = 500
	hum.Health = 500
	hum.Parent = model

	model.PrimaryPart = root
	model.Parent = workspace
	return model
end

-- TEST: scale 1 titan at origin (28.5 studs tall).
-- For a set height instead, pass height, e.g. makeTitan{ height = 15, ... }.
makeTitan{ scale = 1, position = Vector3.new(0, 0, 0), name = "Titan_15m" }
