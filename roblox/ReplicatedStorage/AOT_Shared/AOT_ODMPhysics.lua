-- AOT ODM movement physics.
-- ModuleScript: ReplicatedStorage/AOT_Shared/AOT_ODMPhysics
-- Pure math with no Instances, so it can be reasoned about and tuned in
-- isolation. The client calls Step every frame while hooked or boosting and
-- writes the result to HumanoidRootPart.AssemblyLinearVelocity. Roblox still
-- applies gravity itself; Step only adds the ODM forces on top.

local Physics = {}

export type Anchor = {
	position: Vector3, -- current world position of the hook anchor
	ropeLength: number, -- current rope length; Step returns the updated value
}

export type StepInput = {
	position: Vector3, -- HumanoidRootPart position
	velocity: Vector3, -- HumanoidRootPart velocity
	anchors: { Anchor },
	boostDirection: Vector3?, -- unit vector, or nil when not boosting
	hasGas: boolean,
	dt: number,
}

-- Returns the new velocity and the new rope length for each anchor, in the
-- same order as input.anchors.
function Physics.Step(input: StepInput, config): (Vector3, { number })
	local velocity = input.velocity
	local acceleration = Vector3.zero
	local newLengths = table.create(#input.anchors)

	for index, anchor in ipairs(input.anchors) do
		local toAnchor = anchor.position - input.position
		local distance = toAnchor.Magnitude
		local ropeLength = anchor.ropeLength

		if distance > 1e-3 then
			local direction = toAnchor / distance

			-- A slack rope tightens to the current distance; it never lengthens.
			ropeLength = math.min(ropeLength, distance)
			if input.hasGas then
				ropeLength = math.max(config.MinRopeLength, ropeLength - config.ReelSpeed * input.dt)
				acceleration += direction * config.ReelPullAcceleration
			end

			local stretch = distance - ropeLength
			if stretch > 0 then
				-- Rope is taut: cancel motion away from the anchor (this is what
				-- turns falling into a swing) and pull back toward rope length.
				local outward = velocity:Dot(direction)
				if outward < 0 then
					velocity -= direction * outward
				end
				acceleration += direction * (stretch * config.RopeTensionStiffness)
			end
		end

		newLengths[index] = ropeLength
	end

	if input.boostDirection and input.hasGas then
		acceleration += input.boostDirection * config.BoostAcceleration
	end

	velocity *= math.max(0, 1 - config.AirDrag * input.dt)
	velocity += acceleration * input.dt

	local speed = velocity.Magnitude
	if speed > config.MaxSpeed then
		velocity *= config.MaxSpeed / speed
	end

	return velocity, newLengths
end

-- Gas change per second for the server's bookkeeping. Negative means drain.
function Physics.GasRate(attachedHooks: number, boosting: boolean, grounded: boolean, config): number
	if grounded and attachedHooks == 0 and not boosting then
		return config.GroundGasRegenPerSecond
	end
	local drain = attachedHooks * config.GasPerSecondPerHook
	if boosting then
		drain += config.BoostGasPerSecond
	end
	return -drain
end

return Physics
