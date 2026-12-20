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

Keys are set in `AOT_InputConfig.Bindings` (see [Xbox controller support](xbox-controller-support.md)).

Hooks aim at the mouse cursor, or at the centre of the screen on touch, gamepad or shift-lock. On a gamepad, aim assist snaps the crosshair to a nearby valid hook point. Holding a hook keeps it attached and reels you in. Letting go detaches it. The crosshair is white when the target is in range and the server would accept it, and red otherwise.

## Gear (placeholder)

Until the real ODM model is made in Blender, `ServerScriptService/AOT_ODMGear` (a Script) welds blockout gear to every R15 character:
- belt, back motor unit and two gas tanks
- a hook launcher on each hip; the cables shoot from `AOT_LeftCableOrigin` and `AOT_RightCableOrigin` on LowerTorso
- a blade box by each thigh
- a grip and blade in each hand; the blades hide while dull or reloading

The parts are massless, don't collide, and hooks and slashes ignore them. When imported gear exists (`ServerStorage/AOT_ServerAssets/ODM`), the placeholder parts are skipped, but the cable origins stay. Without the gear script, cables fall back to the hands.

## How it works

- **Client (feel):** every frame, the LocalScript reads the active anchors and calls `AOT_ODMPhysics.Step`, then writes the result to `HumanoidRootPart.AssemblyLinearVelocity`. The player's client already owns its character's physics in Roblox, so movement responds with no network delay.
- **Rope model:** a rope never lengthens. While it is taut, any velocity away from the anchor is removed, which turns falling into a swing. With gas, the rope shortens at `ReelSpeed` and pulls you toward the anchor. Without gas, hooks still hold, so you can swing but not reel.
- **Server (authority):** the server re-checks every hook request. It checks side name, number validity, cooldown, gas, alive state, optional gear requirement, range, and its *own* raycast from the character. It places the anchor at the server's hit point, not the client's. Anchors are Attachments parented to the hit part, so hooks follow moving targets such as Titans. If that part is destroyed, the hook releases. The server also draws the cables (Beams), so every player sees them.
- **Gas:** owned by the server and stored in the character attribute `ODM_Gas`. It drains per attached hook and while boosting, and regenerates on the ground (`GroundGasRegenPerSecond`; set it to 0 once resupply stations exist).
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
   - Aim at something more than 220 studs away: the crosshair turns red and nothing fires.
   - Add the tag `ODM_NoHook` (Tag Editor) to a part: it can no longer be hooked.
   - Delete a hooked part while attached: the hook releases cleanly.
   - Die or reset while hooked: no cables or anchors are left behind (check Explorer for leftover `ODM_Anchor_*`).
5. Test → Clients and Servers with 2 players: each player sees the other's cables, and neither can hook the other player.
6. Test on a phone emulator (Device toggle): the L, R and GAS touch buttons appear and work.

## Known limitations (v1)

- No animations yet. The character uses the default fall pose while flying. Hook-throw and spin animations need animation assets.
- Hooks attach after a short flight delay (`HookTravelSpeed`), but no flying-hook projectile is drawn yet.
- No sound or gas-puff particle effects yet.
- Holding Space while jumping also boosts, which spends a little gas.
- `RequireEquippedGear` is off until the ODM Accessory templates are imported. Turn it on to require the `ODM_Belt` accessory from `AOT_ODMEquipmentService`.
- The server checks hooks and gas, but movement itself is client-authoritative. This is normal for Roblox characters; the speed warning is the only movement check so far.
- None of this has been run in Studio yet. The physics math was checked in a Python model, but input handling, Humanoid state changes and replication still need the playtest above.

## Next steps

[Blade combat](blade-combat-system.md) is done. Next: Titan AI, then a first playable district map.
