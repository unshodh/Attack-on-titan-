-- Standard R15 character audit
-- Place in ServerScriptService. This script only reports; it does not modify rigs.
-- It deliberately rejects R6/custom rigs for player characters.

local Players = game:GetService("Players")

local REQUIRED_PARTS = {
	"HumanoidRootPart",
	"Head",
	"UpperTorso",
	"LowerTorso",
	"LeftUpperArm",
	"LeftLowerArm",
	"LeftHand",
	"RightUpperArm",
	"RightLowerArm",
	"RightHand",
	"LeftUpperLeg",
	"LeftLowerLeg",
	"LeftFoot",
	"RightUpperLeg",
	"RightLowerLeg",
	"RightFoot",
}

local function auditCharacter(character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		warn("[AOT R15 Audit] No Humanoid found:", character:GetFullName())
		return
	end

	local passed = true
	if humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		warn("[AOT R15 Audit] REJECTED: expected R15, got", humanoid.RigType.Name)
		passed = false
	end

	for _, partName in ipairs(REQUIRED_PARTS) do
		local part = character:FindFirstChild(partName)
		if not part or not part:IsA("BasePart") then
			warn("[AOT R15 Audit] Missing body part:", partName)
			passed = false
		end
	end

	local motorCount = 0
	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant:IsA("Motor6D") then
			motorCount += 1
		end
	end
	if motorCount < 15 then
		warn(("[AOT R15 Audit] Suspiciously few Motor6D joints (%d); inspect the rig."):format(motorCount))
		passed = false
	end

	if passed then
		print(("[AOT R15 Audit] PASS: %s has an R15 Humanoid, required body parts, and joint structure."):format(character.Name))
	else
		warn("[AOT R15 Audit] FAIL: inspect the warnings above for", character:GetFullName())
	end
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		task.defer(auditCharacter, character)
	end)
	if player.Character then
		task.defer(auditCharacter, player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
end
