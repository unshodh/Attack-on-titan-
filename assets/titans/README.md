# Blocky R6 titans: Standard, Grinning, Abnormal

![Preview of the three .glb titans](titan_preview.png)

Three titans in the blocky Roblox R6 style (head, torso, two arms, two legs),
on purpose, with anime-style painted faces, muscle lines and hair.

| Model | Look | Height | Triangles | Biggest part |
|---|---|---|---|---|
| `Titan_Standard.glb` | warm tan, bald, fierce glare and grimace | 10.2 m | 7,200 | 1,200 |
| `Titan_Grinning.glb` | pale tan, messy dark hair, manic smile | 10.6 m | 9,516 | 2,316 (hair) |
| `Titan_Abnormal.glb` | bronze-red, wild shaggy hair, glowing amber eyes | 11.0 m | 9,516 | 2,316 (hair) |

Every part is a separate mesh node (`Torso`, `Head`, `LeftArm`, `RightArm`,
`LeftLeg`, `RightLeg`, and `Hair`) with its own embedded 1024x1024 texture.
The same textures are in `textures/` as PNGs. The glTF files are Y-up, in
metres, and face +Z (the glTF convention). Heights include the hair.

## In the game

The game does not need these files to show the titans. `TitanSpawner` builds
the same three looks from Roblox parts, drawing the faces and muscles with
SurfaceGuis from `roblox/ReplicatedStorage/TitanArt.lua`, which is generated
from the same art data as these textures.

![The titans as the game builds them](titan_ingame_preview.png)

`GameConfig.TitanTypes[...].Style` picks the look:
`7m` and `10m` are Standard, `Grinning` and `15m` are Grinning, `Abnormal` is Abnormal.

## Optional: use the rounded, textured meshes in game

1. In Studio, use **File > Import 3D** (the 3D Importer) and import each `.glb`.
2. Put the three imported models in a folder named `TitanMeshes` in
   `ServerStorage` (or `ReplicatedStorage`). Keep their names:
   `Titan_Standard`, `Titan_Grinning`, `Titan_Abnormal`, and keep the part names.
3. Press Play. Titans of a style whose model is in `TitanMeshes` use the
   MeshParts. The spawner resizes them to the titan's height, works out on its
   own whether the importer turned the model around, and falls back to the
   part-built titan (with a warning in Output) if a part is missing.

## Rebuild

```
pip install numpy pillow pygltflib
python3 tools/titan_models/build_titans.py
```

Faces, muscle lines, colours, heights and hair live in
`tools/titan_models/titan_spec.py`. The build writes the `.glb` files, the PNGs,
`titan_stats.json` and `roblox/ReplicatedStorage/TitanArt.lua`, and fails if any
part goes over 2,500 triangles.
