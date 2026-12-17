-- Example server-only integration. Do not expose raw damage values to clients.
-- Place this logic inside trusted server-side Titan/weapon combat code.
local ServerScriptService = game:GetService("ServerScriptService")
local DestructionService = require(ServerScriptService:WaitForChild("AOT_DestructionService"))

local function onTitanStructureHit(structureModel, titanPlayer)
	-- Validate range, attack state, cooldown, and line of sight BEFORE this call.
	local ok, state = DestructionService.ApplyDamage(structureModel, 35, titanPlayer)
	if not ok then
		warn("Structure damage rejected:", state)
	end
end

-- Connect onTitanStructureHit to your server-validated hit detection.
-- This file intentionally does not create a client RemoteEvent or trust client damage.
