-- AOT blade combat math.
-- ModuleScript: ReplicatedStorage/AOT_Shared/AOT_CombatMath
-- Pure helpers shared by client (target picking) and server (validation), so
-- both sides agree on reach and damage.

local CombatMath = {}

-- Closest point on a part's box to a world point (the point itself when it
-- is inside the box).
function CombatMath.ClosestPointOnBox(point: Vector3, boxCFrame: CFrame, boxSize: Vector3): Vector3
	local localPoint = boxCFrame:PointToObjectSpace(point)
	local half = boxSize / 2
	local clamped = Vector3.new(
		math.clamp(localPoint.X, -half.X, half.X),
		math.clamp(localPoint.Y, -half.Y, half.Y),
		math.clamp(localPoint.Z, -half.Z, half.Z)
	)
	return boxCFrame:PointToWorldSpace(clamped)
end

-- Distance from a world point to a part's box; 0 when inside it.
function CombatMath.DistanceToBox(point: Vector3, boxCFrame: CFrame, boxSize: Vector3): number
	return (point - CombatMath.ClosestPointOnBox(point, boxCFrame, boxSize)).Magnitude
end

function CombatMath.Damage(relativeSpeed: number, config): number
	local speed = math.clamp(relativeSpeed, 0, config.SpeedCap)
	return config.BaseDamage + speed * config.SpeedDamageFactor
end

-- "Nape", "Leg", "Arm" or "Body", from the part's name. Titan models follow
-- the R15 part-name family (LeftUpperLeg, RightHand, ...).
function CombatMath.ClassifyPart(partName: string, napeName: string): string
	if partName == napeName then
		return "Nape"
	end
	if partName:find("Leg") or partName:find("Foot") then
		return "Leg"
	end
	if partName:find("Arm") or partName:find("Hand") then
		return "Arm"
	end
	return "Body"
end

return CombatMath
