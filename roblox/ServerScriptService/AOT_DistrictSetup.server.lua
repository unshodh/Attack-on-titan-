-- AOT district setup.
-- Script: ServerScriptService/AOT_DistrictSetup
-- Requires: ServerScriptService/AOT_DistrictBuilder
-- Builds District 01 at server start unless it is already in the place
-- (for example, baked in from the Command Bar). Titan, dummy and supply
-- systems pick up the district's tagged markers as soon as it appears.

local Builder = require(script.Parent:WaitForChild("AOT_DistrictBuilder"))

if not Builder.Find() then
	local started = os.clock()
	Builder.Build()
	print(("[AOT District] Built District_01 in %.2fs."):format(os.clock() - started))
end
