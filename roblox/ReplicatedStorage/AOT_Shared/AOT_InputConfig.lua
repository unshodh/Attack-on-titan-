-- AOT input bindings, controller aim assist and rumble settings.
-- ModuleScript: ReplicatedStorage/AOT_Shared/AOT_InputConfig
--
-- Every gameplay action reads its keys from here, so the layout is changed in
-- one place. Gamepad names follow Roblox: ButtonL2/R2 are the triggers
-- (Xbox LT/RT), ButtonL1/R1 the bumpers (LB/RB).
--
-- Xbox layout: the actions used while flying sit on the triggers and bumpers,
-- so the right thumb never has to leave the camera stick.
--   LT  left hook (hold)        RT  right hook (hold)
--   LB  gas boost (hold)        RB  slash
--   A   jump, gas boost         X   slash
--   B   gas dash                Left stick click  Reel In launch
--   Y   reload blades           D-pad down  rumble on/off
--   Left stick while hooked: steer the swing (up / down / sideways)
--   D-pad up  menu / settings   (keyboard: M)

local InputConfig = {}

InputConfig.Bindings = {
	LeftHook = { Enum.KeyCode.Q, Enum.KeyCode.ButtonL2 },
	RightHook = { Enum.KeyCode.E, Enum.KeyCode.ButtonR2 },
	Boost = { Enum.KeyCode.Space, Enum.KeyCode.ButtonL1, Enum.KeyCode.ButtonA },
	Dash = { Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonB },
	ReelIn = { Enum.KeyCode.F, Enum.KeyCode.ButtonL3 },
	Slash = { Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonR1, Enum.KeyCode.ButtonX },
	Reload = { Enum.KeyCode.R, Enum.KeyCode.ButtonY },
	ToggleRumble = { Enum.KeyCode.ButtonDPadDown },
	Menu = { Enum.KeyCode.M, Enum.KeyCode.ButtonDPadUp },
}

-- Hook aim assist (gamepad only). When the crosshair itself isn't on a valid
-- hook point, nearby directions are tried in rings around it and the crosshair
-- moves to the first one the server would accept.
InputConfig.AimAssistEnabled = true
InputConfig.AimAssistRingsDegrees = { 1.5, 3, 4.5 }
InputConfig.AimAssistSamplesPerRing = 8

-- Controller rumble. Strengths are 0-1, durations in seconds.
InputConfig.RumbleEnabledByDefault = true
InputConfig.Rumble = {
	HookAttach = { motor = "Small", strength = 0.35, duration = 0.08 },
	Slash = { motor = "Small", strength = 0.2, duration = 0.05 },
	BodyHit = { motor = "Small", strength = 0.3, duration = 0.07 },
	LimbHit = { motor = "Large", strength = 0.35, duration = 0.1 },
	NapeHit = { motor = "Large", strength = 0.55, duration = 0.15 },
	NapeKill = { motor = "Large", strength = 0.9, duration = 0.35 },
	BladeBroken = { motor = "Large", strength = 0.4, duration = 0.2 },
}
InputConfig.RumbleBoostStrength = 0.08 -- small motor, held while boosting
InputConfig.RumbleGrabbedStrength = 0.45 -- large motor, pulsing while grabbed
InputConfig.RumbleTitanRange = 70 -- walking Titans closer than this shake the pad
InputConfig.RumbleTitanStrength = 0.3 -- at point-blank, for a 30-stud Titan

-- Button hints shown at the bottom left while a controller is in use.
InputConfig.ShowControllerHints = true

return InputConfig
