# Missions and Rounds (v1)

The game loop: prepare on the Wall, deploy on a mission, win or lose as a squad, repeat.

## Files

| File | Studio location | Type |
| --- | --- | --- |
| `roblox/ReplicatedStorage/AOT_Shared/AOT_MissionConfig.lua` | `ReplicatedStorage/AOT_Shared/AOT_MissionConfig` | ModuleScript |
| `roblox/ServerScriptService/AOT_Missions.lua` | `ServerScriptService/AOT_Missions` | ModuleScript |
| `roblox/ServerScriptService/AOT_MissionService.server.lua` | `ServerScriptService/AOT_MissionService` | Script |
| `roblox/StarterPlayer/StarterPlayerScripts/AOT_MissionClient.client.lua` | `StarterPlayer/StarterPlayerScripts/AOT_MissionClient` | LocalScript |

This step also updated these earlier files. Re-copy them if you installed them before:
- `AOT_TitanConfig` and `AOT_TitanService`: spawning can now be paused and scaled by missions. Spawns keep topping up to their count instead of only replacing deaths.
- `AOT_DistrictBuilder`: adds the `Mission_Breach` marker. If you baked the district into your place, run `.Clear()` then `.Build()` again.

The mission service creates `ReplicatedStorage/AOT_MissionState`, a folder whose attributes hold the live mission state, and reports mission results to the [progression system](progression-system.md), which owns `leaderstats`.

## Round flow

1. **Intermission** (25 s; 15 s for the first round). No titans; any left over steam away. Players can resupply, explore and use the training yard. The HUD shows the next mission and its briefing. If fewer than `MinPlayers` are in the server, it waits.
2. **Mission:**
   - Everyone respawns on the Wall with full gas and blades.
   - Titans switch on, with the mission's count multiplier: for example ×1.5 means a spawn with `MaxAlive = 2` keeps 3 alive.
   - The squad shares a pool of **lives**: 3, plus 1 per extra player. Each death costs one, including being eaten.
   - **Win:** complete the objective. **Lose:** the timer runs out, or lives reach 0.
3. **Result** (8 s): "MISSION COMPLETE" or "MISSION FAILED" with the reason. Titans stop. Everyone in the server gets mission XP, and on a win +1 `Missions` (see [progression](progression-system.md)).

The next mission is chosen at random and never repeats the last one. Set `Rotation = "InOrder"` to cycle through them instead.

## Missions

| Mission | Objective | Time | Titans | Scaling |
| --- | --- | --- | --- | --- |
| **Titan Extermination** | Kill a number of titans (training dummies don't count) | 6:00 | ×1.5 | 5 kills, +2 per extra player |
| **Seal the Breach** | Guard the engineers at the north breach until repairs reach 100% | 5:00 | ×1.3 | repairs go 25% faster per extra defender |
| **Rooftop Rescue** | Reach the stranded soldiers on rooftops | 5:00 | ×1.2 | 3 soldiers, +1 per 2 extra players (max 6) |

**Seal the Breach:**
- A glowing disc 60 studs across marks the repair zone just inside the breach.
- Repairs progress at 0.8% per second while at least one player is in the zone (in the air counts) and no titan is within 45 studs.
- The disc is blue while repairs progress, red when titans are blocking, and grey when nobody is guarding.
- At 100% the gap is filled with stone and titans outside can no longer get in. The breach reopens at the next intermission.

**Rooftop Rescue:**
- Soldiers stand on random flat roofs at least 200 studs from the Wall spawns.
- Each has a green signal-flare smoke column and a "HELP!" marker visible through buildings.
- Come within 10 studs of a soldier to rescue them.

All numbers are in `AOT_MissionConfig`.

## HUD

- **Top panel:**
  - mission title and timer (red under 30 s)
  - objective count (or percentage) and squad lives (red at 1)
  - a progress bar and a status line, for example "Titans at the breach! Repairs stopped" or "2 soldiers still stranded"
- **Banners:** a large banner with the briefing at mission start, and "MISSION COMPLETE" or "MISSION FAILED" at the end.

## Adding a mission

1. Add an entry to `Config.Missions` in `AOT_MissionConfig`, with at least `Title`, `Briefing`, `ObjectiveLabel`, `TimeLimit` and `TitanMultiplier`.
2. Add a table with the same key in `AOT_Missions` with these functions:
   - `Start(ctx)` returns the goal number, or `nil` if the mission can't run on this map. The service then tries the next mission.
   - `Update(ctx, dt)` advances `ctx.progress` and can return a status line.
   - `OnTitanKilled(ctx, killer, titan)` is optional.
   - `Cleanup(ctx)` removes anything the mission created.

   Put anything you need to keep between calls in `ctx.data`.
3. The service picks it up automatically.

## Install and test in Studio

1. Have all earlier systems installed (ODM, combat, titans, District 01), including the updated files listed above.
2. Add the four mission files.
3. To test quickly, lower `FirstIntermissionSeconds` and each mission's `TimeLimit` in `AOT_MissionConfig`.
4. Play (F5) and check:
   - The panel shows "Next: <mission>" with a countdown. No titans are in the district.
   - At zero you respawn on the Wall, a banner shows the mission, and titans start appearing.
   - **Extermination:** nape kills count up; dummy kills don't. Reaching the goal shows "MISSION COMPLETE" and Missions +1.
   - **Seal the Breach:** stand in the disc and it turns blue and repairs climb. When a titan comes near it turns red and repairs stop. At 100% stone fills the gap.
   - **Rooftop Rescue:** green smoke columns mark the soldiers. Reach one and the count goes up.
   - Die (reset): squad lives drop by 1. At 0 lives: "MISSION FAILED: The squad was wiped out."
   - Let the timer run out: "MISSION FAILED: Time ran out."
   - In the next intermission, titans steam away and the breach seal and rescue soldiers are removed.
5. Test → Clients and Servers with 3 players: goals scale with the player count, and the HUD matches on every client.

## Known limitations (v1)

- **Saving:** stats, XP and ranks are covered by the [progression system](progression-system.md).
- **No mid-round joining limits:** players who join mid-mission just play, and the goals don't rescale.
- **No spectating:** dead players simply respawn on the Wall while lives remain.
- **No mission audio or music.**
- **Untested:** none of this has been run in Studio yet.

## Next steps

Progression (saved stats, ranks, unlocks), then sound and effects, then real art replacing the blockouts.
