# Xbox controller support (v1)

The game is fully playable on an Xbox controller, on Xbox or on a PC with a controller plugged in. The design rule is that **everything you do while flying is on the triggers and bumpers**, so your right thumb stays on the camera stick, which also steers boosts and aims hooks.

## Layout

| Action | Xbox | Keyboard / mouse |
| --- | --- | --- |
| Move | Left stick | WASD |
| Camera / aim | Right stick | Mouse |
| Left hook (hold) | LT | Q |
| Right hook (hold) | RT | E |
| Gas boost (hold) | LB, or A | Space |
| Jump | A | Space |
| Slash | RB, or X | Left click |
| Reload blades | Y | R |
| Rumble on / off | D-pad down | |
| Menu / settings | D-pad up | M |

PlayStation controllers work the same way (L2/R2 hooks, L1 gas, R1 cut, Triangle reload). The on-screen hints show that controller's own button icons.

## Files

| File | Studio location | Type |
| --- | --- | --- |
| `roblox/ReplicatedStorage/AOT_Shared/AOT_InputConfig.lua` | `ReplicatedStorage/AOT_Shared/AOT_InputConfig` | ModuleScript |
| `roblox/ReplicatedStorage/AOT_Shared/AOT_InputMode.lua` | `ReplicatedStorage/AOT_Shared/AOT_InputMode` | ModuleScript |
| `roblox/StarterPlayer/StarterPlayerScripts/AOT_GamepadClient.client.lua` | `StarterPlayer/StarterPlayerScripts/AOT_GamepadClient` | LocalScript |

The ODM, combat and sound clients read their keys from `AOT_InputConfig.Bindings`. To change the layout, edit only that table. Each action lists every key that triggers it, keyboard and gamepad together.

## What it does

**Input mode.** `AOT_InputMode` tracks what the player last touched (keyboard/mouse, gamepad or touch), not which devices are plugged in. A PC player who picks up a controller switches to gamepad aiming straight away, and back to the mouse when they move it. On console it starts in gamepad mode.

**Hook aim (screen centre).** With a controller, hooks fire at the centre of the screen. Before this change, a PC with a mouse attached aimed at the mouse cursor even while you played on the controller. That is now fixed.

**Aim assist.** Hitting a small edge with a stick is hard at 160 studs/s. If the crosshair itself isn't on a valid hook point, the ODM client tries 24 nearby directions in three rings (1.5°, 3° and 4.5° from the centre) and snaps the crosshair onto the first one the server will accept. The crosshair moves to that point so you can see where the hook will land. It is only used with a controller. Turn it off with `AimAssistEnabled = false`, or widen it with `AimAssistRingsDegrees`. The server still checks every hook with its own raycast, so aim assist can't reach anything a mouse player couldn't.

**Rumble.** Short pulses on hook attach, every slash, body/limb/nape hits, nape kills (strongest) and broken blades. A light buzz while boosting, heavy pulsing while grabbed, and a ground tremor that grows as walking titans get closer. D-pad down toggles it for the session. All strengths and durations are in `AOT_InputConfig.Rumble`. Rumble stops when the window loses focus or the player switches back to mouse and keyboard.

**Button hints.** While a controller is in use, a small list at the bottom right shows the controller's own button icons, using `UserInputService:GetImageForKeyCode`, with a text fallback. The hints are built from `Bindings`, so they always match the real layout. Hide them with `ShowControllerHints = false`.

## Install

1. Copy the three files above into the listed locations.
2. Make sure the updated `AOT_ODMClient`, `AOT_CombatClient` and `AOT_SoundClient` are in place, because they now require `AOT_InputConfig`.
3. Or open the rebuilt `build/AOT_Playtest.rbxlx`, which already has everything.

## Testing in Studio

Plug an Xbox controller (USB or Bluetooth) into your PC and press Play. Studio passes controller input straight to the game. See the **Xbox controller** section of [PLAYTEST.md](PLAYTEST.md).

## Known limits

- **Untested on a real console.** Studio with a PC controller is the closest check available until the game is published with console enabled.
- **10-foot UI.** HUD size defaults to 150% on Xbox and can be changed in the menu's settings ([main menu and settings](main-menu-and-settings.md)). Check readability on a TV during the playtest.
- Rumble, aim assist and button hints are saved player settings.
- **Roblox backpack.** The game has no Tools, so the default backpack's bumper bindings shouldn't interfere. If you add Tools later, LB/RB may also switch tools.
