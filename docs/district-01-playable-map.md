# District 01: First Playable Map (v1)

A walled district with a breached outer gate. Titans pour in from the field outside. Players deploy from the inner Wall, resupply, and fight through the streets and over the rooftops.

## Files

| File | Studio location | Type |
| --- | --- | --- |
| `roblox/ServerScriptService/AOT_DistrictBuilder.lua` | `ServerScriptService/AOT_DistrictBuilder` | ModuleScript |
| `roblox/ServerScriptService/AOT_DistrictSetup.server.lua` | `ServerScriptService/AOT_DistrictSetup` | Script |
| `roblox/ReplicatedStorage/AOT_Shared/AOT_SupplyStations.lua` | `ReplicatedStorage/AOT_Shared/AOT_SupplyStations` | ModuleScript |

This step also updated these earlier files. Re-copy them if you installed them before:
- `AOT_ODMConfig`, `AOT_ODMMovementServer`: gas refills at supply stations, and no longer refills on the ground.
- `AOT_CombatConfig`, `AOT_CombatServer`, `AOT_CombatClient`: blades restock at supply stations.
- `AOT_TitanConfig`, `AOT_TitanController`: titans use pathfinding through the streets.

## Layout

North is −Z, the direction the player spawns face.

```text
                  OUTER FIELD (titan spawns: 2 Pure W, 2 Pure E, 1 Abnormal N)
   ┌───────────────────────────┤ BREACH ├───────────────────────────┐  ← Wall, 100 studs high
   │ ring road                                                       │
   │   [blocks]  │  [blocks]  ║  [blocks]  │  [blocks]   ← titan inside the breach
   │ ────────────┼────────────╫────────────┼──────────── side street │
   │   [blocks]  │  [blocks]  ║  [blocks]  │  [blocks]   titan on the east ring
   │ ════════════╪═════════ PLAZA ═════════╪════════════ cross street│
   │   [blocks]  │  [blocks]  ║  [blocks]  │  [blocks]   (supply in the plaza)
   │ ────────────┼────────────╫────────────┼────────────             │
   │ TRAINING    │  [blocks]  ║  [blocks]  │  [blocks]               │
   │ YARD        │            ║ supply     │                         │
   └───────────────────────── inner gate ───────────────────────────┘
                 player spawns + supply on top of the south Wall
```

- **District:** 640 × 640 studs inside the Wall. Walls are 100 studs high and 24 thick, with a wall-walk, parapet and corner towers.
- **North gate (breached):** a 48-stud-wide, 64-stud-high gap with rubble to the sides. Titans path through it.
- **Outer field:** 320 studs deep, with invisible boundaries. Hooks pass through the boundaries.
- **Streets:**
  - a 48-stud main avenue (north–south) and a 40-stud cross street (east–west)
  - 28-stud side streets
  - a 24-stud ring road inside the Wall
  - a 120 × 120 central plaza
  
  All are wide enough for titans. The 8-stud alleys between buildings are for players only.
- **Buildings:** about 120 blockout houses, 24–56 studs tall, around titan nape height on purpose. About 60% have pitched roofs and 40% flat roofs, which make good landing spots. The layout uses a fixed seed, so it's the same every build.
- **Player spawns:** three spawns on top of the south Wall, facing the district.
- **Supply stations** (wagon, crates and gas canisters with a "SUPPLY" sign): on the south Wall top, on the south avenue, and in the plaza.
- **Training yard:** in the south-west block, with 4 dummies and two 50-stud climbing posts for hook-and-cut practice.
- **Titan spawns:**

  | Spawn | Type | Alive at once |
  | --- | --- | --- |
  | Field west | Pure | 2 |
  | Field east | Pure | 2 |
  | Field north | Abnormal | 1 |
  | Just inside the breach | Pure | 1 |
  | East ring road | Random | 1 |

  The spawn markers are tagged parts with attributes, so you can change any of them in Studio.
- **Lighting:** a hazy mid-afternoon with warm Atmosphere.

## Supply stations

Stand within 18 studs of any part or model tagged `AOT_SupplyStation`:
- **Gas** refills at 35 per second while you're not hooked or boosting.
- **Blades** restock after 1.5 s: full durability and all 4 spare sets.

Gas no longer refills on the ground (`GroundGasRegenPerSecond = 0`), so running dry means heading back to a station. For quick tests in a place without stations, set it back to 6.

## Titan pathfinding

Titans path along the streets with PathfindingService. The agent radius is 0.2 × height: 6 studs for a Pure, 7.2 for an Abnormal. Paths are recomputed every 1.5 s, or sooner if the target moves 20 studs. Within 35 studs a titan walks straight at its target. If there's no route, for example when the target is on a rooftop, it walks straight and the stuck behaviour takes over, so titans crowd around the building you're on.

## Install and test in Studio

1. Install the [ODM](odm-movement-system.md), [combat](blade-combat-system.md) and [titan AI](titan-ai-system.md) systems, including the updated files listed above.
2. Add the three files above.
3. In Workspace, **delete the default `Baseplate` and `SpawnLocation`**. The district has its own ground and spawns.
4. Recommended: set Workspace → `StreamingEnabled` on and test as described below.
5. Optional, to see and edit the map without pressing Play: in the Command Bar run
   `require(game.ServerScriptService.AOT_DistrictBuilder).Build()`, then save the place. `AOT_DistrictSetup` skips building when the district already exists. To rebuild after changing the builder, run `.Clear()` then `.Build()`.
6. Play (F5) and check:
   - You spawn on the south Wall top. The district, the breach and the field are visible through the haze.
   - Hook down into the streets and swing between rooftops. Buildings are close to nape height.
   - Use gas, then stand at a supply station: the gas bar refills. Use blades, then wait 1.5 s at a station: "RESUPPLIED".
   - Titans near the breach and the east ring hunt you along the streets. Make sure they turn corners rather than walking into walls.
   - Go out through the breach: the field titans notice you and follow you back in through the gap.
   - Stand on a roof: titans gather below without freezing.
   - Training yard: the dummies rebuild after nape cuts, and the posts can be hooked.
   - Pitched roofs peak in the middle. If any look V-shaped, the wedge direction needs flipping in `buildHouse`.
7. Test → Clients and Servers with 3 players, and check frame rate (Ctrl+F1 / Ctrl+Shift+F5) with all titans active.

## Known limitations (v1)

- **Blockout look:** plain parts with built-in materials. Replace them with modular meshes, following the [modular wall and building specification](modular-wall-building-asset-specification.md).
- **Buildings can't be destroyed yet.** The [destruction contract](modular-destruction-and-wall-breach.md) (`Intact`/`Damaged` folders) is ready for when damaged variants exist.
- **No interiors, doors or windows.**
- **No objective or round flow yet:** titans just keep respawning. Missions (for example "plug the breach" or "evacuate the district") come next.
- **Untested:** none of this has been run in Studio yet. Building the district, pathfinding for giant agents in narrow streets, and streaming are the parts to watch in the first playtest.

## Next steps

Mission and round flow, progression (ranks, saved stats), sound and effects, and real art replacing the blockouts.
