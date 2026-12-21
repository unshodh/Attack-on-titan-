# ODM Gear v4 (smooth mesh gear)

## Why
Plain Roblox Parts are always boxy, so the block gear can't look like the gear in AoT games such as AOT Venture, which use real 3D models. v4 is a smooth, detailed gear model made in Blender. You import it into Studio once, and from then on every character spawns with it.

![Back three-quarter](../assets/odm/review/odm_gear_v4_three_quarter_back.png)
![Back unit close-up](../assets/odm/review/odm_gear_v4_closeup_back.png)

## What it has
- **Central unit** on the lower back:
  - a round silver drum lying across the belt, with bands round it and a centre plate (as in Venture gameplay) (this is how it looks in actual gameplay of other Roblox AoT games, not on their covers);
  - a **wire reel capped at each end**, with the wound wire showing and a bolted axle cap;
  - **two exhausts** underneath, pointing back and down. The gas comes out of these.
- **Anchor launchers** at the front of each hip: a barrel with bands, a flared muzzle and the point of the loaded anchor showing. The cables leave from the muzzles.
- **Blade boxes** standing upright down the outside of each thigh, from the belt to about the knee, matched to AOT Venture gameplay:
  - a tall, chunky gunmetal box with near-black frames at the top, bottom and two bands, black rails down the outer corners and a dark panel on the outer face;
  - four blade grips sticking up out of the top, and the stored blades' tips at the bottom;
  - a clip on the belt.
- **Gas tanks** down the back edge of each box, inside the same frame bands, with a brass valve on top and a hose up to the drum.
- **Colours:** matte gunmetal with near-black frames, as in Venture, not shiny silver.
- **Grips** in the hands: handle, blade head, back cap, thumb lever, guard bow and two triggers, and a long blade with a slanted tip, a thin cutting edge and break-off lines across it.
- **Harness:** the leather straps and buckles stay as the block pieces from the block gear, which the game adds around the meshes.

There are 31 meshes, about 30,000 triangles in total, with no mesh over 7,000.

## Files

| File | What it is |
| --- | --- |
| `blender/odm/odm_gear_v4.py` | The script that models everything (the real source). |
| `assets/odm/export/AOT_ODMGear_v4.fbx` | **The file you import into Studio.** |
| `assets/odm/source/AOT_ODMGear_v4.blend` | The Blender scene. |
| `roblox/ServerScriptService/AOT_ODMGearMeshLayout.lua` | Generated: mesh names, colours, materials, cable and gas points. Already in the place file. |
| `assets/odm/review/odm_gear_v4_*.png` | Review renders. |

## Importing into Roblox Studio (one time)
1. Open the game place in Studio.
2. Go to **Home > Import 3D** (also on the Avatar tab) and pick `assets/odm/export/AOT_ODMGear_v4.fbx`.
3. In the import window:
   - turn **off** anything that merges meshes (keep the meshes **separate**);
   - import it as a normal model, **not** a rig or avatar item;
   - other settings (size units, scene position, anchored) don't matter: the game fixes the size and turn itself.
4. Click **Import**. You get a Model with 35 MeshParts: the 31 gear pieces and 4 tiny pink markers named `AOT_GearMarker_...`. **Keep the markers:** the game measures them to place the gear.
5. In the Explorer, open **ServerStorage**. If there is no Folder called **AOT_ServerAssets**, make one. Drag the imported Model into it and rename the Model to **ODMGearV4**.
6. Press **Play**. Every character now spawns with the mesh gear.

To go back to the block gear, move the ODMGearV4 model out of ServerStorage/AOT_ServerAssets.

## How the game uses it
- `AOT_CharacterBuilder.BuildGear` looks for the markers in `ServerStorage/AOT_ServerAssets`. If it finds them, it:
  1. measures the four markers to find how the importer turned and scaled the model;
  2. works out where each mesh was modelled on the standard blocky R15 body, then welds a copy of it to its body part, adjusted to the player's body size;
  3. sets each mesh's colour, material and reflectance from the layout, and makes it massless, non-colliding and ignored by hooks and blades;
  4. adds the block harness (belt, straps and buckles);
  5. moves the cable attachments to the launcher muzzles and the gas attachments to the exhaust arms;
  6. hides the hand blades while reloading or when they're dull.
- If the markers or meshes are missing, it warns in Output and falls back to the older v2 mesh gear (if you imported it) or the block gear.

## Changing it
Edit `blender/odm/odm_gear_v4.py`, then run it with Blender's Python from the repo root:

```
<bpy python> blender/odm/odm_gear_v4.py                 # model, export, layout, renders
<bpy python> blender/odm/odm_gear_v4.py -- --no-render  # model, export and layout only
```

After a change, rebuild the place (`python3 tools/build_playtest_place.py`) and import the new FBX again, replacing the old ODMGearV4 model.

## Test
- [ ] After importing, Play: there are no `[AOT Gear]` warnings in Output.
- [ ] The gear matches the renders: the drum and reels on the lower back, the launchers at the front of the hips, the upright gunmetal blade boxes down the thighs with tanks behind them, and the grips and blades in the hands.
- [ ] The belt and straps are there too.
- [ ] Hooks: the cables leave from the launcher muzzles.
- [ ] Gas: boosting blows gas out of the two exhaust arms.
- [ ] Reload: the hand blades disappear and come back.
- [ ] With two players (Test > Clients and Servers), each sees the other's gear.

## Known limitations
- **Not tested in Studio yet.** If something sits in the wrong place, send a screenshot and the Output warnings.
- The blade boxes and tanks ride on LowerTorso, so they don't swing with the legs. Big leg poses can clip.
- The grips are partly hidden inside the blocky R15 hands.
- The colours are flat in Roblox (no baked textures), like the rest of the game.
