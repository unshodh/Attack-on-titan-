-- ODM gear model (written by the project owner).
-- How to use: paste into Roblox Studio's Command Bar (View > Command Bar) and
-- press Enter. Builds a simple part-based ODM gear model in Workspace, welded
-- to an invisible anchored Handle. Roblox characters face -Z, so +Z is the back:
-- the back unit and spools sit behind the Handle. Gas canisters stand upright
-- (a Cylinder's long axis is X; the 90-degree Z turn makes it vertical).
-- Note: to wear it on a character later, the Handle must be un-anchored and
-- welded to the character instead.

-- ODM GEAR MODEL
local function makeODMGear(opts)
	opts = opts or {}
	local pos = opts.position or Vector3.new(0, 20, 0)

	local metal  = Color3.fromRGB(70, 70, 75)
	local gas    = Color3.fromRGB(120, 130, 140)
	local bladeC = Color3.fromRGB(200, 200, 210)

	local model = Instance.new("Model")
	model.Name = "ODMGear"

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(1, 1, 1)
	handle.Transparency = 1
	handle.Anchored = true
	handle.CanCollide = false
	handle.CFrame = CFrame.new(pos)
	handle.Parent = model

	local function piece(name, size, color, offsetCF, shape)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.Material = Enum.Material.Metal
		p.Anchored = false
		p.CanCollide = false
		p.Massless = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if shape then p.Shape = shape end
		p.CFrame = handle.CFrame * offsetCF
		p.Parent = model

		local w = Instance.new("WeldConstraint")
		w.Part0 = handle
		w.Part1 = p
		w.Parent = p
		return p
	end

	-- back-mounted unit
	piece("BackUnit", Vector3.new(4, 3, 1.2), metal, CFrame.new(0, 0, 1))
	piece("SpoolL", Vector3.new(1.4, 1.4, 1.6), metal, CFrame.new(-1.2, 0, 1.4))
	piece("SpoolR", Vector3.new(1.4, 1.4, 1.6), metal, CFrame.new( 1.2, 0, 1.4))

	-- gas canisters on hips (cylinder axis is X in Roblox)
	piece("CanisterL", Vector3.new(3.5, 1.4, 1.4), gas,
		CFrame.new(-2.6, -2, 0.5) * CFrame.Angles(0, 0, math.rad(90)), Enum.PartType.Cylinder)
	piece("CanisterR", Vector3.new(3.5, 1.4, 1.4), gas,
		CFrame.new( 2.6, -2, 0.5) * CFrame.Angles(0, 0, math.rad(90)), Enum.PartType.Cylinder)

	-- sheathed blades
	piece("BladeL", Vector3.new(0.5, 8, 1.2), bladeC,
		CFrame.new(-3.4, -3, 1.2) * CFrame.Angles(math.rad(-15), 0, 0))
	piece("BladeR", Vector3.new(0.5, 8, 1.2), bladeC,
		CFrame.new( 3.4, -3, 1.2) * CFrame.Angles(math.rad(-15), 0, 0))

	model.PrimaryPart = handle
	model.Parent = workspace
	return model
end

-- Placed to the side so it does not overlap the titan.
makeODMGear{ position = Vector3.new(20, 20, 0) }
