# Blade Combat System (v1)

Cut Titans with ODM blades. The nape is the only kill zone, and faster cuts go deeper.

## Files

| File | Studio location | Type |
| --- | --- | --- |
| `roblox/ReplicatedStorage/AOT_Shared/AOT_CombatConfig.lua` | `ReplicatedStorage/AOT_Shared/AOT_CombatConfig` | ModuleScript |
| `roblox/ReplicatedStorage/AOT_Shared/AOT_CombatMath.lua` | `ReplicatedStorage/AOT_Shared/AOT_CombatMath` | ModuleScript |
| `roblox/ServerScriptService/AOT_CombatServer.server.lua` | `ServerScriptService/AOT_CombatServer` | Script |
| `roblox/ServerScriptService/AOT_TrainingDummyService.server.lua` | `ServerScriptService/AOT_TrainingDummyService` | Script |
| `roblox/StarterPlayer/StarterPlayerScripts/AOT_CombatClient.client.lua` | `StarterPlayer/StarterPlayerScripts/AOT_CombatClient` | LocalScript |

The combat server creates the `Combat_Slash`, `Combat_Reload` and `Combat_Feedback` RemoteEvents in `ReplicatedStorage/AOT_Remotes`. It also creates `ServerStorage/AOT_ServerEvents/TitanKilled` (BindableEvent) and a `leaderstats/Kills` counter for each player. It works alongside the [ODM movement system](odm-movement-system.md), which you need for speed.

## Controls

| Action | Keyboard / mouse | Gamepad | Touch |
| --- | --- | --- | --- |
| Slash | Left mouse button | X | "CUT" button |
| Reload blades | R | Y | "RLD" button |

## Rules

- **Nape:** has its own health, 100 by default. A cut deals `30 + speed × 0.55`, where speed is your speed relative to the Titan, capped at 165.
  - A full-speed ODM pass deals about 121, enough to kill in one cut.
  - Standing still, a cut deals 30, so it takes 4.
  - A damaged nape starts regenerating 3 s after the last hit.
- **Limbs:** cuts to legs and feet, or arms and hands, never kill. They set `AOT_CrippledUntil` / `AOT_DisarmedUntil` (server time) on the Titan for 6 s, for the Titan AI to read later.
- **Body:** cuts to any other part only show damage.
- **Blades:** each pair lasts 8 hits; misses don't wear them. Reloading takes 1.1 s and uses one of 4 spare sets. Blades and spares refill on respawn until resupply stations exist.
- **Kills:** add 1 to `leaderstats.Kills` and fire `TitanKilled(killer, titan)`. Training dummy kills count too. Check the Titan's `AOT_TrainingDummy` attribute to tell them apart.

All values are in `AOT_CombatConfig`.

## How it works

- **The client proposes; the server decides.** The client finds Titan parts within `SlashRange` (10 studs) and picks the nearest one. The nape wins if it is within 2 studs of the nearest. The client sends only that part.
- **The server validates everything:**
  - cooldown (0.35 s), blades left, not reloading, and the optional gear requirement
  - the part belongs to a living Titan
  - the part is within reach of the server's view of the player. Reach is 10 studs plus 4, plus 0.12 s of travel at the player's current speed, to cover latency on fast passes.
  
  The server then computes damage from its own view of the player's speed relative to the Titan part, never from a value the client sends.
- **Cut effect:** the server emits red-and-white steam at the cut point, visible to everyone. It uses the default particle texture until a steam texture is imported.

## Titan model convention

This is the contract the future Titan AI and imported Titan models must follow:

- A `Model` tagged **`AOT_Titan`** (CollectionService).
- A `BasePart` named **`Nape`** at the back of the neck. Make it a slightly oversized invisible box welded to the head or upper torso, and keep it reachable from behind.
- Limb parts named after the R15 family (`LeftUpperLeg`, `RightHand`, …), so hits are classed as leg or arm.
- Optional attribute `AOT_NapeMaxHealth` to make some Titans tougher, for example abnormals.
- On death the server sets `AOT_Dead = true` and sets the Titan's Humanoid health to 0 if it has a Humanoid. Titan AI should watch `AOT_Dead` for its death and steam sequence.

## Training dummies

Tag any part with **`AOT_DummySpawn`** in the Tag Editor. A 28-stud wooden training Titan is built on top of it, facing the part's front face, with a red nape plank on the back of its neck. Cutting the nape makes it fall apart, and it rebuilds after 5 s. Dummies can also be hooked with ODM gear.

## Install and test in Studio

1. Install the [ODM movement system](odm-movement-system.md) first.
2. Create the five scripts at the locations in the table above and paste the file contents.
3. Add 3–4 anchored parts as dummy spawns, some near tall buildings so you can swing in. Tag each one `AOT_DummySpawn`.
4. Play (F5) and test:
   - Walk up behind a dummy and click: about 30 damage per cut ("NAPE -30 (70% left)"), and the 4th cut kills it ("NAPE CUT!"). Kills go up by 1 and the dummy falls apart, then rebuilds after 5 s.
   - Cut from in front of the dummy: you hit the head (body hit), not the nape.
   - Swing in fast with ODM gear and cut the nape on the way past: one-shot kill.
   - Cut a leg: "LEG CUT". Check the dummy's attributes for `AOT_CrippledUntil`.
   - Make 8 hits: "BLADES DULL: RELOAD". Further clicks do nothing. Press R: "RELOADING..." then "BLADES READY (3 spare)".
   - Use all 4 spares: "NO SPARE BLADES". Reset your character: blades and spares are full again.
   - Hit a nape twice, wait 3 s: it heals back, so the next popup shows more health left.
   - Click with nothing nearby: nothing happens and no blades are used.
5. Test → Clients and Servers with 2 players: both see the steam, and kills are credited to the right player.
6. Phone emulator: the CUT and RLD buttons work.

## Known limitations (v1)

- No slash animations, blade models in hand, sound or blade trail. These need imported animation, blade, audio and texture assets. Hit popups and steam stand in for now.
- The server checks reach but not the facing direction, so a cheating client could claim a nape cut from beside the neck within reach. Add a direction check when real Titan models with a defined "back" exist.
- Damage uses the server's view of the player's speed, which the player's client controls (normal Roblox character ownership). The ODM speed clamp and server speed warning limit abuse.
- Players can't hurt each other. Titans can't fight back until Titan AI exists.
- None of this has been run in Studio yet. The damage and reach formulas were checked separately, but the full flow needs the playtest above.

## Next steps

Titan AI: wander, detect, chase and grab, reading `AOT_CrippledUntil` / `AOT_DisarmedUntil` and reacting to `AOT_Dead`.
