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
   ┌──────────────────────────────┤ BREACH ├──────────────────────────────┐  ← Wall, 100 studs high
   │ ring road                                                             │
   │ [blocks] │ [blocks] │ [blocks] ║ [blocks] │ [blocks] │ [blocks]        │
   │ ─────────┼──────────┼──────────╫──────────┼──────────┼─ side street   │
   │ [blocks] │ [blocks] │ [blocks] ║ [blocks] │ [blocks] │ [blocks]        │
   │ ─────────┼──────────┼──────────╫──────────┼──────────┼─ side street   │
   │ [blocks] │ [blocks] │ [blocks] ║ [blocks] │ [blocks] │ [blocks]        │
   │ supply ══╪══════════╪═════ PLAZA (supply) ═╪══════════╪══ supply       │  cross street
   │ [blocks] │ [blocks] │ [blocks] ║ [blocks] │ [blocks] │ [blocks]        │
   │ ─────────┼──────────┼──────────╫──────────┼──────────┼─                │
   │ [blocks] │ [blocks] │ [blocks] ║ [blocks] │ [blocks] │ [blocks]        │
   │ ─────────┼──────────┼──────────╫──────────┼──────────┼─                │
   │ [blocks] │ YARD     │ [blocks] ║ supply   │ [blocks] │ [blocks]        │
   └────────────────────────── inner gate ────────────────────────────────┘
                 player spawns + supply on top of the south Wall
```

- **District:** 1120 × 1120 studs inside the Wall, about three times the area of the first version. Walls are 100 studs high and 24 thick, with a wall-walk, parapet, corner towers and buttress towers along each side.
- **North gate (breached):** a 48-stud-wide, 64-stud-high gap with rubble to the sides. Titans path through it.
- **Outer field:** 480 studs deep, with invisible boundaries. Hooks pass through the boundaries.
- **Streets:**
  - a 48-stud main avenue (north–south) and a 40-stud cross street (east–west)
  - two rings of 28-stud side streets, at ±180 and ±360
  - a 24-stud ring road inside the Wall
  - a 120 × 120 central plaza

  All are wide enough for titans. The 8-stud alleys between buildings are for players only.
- **Buildings:** about 430 blockout houses, 24–56 studs tall, around titan nape height on purpose, plus a few 84-stud towers. About 60% have pitched roofs and 40% flat roofs, which make good landing spots. The layout uses a fixed seed, so it's the same every build.
- **Player spawns:** three spawns on top of the south Wall, facing the district.
- **Supply stations** (wagon, crates and gas canisters with a "SUPPLY" sign): on the south Wall top, on the south avenue, in the plaza, and at the east and west ends of the cross street.
- **Giant forest:** trees 160–230 studs tall fill the outer field, with roots, branches and leaf canopies. They are hookable. Clearings are left round the titan spawns and along the road to the gate. Leaves don't collide.
- **Training yard:** the block south-west of the centre, with 4 dummies and two 50-stud climbing posts for hook-and-cut practice.
- **Titan spawns:**

  | Spawn | Type | Alive at once |
  | --- | --- | --- |
  | Field west | Pure | 2 |
  | Field east | Pure | 2 |
  | Field north | Abnormal | 1 |
  | Just inside the breach | Pure | 1 |
  | East ring road | Random | 1 |
  | West ring road | Random | 1 |
  | North-east crossing | Pure | 1 |

  The spawn markers are tagged parts with attributes, so you can change any of them in Studio.

## Graphics

- **Lighting technology: Future.** This gives real-time shadows from the sun and every light. Scripts can't set it, so it's saved in the playtest place file. If you insert the scripts into your own place, set **Lighting → Technology → Future** yourself.
- **Time of day:** a cool, misty morning (9:12), with blue-grey fog that hides the far side of the map and light shafts through the trees.
- **Effects** (created by the district builder in Lighting):
  - **AOT_Atmosphere:** thick blue-grey mist (density 0.42, haze 2.4). It's skipped if the place has its own Atmosphere.
  - **AOT_Bloom:** a soft glow on bright surfaces.
  - **AOT_SunRays:** light shafts when looking toward the sun.
  - **AOT_ColorGrade:** muted, slightly cool colours.
  - **AOT_DepthBlur:** a light blur on far-away things.
- **Materials:** Roblox's built-in material set, with no imported textures:
  - Limestone for the Wall
  - Plaster houses
  - ClayRoofTiles roofs
  - Cobblestone streets
  - LeafyGrass in the field
  - WoodPlanks for the timber
- **Building details:** timber corner posts, windows (up to three rows on the long faces) and doors. Windows and doors are decoration only: no collision, and hooks hit the wall behind them.
- **Limits:**
  - Each player's own **Graphics Quality** slider in the Roblox menu decides how much of this they see. Games can't change it.
  - The map has about 9,800 parts. That's fine on PC and Xbox; on low-end phones, lower graphics quality helps.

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
- **Untested:** none of this has been run in Studio yet. Building the district, pathfinding for giant agents in narrow streets, and streaming are the parts to watch in the first playtest.

## Next steps

Next: real art replacing the blockouts.
