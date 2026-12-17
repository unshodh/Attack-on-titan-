-- Wall arc generator (written by the project owner).
-- How to use: paste into Roblox Studio's Command Bar (View > Command Bar) and
-- press Enter, or run it once from a Script. It builds anchored concrete wall
-- segments in a "WallArc" folder in Workspace. Edit the TEST call at the bottom
-- to change the arc. Each segment also gets an 8-stud lip on top, 10 studs
-- wider than the wall (5 studs past each face).

-- WALL ARC GENERATOR
local function makeWallArc(opts)
	opts = opts or {}
	local center    = opts.center or Vector3.new(0, 0, 0)
	local radius    = opts.radius or 500
	local startDeg  = opts.startDeg or 0
	local endDeg    = opts.endDeg or 360
	local segments  = opts.segments or 24
	local height    = opts.height or 120
	local thickness = opts.thickness or 20
	local color     = opts.color or Color3.fromRGB(150, 146, 138)

	local folder = Instance.new("Folder")
	folder.Name = "WallArc"
	folder.Parent = workspace

	local step = (endDeg - startDeg) / segments

	for i = 0, segments - 1 do
		local a0 = math.rad(startDeg + i * step)
		local a1 = math.rad(startDeg + (i + 1) * step)
		local mid = (a0 + a1) / 2
		local chord = 2 * radius * math.sin((a1 - a0) / 2)

		local p = Instance.new("Part")
		p.Name = "WallSegment_" .. i
		p.Anchored = true
		p.Size = Vector3.new(thickness, height, chord + 1)
		p.Color = color
		p.Material = Enum.Material.Concrete
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CFrame = CFrame.new(center + Vector3.new(math.cos(mid) * radius, height / 2, math.sin(mid) * radius))
			* CFrame.Angles(0, -mid, 0)
		p.Parent = folder

		-- raised walkway lip on the outer face
		local lip = Instance.new("Part")
		lip.Name = "WallLip_" .. i
		lip.Anchored = true
		lip.Size = Vector3.new(thickness + 10, 8, chord + 1)
		lip.Color = color
		lip.Material = Enum.Material.Concrete
		lip.TopSurface = Enum.SurfaceType.Smooth
		lip.BottomSurface = Enum.SurfaceType.Smooth
		lip.CFrame = p.CFrame * CFrame.new(0, height / 2 + 4, 0)
		lip.Parent = folder
	end

	return folder
end

-- TEST: a quarter-arc wall
makeWallArc{ center = Vector3.new(0,0,0), radius = 400, startDeg = 0, endDeg = 90, segments = 12, height = 120 }
