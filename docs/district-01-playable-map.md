# District 01: First Playable Map (v1)

A walled district with a breached outer gate. Titans pour in from the field outside. Players deploy from the inner Wall, resupply, and fight through the streets and over the rooftops.

## Files

| File | Studio location | Type |
| --- | --- | --- |
| `roblox/ServerScriptService/AOT_DistrictBuilder.lua` | `ServerScriptService/AOT_DistrictBuilder` | ModuleScript |
| `roblox/ServerScriptService/AOT_DistrictSetup.server.lua` | `ServerScriptService/AOT_DistrictSetup` | Script |
| `roblox/ReplicatedStorage/AOT_Shared/AOT_SupplyStations.lua` | `ReplicatedStorage/AOT_Shared/AOT_SupplyStations` | ModuleScript |

This step also updated these earlier files. Re-copy them if you installed them before:
- `AOT_ODMConfig`, `AOT_ODMMovementServer`: gas refills fast at supply stations and slowly on the ground.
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
  - **AOT_Atmosphere:** thick blue-grey mist (density 0.45, haze 2.6, a little more glare round the sun). It's skipped if the place has its own Atmosphere.
  - **AOT_Bloom:** a soft glow on bright surfaces.
  - **AOT_SunRays:** light shafts when looking toward the sun (intensity 0.16).
  - **AOT_ColorGrade:** muted, slightly cool colours (saturation −0.2).
  - **AOT_DepthBlur:** a light blur on far-away things.
- **Materials:** Roblox's built-in material set, with no imported textures:
  - Limestone for the Wall
  - Plaster houses, with some Limestone and Brick houses
  - ClayRoofTiles roofs
  - Cobblestone streets
  - LeafyGrass in the field
  - WoodPlanks for the timber
- **Building details:** timber corner posts, windows (up to three rows on the long faces) and doors. Windows and doors are decoration only: no collision, and hooks hit the wall behind them.
- **Set dressing (v1.1):** all of it is decoration only (`Anchored`, `CanCollide`, `CanQuery` and `CanTouch` all false), so players, hooks and titan pathfinding ignore it. It uses its own random stream (`SEED + 101`), so street positions, building footprints and heights, roof shapes, spawns, supply stations and collision are exactly the same as before.
  - **House variety:** about 12% Limestone and 8% Brick houses. About 40% of plaster houses get a different tint (cream, ochre, faded rose, lime white, cool grey). About 30% of roofs get a different tile colour (orange, dark brown, slate grey).
  - **Half-timbering:** about 60% of plaster houses get a timber wall plate under the eaves and four knee braces rising from the timber band.
  - **Roofs:** pitched roofs have eaves that carry the roof slope 2.6 studs past the walls. Chimneys on pitched roofs are carried up above the ridge, and every chimney has a stone cap.
  - **Wall:** stone string courses at 72 and 92 studs on both faces, and a heavier base course on the outer face.
  - **Streets:** 12 lamp posts along the main avenue, 4 lit lamp posts (PointLights, no shadows) at the plaza corners, two market stalls with cloth awnings, and two stacks of crates and barrels in the plaza. All in a new `Dressing` folder.
  - **Forest:** an extra leaf cluster on the tip of every big branch, in three shades of blue-green. The branches stay hookable.
- **Blender kit:** modular house, Wall and giant tree meshes for replacing the blockout are in [District kit v2](district-kit-v2-blender.md).
- **Limits:**
  - Each player's own **Graphics Quality** slider in the Roblox menu decides how much of this they see. Games can't change it.
  - The map has about 11,900 parts: about 9,800 for the layout plus about 2,100 for the set dressing. That's fine on PC and Xbox; on low-end phones, lower graphics quality helps. Set dressing parts don't cast shadows where they're small (braces, eaves, lanterns, leaf clusters).

## Supply stations

Stand within 18 studs of any part or model tagged `AOT_SupplyStation`:
- **Gas** refills at 35 per second while you're not hooked or boosting.
- **Blades** restock after 1.5 s: full durability and all 4 spare sets.

Gas refills slowly on the ground (`GroundGasRegenPerSecond = 5`) and fast at stations, so running low means heading back to a station.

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
   - Roof eaves continue each slope down and outward past the walls, and knee braces lean in from the house corners. You can fly and hook straight through lamp posts, stalls, crates, braces, eaves and leaf clusters.
7. Test → Clients and Servers with 3 players, and check frame rate (Ctrl+F1 / Ctrl+Shift+F5) with all titans active.

## Known limitations (v1)

- **Blockout look:** plain parts with built-in materials, plus decorative set dressing. Replace them with modular meshes, following the [modular wall and building specification](modular-wall-building-asset-specification.md). The [District kit v2](district-kit-v2-blender.md) meshes are a start.
- **Buildings can't be destroyed yet.** The [destruction contract](modular-destruction-and-wall-breach.md) (`Intact`/`Damaged` folders) is ready for when damaged variants exist.
- **No interiors, doors or windows.**
- **Untested:** none of this has been run in Studio yet. Building the district, pathfinding for giant agents in narrow streets, and streaming are the parts to watch in the first playtest.

## Next steps

Next: real art replacing the blockouts.
