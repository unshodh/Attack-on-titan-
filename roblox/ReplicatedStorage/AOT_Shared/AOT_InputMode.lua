-- Tracks which kind of input the local player is using right now.
-- ModuleScript: ReplicatedStorage/AOT_Shared/AOT_InputMode (client only)
--
-- InputMode.Get() returns "KeyboardMouse", "Gamepad" or "Touch".
-- InputMode.LastGamepad() returns the Enum.UserInputType of the last pad used.
-- InputMode.Changed fires with the new mode.
-- Every LocalScript that requires this shares the same state.

local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local InputMode = {}

local changed = Instance.new("BindableEvent")
InputMode.Changed = changed.Event

local function classify(inputType: Enum.UserInputType): string?
	if inputType.Name:sub(1, 7) == "Gamepad" then
		return "Gamepad"
	elseif inputType == Enum.UserInputType.Touch then
		return "Touch"
	elseif inputType == Enum.UserInputType.Keyboard
		or inputType == Enum.UserInputType.MouseButton1
		or inputType == Enum.UserInputType.MouseButton2
		or inputType == Enum.UserInputType.MouseButton3
		or inputType == Enum.UserInputType.MouseWheel
		or inputType == Enum.UserInputType.MouseMovement
	then
		return "KeyboardMouse"
	end
	return nil -- Focus, Accelerometer, etc. don't change the mode
end

local current = "KeyboardMouse"
local lastGamepad = Enum.UserInputType.Gamepad1

local function startingMode(): string
	if GuiService:IsTenFootInterface() then
		return "Gamepad" -- console
	end
	local fromLast = classify(UserInputService:GetLastInputType())
	if fromLast then
		return fromLast
	end
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		return "Touch"
	end
	if UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled then
		return "Gamepad"
	end
	return "KeyboardMouse"
end

current = startingMode()

UserInputService.LastInputTypeChanged:Connect(function(inputType)
	local mode = classify(inputType)
	if mode == "Gamepad" then
		lastGamepad = inputType
	end
	if mode and mode ~= current then
		current = mode
		changed:Fire(mode)
	end
end)

function InputMode.Get(): string
	return current
end

function InputMode.IsGamepad(): boolean
	return current == "Gamepad"
end

function InputMode.LastGamepad(): Enum.UserInputType
	return lastGamepad
end

return InputMode
