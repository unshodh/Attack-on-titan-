# Blocky R6 Survey Corps soldier

![Front, 3/4, back and face renders](soldier_preview.png)

A Survey Corps scout in the blocky Roblox R6 style, built in Blender from the
Meshy reference: blond chunky hair, tan jacket over a white shirt, the Wings of
Freedom on the chest and back, red armband, harness straps, brown boots and the
full ODM gear (blade boxes, grips, gas tanks, engine).

| | |
|---|---|
| Height | about 1.45 m (5 studs, R6 scale) |
| Triangles | 16,588 in all, biggest part 2,316 (hair) |

Files:

- `SurveyCorps_Soldier.blend`: Blender scene with materials, lights and cameras.
- `SurveyCorps_Soldier.glb`: for the Roblox 3D Importer (textures embedded).
- `SurveyCorps_Soldier.fbx`: the same as FBX.
- `textures/`: 1024x1024 `Color` (with baked ambient occlusion) and `Normal` per body part.
- `renders/`: front, 3/4, back and face renders from Cycles.

Every body part (`Head`, `Torso`, `LeftArm`, `RightArm`, `LeftLeg`, `RightLeg`)
is its own mesh, and so are the hair and each piece of gear.

## In the game

Every player now wears this uniform. `roblox/ServerScriptService/SoldierOutfit.lua`
removes the avatar's clothes and accessories, paints the uniform and anime face
on the body parts with SurfaceGuis (art from `roblox/ReplicatedStorage/SoldierArt.lua`),
and welds on the hair and the ODM gear. It works for R6 and R15 avatars.
`GameManager` calls it when a character spawns, and the ODM steam and blade
effects still attach to the new gas tanks and blades.

![The soldier as the game builds it](soldier_ingame_preview.png)

## Rebuilding

```
python blender/humans/survey_corps_r6_soldier_build.py   # Blender build, bake, renders, exports
python tools/titan_models/build_soldier_lua.py           # regenerates SoldierArt.lua
```
