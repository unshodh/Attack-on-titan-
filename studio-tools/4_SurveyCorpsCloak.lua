-- Survey Corps cloak model (written by the project owner, fixed by Claude).
-- How to use: paste into Roblox Studio's Command Bar (View > Command Bar) and
-- press Enter. Builds the cloak in Workspace, welded to an invisible anchored
-- Handle at the shoulders.
--
-- Fix: Roblox characters face -Z, so the cape now hangs at +Z (behind the
-- shoulders) and its tilt is reversed so the bottom flares out behind the
-- wearer. The original put it at -Z, in front of the chest.

-- CLOAK MODEL
local function makeCloak(opts)
	opts = opts or {}
	local pos   = opts.position or Vector3.new(0, 25, 0)
	local green = Color3.fromRGB(58, 90, 60)

	local model = Instance.new("Model")
	model.Name = "SurveyCorpsCloak"

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(1, 1, 1)
	handle.Transparency = 1
	handle.Anchored = true
	handle.CanCollide = false
	handle.CFrame = CFrame.new(pos)
	handle.Parent = model

	local function plate(name, size, offsetCF)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = green
		p.Material = Enum.Material.Fabric
		p.Anchored = false
		p.CanCollide = false
		p.Massless = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CFrame = handle.CFrame * offsetCF
		p.Parent = model

		local w = Instance.new("WeldConstraint")
		w.Part0 = handle
		w.Part1 = p
		w.Parent = p
		return p
	end

	-- shoulder mantle
	plate("Mantle", Vector3.new(6, 2, 3), CFrame.new(0, 0, 0))
	-- main cape, behind the wearer (+Z), bottom tilted further back
	plate("Cape", Vector3.new(5.5, 10, 0.4), CFrame.new(0, -5.5, 1.2) * CFrame.Angles(math.rad(-12), 0, 0))

	model.PrimaryPart = handle
	model.Parent = workspace
	return model
end

-- Placed to the side so it does not overlap the titan or the gear.
makeCloak{ position = Vector3.new(35, 25, 0) }
