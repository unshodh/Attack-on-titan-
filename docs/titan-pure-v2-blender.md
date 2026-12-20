# Pure Titan v2 (Blender)

## What it is

`blender/titans/titan_pure_v2.py` builds a new Pure Titan model from code. It replaces the
look of the in-game placeholder (a scaled R15 dummy with block face parts) with:

- a smooth, organic naked body (no genitals) with chest, ribs, a slight belly, long arms and big hands
- an oversized head with a huge wide grin full of teeth, staring eyes and messy dark shoulder-length hair
- a separate `Nape` object on the back of the neck, left clear of the hair

The model is about 30 studs tall, which matches `Height = 30` for `Pure` in
`AOT_TitanConfig`. It is split into the 15 Roblox R15 body parts, each a separate mesh:

`Head, UpperTorso, LowerTorso, LeftUpperArm, LeftLowerArm, LeftHand, RightUpperArm,
RightLowerArm, RightHand, LeftUpperLeg, LeftLowerLeg, LeftFoot, RightUpperLeg,
RightLowerLeg, RightFoot`

There are also these extra parts: `Hair`, `Teeth`, `Mouth` (the dark inside of the mouth), `LeftEye`, `RightEye`,
`LeftIris`, `RightIris` and `Nape`. Every part is under 10,000 triangles, and the whole model is about 157,000.

Materials: `Skin`, `Skin_Nape`, `Teeth`, `Eyes`, `Eyes_Iris`, `Hair`, `Mouth`.

How it is built: the body is described as a set of blended capsules and ellipsoids,
called a signed distance field. The script turns that into one seamless skin and then cuts it into the R15 parts.
The seam vertices are kept fixed while each part is simplified, so the borders between parts
still line up. Each cut is capped so the parts are closed meshes. Smooth normals come from the
field, so the seams don't show in renders.

## Files

| File | What |
| --- | --- |
| `blender/titans/titan_pure_v2.py` | the build script |
| `assets/titans/review/titan_pure_v2_front.png` | front review render |
| `assets/titans/review/titan_pure_v2_three_quarter.png` | three-quarter render |
| `assets/titans/review/titan_pure_v2_back.png` | back render, showing the nape |
| `assets/titans/review/titan_pure_v2_face.png` | close-up of the face |
| `assets/titans/export/AOT_Titan_Pure_v2.fbx` | FBX for Roblox Studio |
| `assets/titans/source/AOT_Titan_Pure_v2.blend` | Blender source scene |

## How to run it

It needs Blender 4.2 or newer (tested on 5.3). No add-ons are needed, and it only uses numpy, which comes with Blender.

Headless, from the repository root:

```
blender -b -P blender/titans/titan_pure_v2.py
```

or, with the `bpy` Python module:

```
python blender/titans/titan_pure_v2.py
```

Options go after `--`, for example `blender -b -P blender/titans/titan_pure_v2.py -- --no-render`:

- `--no-render` skips the review renders
- `--no-export` skips writing the FBX and .blend
- `--samples N` sets the number of Cycles samples (default 48)
- `--res R` sets the voxel size in studs (default 0.07). Use 0.1 for a quick test.
- `--debug-parts` gives each R15 part its own colour, so you can check the cuts
- `--root DIR` writes the outputs under DIR instead of the repository

A full run takes about 5 minutes on a 4-core CPU. Most of that time goes on the hair and the renders.

In the Blender app: open the **Scripting** tab, then **Text > Open** and choose
`blender/titans/titan_pure_v2.py`, then **Run Script**. The script clears the current scene first.
The UI freezes while it builds and renders. Use a saved copy of the script (not a pasted one)
so it can find the repository folder.

## Importing into Roblox Studio

1. **Home > Import 3D** (the 3D Importer), and choose `assets/titans/export/AOT_Titan_Pure_v2.fbx`.
2. In the importer, check the size in the preview. It should be about 30 studs tall. If it comes in
   100× too big or too small, change the file's scale unit (studs, meters or centimeters) under the file settings.
   The FBX is written Y-up with -Z forward. If the titan faces backwards, turn the model 180° once
   after importing.
3. **Option A: keep the parts (quickest).** Import as a Model of MeshParts. Then add a
   `Humanoid` and a `HumanoidRootPart`, and connect the parts with `Motor6D`s that use the standard
   R15 joint names (Neck, Waist, Root, LeftShoulder, LeftElbow, LeftWrist, LeftHip, LeftKnee,
   LeftAnkle, and the same on the right). Weld `Hair`, `Teeth`, `Mouth`, the eyes and the irises to
   `Head`. The joint positions are stored as empties in the .blend, in the
   `R15_Joint_Reference` collection (for example `LeftShoulderRigAttachment`), so you can line up the
   Motor6D attachments with them.
4. **Option B: auto-rig.** If your Studio version has the Avatar Auto Setup tool, it can rig a
   mesh. It works best on a single combined mesh, so join the parts in Blender first if you go this way.
5. Set `Anchored = false` and `CanCollide = false` on the visual parts (hair, teeth, eyes),
   just like on a normal R15 rig.

## Where the game expects it

- Put the finished model in **ServerStorage > AOT_ServerAssets > Titans** and name it **`Pure`**
  (see `TemplateFolderPath` in `AOT_TitanConfig`). If it is missing, the game generates a placeholder.
- It must be an R15 `Humanoid` model.
- It needs a part named **`Nape`** welded to the back of the neck. The included `Nape` mesh sits in
  the right place: weld it to `UpperTorso` (or `Head`), with `Anchored = false`. Combat finds it by
  name (`NapePartName = "Nape"`). Parts whose names end in `Arm`/`Hand` or `Leg`/`Foot` count as limb hits.
- The game scales titans itself, so you don't need to resize the model.

## Known limitations

- **It is not rigged.** The parts are cut at R15 joints, but there is no armature, skinning,
  Motor6Ds or Humanoid. You add those in Studio (see above). When a joint bends a lot, you can see the flat cap at
  the cut. This is the same as a normal R15 character.
- **Only plain colours reach Roblox.** The skin blotches, bump and subsurface in the renders only exist in Blender.
  In Roblox each MeshPart has one plain colour or material. You can still set the colours in Studio.
  To get the same look, you would need to bake a texture or use a SurfaceAppearance, and that is not done here.
- **There are no UVs**, so you can't put textures on it yet.
- The face is one fixed expression (the grin). The jaw can't open.
- The hair is one sculpted mesh made of clumps, not strands. It looks rough up close.
- The part origins are at the centre of each part's bounding box, not at the joints. The joint
  positions are in the `R15_Joint_Reference` empties.
- The triangle count adds up to about 157,000 across all parts. That is fine for a few titans on
  screen. For big hordes, run with a larger `--res` or lower `MAX_TRIS` in the script.
