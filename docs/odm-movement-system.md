# ODM Movement System (v1)

The first playable gameplay system: grapple hooks, reeling, swinging and gas boost.

## Files

| File | Studio location | Type |
| --- | --- | --- |
| `roblox/ReplicatedStorage/AOT_Shared/AOT_ODMConfig.lua` | `ReplicatedStorage/AOT_Shared/AOT_ODMConfig` | ModuleScript |
| `roblox/ReplicatedStorage/AOT_Shared/AOT_ODMPhysics.lua` | `ReplicatedStorage/AOT_Shared/AOT_ODMPhysics` | ModuleScript |
| `roblox/ServerScriptService/AOT_ODMMovementServer.server.lua` | `ServerScriptService/AOT_ODMMovementServer` | Script |
| `roblox/StarterPlayer/StarterPlayerScripts/AOT_ODMClient.client.lua` | `StarterPlayer/StarterPlayerScripts/AOT_ODMClient` | LocalScript |

The server script creates `ReplicatedStorage/AOT_Remotes` and its three RemoteEvents (`ODM_FireHook`, `ODM_ReleaseHook`, `ODM_Boost`) if they don't exist.

## Controls

| Action | Keyboard / mouse | Gamepad | Touch |
| --- | --- | --- | --- |
| Left hook (hold) | Q | LT | "L" button |
| Right hook (hold) | E | RT | "R" button |
| Gas boost (hold, in the air or hooked) | Space | LB or A | "GAS" button |
| Steer while hooked | W up, S down, A / D sideways | Left stick | Thumbstick |
| Gas dash (in the air or hooked; hold S for backward) | Left Shift | B | "DASH" button |
| Reel In launch (while hooked) | F | Left stick click | "REEL" button |

Keys are set in `AOT_InputConfig.Bindings` (see [Xbox controller support](xbox-controller-support.md)).

Hooks aim at the mouse cursor, or at the centre of the screen on touch, gamepad or shift-lock. Holding a hook keeps it attached and reels you in. Letting go detaches it.

- **Tap or hold.** Tapping a hook key sends the hook out and it winds back in on its own. Hold the key to stay attached and reel in.
- **Hook head:** a steel harpoon with a four-blade broadhead (`AOT_HookHeadLayout`, rendered in `assets/odm/review/block_gear_v3_hook_closeup.png`). It flies point-first and sinks its point into whatever it bites.
- **Wire:** a thin steel wire (`CableWidth` 0.12) from the launcher at your hip. It whips while the hook flies, wobbles once when the hook bites, then pulls straight. Letting go winds the hook back into the launcher, and every shot puffs gas from the launcher.
- **Smooth on every screen:** each client draws every player's hooks itself (`AOT_HookVisualsClient`), so hooks move at full frame rate. Your own hook leaves the moment you press the key; the server's answer follows.
- **Hooks always fly out.** You see the hook and cable shoot from your hip. It catches the first thing on the line from your hips toward the crosshair, up to 220 studs. If nothing is in range, it flies to full range and winds back in.
- **Crosshair:** white when a hook would catch something, red when it would miss.
- **Nape assist:** aim within 5° of a titan's nape that's in range, and the hook goes for the nape (`NapeAssistEnabled`, `NapeAssistDegrees`).
- **Aim assist (gamepad):** snaps to a nearby hookable point.

### Steering, dash and Reel In

These three moves were added after studying other Roblox ODM games (see Round 4 in [reference research](reference-research.md)).

- **Steering while hooked:** with a hook attached and your feet off the ground, the move keys push you across the rope rather than along it. The rope turns that push into an arc around the anchor:
  - W (stick forward) swings you up;
  - S swings you down;
  - A and D circle left and right.

  With no key held, the rope reels you straight in as before. While steering, the straight-in pull drops to 30% (`ReelPullWhileSteering`), so the swing wins. Steering costs nothing beyond the hook's normal gas. It's tuned by `SteerAcceleration` (75).
- **Gas dash:** Left Shift (B on a controller) gives an instant burst of `DashSpeed` (70) toward where the camera looks. Hold S for a backward dash.
  - It works in the air or while hooked, not when standing.
  - It costs `DashGasCost` (8 gas) and has a `DashCooldown` of 0.9 s.
  - The total speed is still capped at `MaxSpeed`, so a dash at top speed changes your direction.
  - The client moves itself and tells the server, which charges the gas and enforces the cooldown.
  - Left Shift is taken by the dash, so shift lock (if a player turns it on) works on Right Shift.
- **Reel In launch:** F (left stick click) while hooked snaps you toward your hooks for free: no gas, and a `ReelInCooldown` of 2 s.
  - It adds `ReelInSpeed` (60).
  - If you were moving away from the anchor, it also cancels that speed and adds 60% of it on top (`ReelInAwayBonus`). Firing it at the bottom of a swing, as you start to fly away, gives the strongest launch.
  - While hooked, the gas label shows `REEL IN READY` or the time left.

## Gear

The gear and harness on every character are built by `AOT_CharacterService`; see [Character look, ODM gear and customization](character-and-customization.md). The cables shoot from `AOT_LeftCableOrigin` and `AOT_RightCableOrigin` on LowerTorso, at the hip launchers. Without that script, cables fall back to the hands.

## How it works

- **Client (feel):** every frame, the LocalScript reads the active anchors and calls `AOT_ODMPhysics.Step`, then writes the result to `HumanoidRootPart.AssemblyLinearVelocity`. The player's client already owns its character's physics in Roblox, so movement responds with no network delay.
- **Rope model:** a rope never lengthens. While it is taut, any velocity away from the anchor is removed, which turns falling into a swing. With gas, the rope shortens at `ReelSpeed` and pulls you toward the anchor. Without gas, hooks still hold, so you can swing but not reel.
- **Server (authority):** the server re-checks every hook request. It checks side name, number validity, cooldown, gas, alive state, optional gear requirement and range, then casts its *own* ray from the character toward the aim point. The hook catches whatever that ray hits first, never the client's point. The server times the hook's flight and publishes what it's doing on the character (`ODM_HookShot_<side>`, `ODM_HookPhase_<side>`: "out", "hooked", "back" or none, and `ODM_HookTarget_<side>`). `AOT_HookVisualsClient` on every client draws the harpoon and wire from that. In Studio, the Output window says why a hook was refused (`DebugHookRejections`). Anchors are Attachments parented to the hit part, so hooks follow moving targets such as Titans. If that part is destroyed, the hook releases.
- **Gas:** owned by the server and stored in the character attribute `ODM_Gas`. It drains per attached hook and while boosting, and refills slowly on the ground (`GroundGasRegenPerSecond = 5`, so you never get stuck) and fast at SUPPLY wagons.
- **Anti-exploit:** the server logs a warning when a player stays faster than `MaxSpeed × ServerSpeedWarnMultiplier` for too long. It only warns and never kicks; tune the numbers before acting on these warnings.

## Tuning

All numbers are in `AOT_ODMConfig`. A Python model of the same math (Roblox gravity 196.2) gave these results with the defaults:

- Reeling from the ground to a ledge 117 studs away: arrives in about 1.7 s at top speed (165 studs/s).
- Reeling to a point 210 studs away: about 4 s.
- Swinging with no gas: the rope keeps a constant length (pendulum), with no drift.

To make it faster, raise `ReelSpeed`, `ReelPullAcceleration` and `MaxSpeed` together. To make swings tighter, raise `RopeTensionStiffness`. Very high values can jitter.

## Install and test in Studio

1. Create the four scripts at the locations in the table above and paste the file contents. The `.server` and `.client` suffixes are not part of the Studio names.
2. Make sure Game Settings → Avatar uses **R15**.
3. Build a test area: a baseplate plus some tall anchored parts (buildings) spread 40–150 studs apart.
4. Play (F5) and test:
   - Aim at a building and hold Q: a cable appears and you're pulled in. Let go: the cable disappears.
   - Hook a high point, then let your character swing. Use both hooks one after the other to travel between buildings.
   - Hold Space in the air: you boost along the camera direction and the gas bar drains. Stand on the ground: gas refills.
   - Aim at something more than 220 studs away: the crosshair turns red, and the hook flies out to full range and winds back.
   - Aim near a titan's nape: the hook catches the nape area.
   - Add the tag `ODM_NoHook` (Tag Editor) to a part: it can no longer be hooked.
   - Delete a hooked part while attached: the hook releases cleanly.
   - Die or reset while hooked: no cables or anchors are left behind (check Explorer for leftover `ODM_Anchor_*`).
5. Test → Clients and Servers with 2 players: each player sees the other's cables, and neither can hook the other player.
6. Test on a phone emulator (Device toggle): the L, R and GAS touch buttons appear and work.

## Known limitations (v1)

- No animations yet. The character uses the default fall pose while flying. Hook-throw and spin animations need animation assets.
- No sound or gas-puff particle effects yet.
- Holding Space while jumping also boosts, which spends a little gas.
- `RequireEquippedGear` is off until the ODM Accessory templates are imported. Turn it on to require the `ODM_Belt` accessory from `AOT_ODMEquipmentService`.
- The server checks hooks and gas, but movement itself is client-authoritative. This is normal for Roblox characters; the speed warning is the only movement check so far.
- None of this has been run in Studio yet. The physics math was checked in a Python model, but input handling, Humanoid state changes and replication still need the playtest above.

## Next steps

[Blade combat](blade-combat-system.md) is done. Next: Titan AI, then a first playable district map.
