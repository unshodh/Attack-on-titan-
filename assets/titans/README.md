# Blocky R6 titans: Standard, Grinning, Abnormal

![The three titans rendered in Blender](renders/Titans_hero.png)

![Front, 3/4 and face views](titan_preview.png)

Three titans in the blocky Roblox R6 style (head, torso, two arms, two legs),
on purpose, built in Blender with anime-style faces and muscle lines.

| Model | Look | Height | Triangles | Biggest part |
|---|---|---|---|---|
| `Titan_Standard` | warm tan, bald, fierce glare and grimace | 10.2 m | 7,200 | 1,200 |
| `Titan_Grinning` | pale tan, messy dark hair, manic smile | 10.6 m | 9,300 | 2,100 (hair) |
| `Titan_Abnormal` | bronze-red, wild shaggy hair, glowing amber eyes | 11.0 m | 9,300 | 2,100 (hair) |

Each titan comes as:

- `Titan_<Style>.blend`: the Blender scene with materials, lights and cameras (textures packed in).
- `Titan_<Style>.glb`: for the Roblox 3D Importer (textures embedded).
- `Titan_<Style>.fbx`: the same, as FBX with embedded textures.
- `textures/`: per part, 1024x1024 `Color` (with baked ambient occlusion),
  `Normal` (OpenGL, the muscle and face lines carved in), and `Emission` for the
  Abnormal titan's eyes.
- `renders/`: front, 3/4 and face renders from Cycles, plus `Titans_hero.png`.

Every part is a separate mesh (`Torso`, `Head`, `LeftArm`, `RightArm`,
`LeftLeg`, `RightLeg`, `Hair`), and every part is under 2,500 triangles.
Heights include the hair. The files are in metres.

## In the game

The game does not need these files to show the titans. `TitanSpawner` builds
the same three looks from Roblox parts, drawing the faces and muscles with
SurfaceGuis from `roblox/ReplicatedStorage/TitanArt.lua`, which comes from the
same art data as these textures.

![The titans as the game builds them](titan_ingame_preview.png)

`GameConfig.TitanTypes[...].Style` picks the look:
`7m` and `10m` are Standard, `Grinning` and `15m` are Grinning, `Abnormal` is Abnormal.

## Use the Blender meshes in game

1. In Studio, use **File > Import 3D** and import each `.glb` (or `.fbx`).
2. Put the three imported models in a folder named `TitanMeshes` in
   `ServerStorage` (or `ReplicatedStorage`). Keep their names
   (`Titan_Standard`, `Titan_Grinning`, `Titan_Abnormal`) and their part names.
3. Press Play. Titans of a style whose model is in `TitanMeshes` use the
   MeshParts. The spawner resizes them to the titan's height, works out on its
   own whether the importer turned the model around, and falls back to the
   part-built titan (with a warning in Output) if a part is missing.

## Rebuild

With Blender 4.2 or newer (or the `bpy` pip package) and `numpy`, `pillow`,
`pygltflib`:

```
blender -b -P blender/titans/titan_r6_anime_build.py -- --out assets/titans
python3 tools/titan_models/build_titans.py --lua-only   # refresh TitanArt.lua for the game
```

Faces, muscle lines, colours, heights and hair live in
`tools/titan_models/titan_spec.py`. The Blender script fails if any part goes
over 2,500 triangles.
