-- AOT supply stations.
-- ModuleScript: ReplicatedStorage/AOT_Shared/AOT_SupplyStations
-- A supply station is any Model or BasePart tagged "AOT_SupplyStation".
-- Standing within Radius of one refills ODM gas (AOT_ODMMovementServer) and
-- blades (AOT_CombatServer). AOT_DistrictBuilder places three in District 01.

local CollectionService = game:GetService("CollectionService")

local SupplyStations = {
	Tag = "AOT_SupplyStation",
	Radius = 18, -- studs from the station's pivot
}

local function stationPosition(station: Instance): Vector3?
	if station:IsA("Model") then
		return station:GetPivot().Position
	elseif station:IsA("BasePart") then
		return station.Position
	end
	return nil
end

function SupplyStations.IsNear(position: Vector3): boolean
	for _, station in ipairs(CollectionService:GetTagged(SupplyStations.Tag)) do
		local stationPos = station:IsDescendantOf(workspace) and stationPosition(station)
		if stationPos and (stationPos - position).Magnitude <= SupplyStations.Radius then
			return true
		end
	end
	return false
end

return SupplyStations
