# District kit v2 (Blender)

A small modular kit for District 01, built from a script so it can be regenerated and tweaked: three medieval houses, a Wall segment and a giant tree. It is the first step from the Part blockout toward real meshes.

![Review render](../assets/maps/review/district_kit_v2.png)

## Pieces

| Object / FBX | Size in studs (X × Y × Z, Blender) | Triangles | What it is |
| --- | --- | --- | --- |
| `AOT_House_A_TwoStorey` | 31 × 27 × 39 | ~2,300 | Stone ground floor with quoins, stone window surrounds and a door; half-timbered plaster upper floor; red clay roof |
| `AOT_House_B_Jettied` | 29 × 29 × 50 | ~3,800 | Three plaster storeys, upper floors jut out over the street on joists; fully half-timbered; brown clay roof |
| `AOT_House_C_GableFront` | 25 × 31 × 52 | ~3,300 | Narrow and tall, steep roof, gable end and door facing the street |
| `AOT_Wall_Segment` | 40 × 37 × 108 | ~2,200 | 40-stud run of the 100-stud Wall, 24 thick: ashlar courses, battered base, string courses at 72 and 92, wall-walk cap, parapet with merlons, corbels, a stepped buttress on the outer face |
| `AOT_GiantTree` | 177 × 159 × 245 | ~6,700 | Twisted, ribbed trunk with root flare, 7 arching roots, 6 big branches with side branches, billowy leaf clusters |

Each piece is a single mesh, well under the 10,000-triangle budget, with its origin at the centre of its footprint on the ground (Z = 0). House fronts face −Y. The Wall's outer (field) face is −Y.

Every house has: dark timber framing (sill and head rails, posts, corner braces), windows with frames, mullions, transoms and sills, a door with a frame and lintel, a stone plinth, a clay-tile pitched roof that overhangs the walls (2.2 studs at the eaves, 1.6 at the gables) with rows of tiles, barge boards and a ridge cap, a timbered gable with an attic window, and a brick chimney with a stone cap.

Material slots are named after the Roblox material they should map to, for example `Plaster | cream`, `WoodPlanks | dark timber`, `ClayRoofTiles | red clay`, `Limestone | Wall`, `Wood | giant bark`, `LeafyGrass | canopy`. The FBX keeps the flat base colour of each slot. The noise, cobblestones, foliage bump and mist in the render are Blender-only.

## Run it

From the repository root, with Blender's Python module or Blender itself:

```bash
python blender/maps/district_kit_v2.py        # bpy as a Python module
blender -b -P blender/maps/district_kit_v2.py # or Blender in background mode
```

Set `KIT_SAMPLES=16` for a quick preview render. Add `--no-render` to skip the render and only export and save. The script stops with an error if any piece goes over 10,000 triangles.

It writes:
- `assets/maps/review/district_kit_v2.png`: the review render. Houses line a cobbled street that ends at a Wall section, with giant trees inside and beyond the Wall, in blue-grey mist with a low sun behind.
- `assets/maps/export/<piece>.fbx`: one FBX per piece. Y up, −Z forward, 1 unit = 1 stud, transforms applied, no animation.
- `assets/maps/source/district_kit_v2.blend`: the kit pieces (hidden, at the origin, in `District_Kit_v2`) and the review scene (`Review_Scene`).

To change a piece, edit the call to `house(...)`, `wall_segment(...)` or `giant_tree(...)` in `main()`. Width, depth, number of storeys, storey height, roof pitch, jetty, stone ground floor, chimney position, colours and seed are all arguments.

## Import into Roblox Studio

1. **File → Import 3D** (the 3D Importer; also on the Home tab), and pick one FBX from `assets/maps/export/`.
2. In the importer:
   - Check the size in the preview against the table above. A house should be about 30 studs wide and the Wall segment 108 tall. If it comes in 100× too small or too big, change the importer's scale or file-units setting until it matches, then use the same setting for every piece.
   - Leave **Anchored** on. Import as a Model.
3. The importer creates a Model containing a MeshPart, with one SurfaceAppearance or colour per material slot where supported. Set each MeshPart's **Material** to the material in its slot name (Plaster, WoodPlanks, ClayRoofTiles, Limestone, Wood, LeafyGrass) and keep the imported colour.
4. Collision:
   - **Houses and the Wall:** set `CollisionFidelity` to **Box** for the houses (the game's hook raycasts and titan pathing work best on simple boxes) and **Hull** or **Default** for the Wall segment. Or keep the Part blockout as invisible collision and use the mesh as a visual (`CanCollide`, `CanQuery`, `CanTouch` = false) on top.
   - **Giant tree:** use **PreciseConvexDecomposition** so the trunk and branches are hookable, and make the leaves a separate visual-only mesh if needed. In Blender, select the leaf faces by material and press P → Selection before export.
5. Rename the Model to match the FBX name (for example `AOT_House_A_TwoStorey`) so code can find it.

## How the game could use them (not implemented)

The district is built in code by `roblox/ServerScriptService/AOT_DistrictBuilder.lua`. A later step could swap in the meshes without touching the layout:

1. Put the imported Models in `ServerStorage/AOT_ServerAssets/District/`: `AOT_House_A_TwoStorey`, `AOT_House_B_Jettied`, `AOT_House_C_GableFront`, `AOT_Wall_Segment`, `AOT_GiantTree`.
2. In `buildHouse`, after the footprint and height are chosen, look for that folder. If it exists:
   - pick a house variant that fits the footprint, using the separate `deco` random stream so the layout doesn't change
   - clone it, scale it to the footprint and height (`Model:ScaleTo`, or scale each axis of the MeshPart), and pivot it to the footprint centre facing the nearest street
   - keep the existing `Body` part as invisible collision (`Transparency = 1`), so hook raycasts, landing spots and titan pathfinding stay exactly as they are now
   
   If the folder doesn't exist, fall back to today's Part blockout.
3. In `buildWall`, tile `AOT_Wall_Segment` clones every 40 studs along each run, turned so −Y faces outward, and keep the current Wall parts as collision.
4. In `buildTree`, clone `AOT_GiantTree` with a random yaw and a scale of 0.8–1.1. Keep the current trunk and branch cylinders (made invisible) as the hook targets, or rely on the mesh's precise collision.
5. Budget: about 430 houses × ~3,000 triangles is about 1.3 M triangles. That's fine on PC, but heavy for phones. Make a lower-detail version of each house (no tile rows or window frames, ~600 triangles) and use `Model.LevelOfDetail` / StreamingEnabled so far districts stream out.

## Notes

- **Units:** Blender metres = studs. The FBX is written with `apply_scale_options = FBX_SCALE_NONE` and scene unit scale 1. Roblox's importer may read that as centimetres or metres depending on version, which is why step 2 says to check the size.
- **No textures:** everything is flat colour per material, to sit next to Roblox's built-in materials. Baking the noise into textures is possible later, but adds texture memory per house.
- **Previous scripts:** `walled_district_blockout.py` and `walled_district_architecture_detail_pass.py` are earlier guide passes. This kit doesn't depend on them.
